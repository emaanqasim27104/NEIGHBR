begin;
create table public.activities(
 id bigint generated always as identity primary key,
 owner uuid not null default auth.uid() references public.members,
 kind text not null check(kind in ('Poll','Event')),
 title text not null check(length(trim(title)) between 1 and 100),
 detail text not null default '' check(length(detail)<=500),
 deadline timestamptz not null,
 choices text[] not null check(cardinality(choices) between 2 and 5),
 created_at timestamptz default now());
create table public.responses(
 activity bigint references public.activities not null,
 member uuid references public.members not null,
 choice integer not null,
 primary key(activity,member));
create table public.saved_entries(
 member uuid references public.members not null,
 entry bigint references public.entries not null,
 primary key(member,entry));
create table public.house_profiles(
 member uuid primary key references public.members,
 display_name text not null check(length(display_name)<=50),
 street text not null check(length(street)<=70));
alter table public.activities enable row level security;
alter table public.responses enable row level security;
alter table public.saved_entries enable row level security;
alter table public.house_profiles enable row level security;
revoke all on public.activities,public.responses,public.saved_entries,public.house_profiles from public,anon,authenticated;
grant select on public.activities,public.house_profiles,public.saved_entries to authenticated;
grant insert(kind,title,detail,deadline,choices) on public.activities to authenticated;
create policy activity_view on public.activities for select to authenticated using(public.enrolled());
create policy activity_publish on public.activities for insert to authenticated with check(public.is_manager() and owner=auth.uid() and deadline>now());
create policy profile_view on public.house_profiles for select to authenticated using(public.enrolled());
create policy saved_view on public.saved_entries for select to authenticated using(member=auth.uid());
create function public.set_profile(n text,s text) returns void language sql security definer set search_path='' as $$
insert into public.house_profiles(member,display_name,street) values(auth.uid(),trim(n),trim(s))
on conflict(member) do update set display_name=excluded.display_name,street=excluded.street
$$;
create function public.save_entry(e bigint,keep boolean) returns void language plpgsql security definer set search_path='' as $$
begin
 if not public.enrolled() or not exists(select 1 from public.entries where id=e and (owner=auth.uid() or recipient=auth.uid() or case kind when 'Private' then escalated and public.is_manager() when 'Contribution' then public.is_manager() else true end)) then raise exception 'Unavailable'; end if;
 if keep then insert into public.saved_entries values(auth.uid(),e) on conflict do nothing;
 else delete from public.saved_entries where member=auth.uid() and entry=e; end if;
end $$;
create function public.respond(a bigint,c integer) returns void language plpgsql security definer set search_path='' as $$
begin
 if not public.enrolled() or not exists(select 1 from public.activities where id=a and deadline>now() and c>=0 and c<cardinality(choices)) then raise exception 'Invalid or closed'; end if;
 insert into public.responses values(a,auth.uid(),c) on conflict(activity,member) do update set choice=excluded.choice;
end $$;
create function public.activity_feed() returns setof jsonb language sql stable security definer set search_path='' as $$
select to_jsonb(a)||jsonb_build_object('mine',(select choice from public.responses where activity=a.id and member=auth.uid()),'counts',array(select (select count(*) from public.responses where activity=a.id and choice=i) from generate_series(0,cardinality(a.choices)-1) i order by i))
from public.activities a where public.enrolled() order by (a.deadline>now()) desc,a.deadline
$$;
revoke execute on function public.respond(bigint,integer), public.activity_feed(), public.set_profile(text,text), public.save_entry(bigint,boolean) from public,anon;
grant execute on function public.respond(bigint,integer), public.activity_feed(), public.set_profile(text,text), public.save_entry(bigint,boolean) to authenticated;
commit;
select count(*) as protected_tables from pg_class where oid in ('public.activities'::regclass,'public.responses'::regclass,'public.saved_entries'::regclass,'public.house_profiles'::regclass) and relrowsecurity;
