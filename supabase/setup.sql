begin;
create table public.members(
 id uuid primary key references auth.users, label text unique not null,
 admin boolean not null default false);
create unique index single_admin on public.members(admin) where admin;
create table public.entries(
 id bigint generated always as identity primary key,
 owner uuid not null references public.members default auth.uid(),
 recipient uuid references public.members,
 kind text not null check(kind in ('Issue','Private','Discussion','Notice','Alert','Maintenance','Contribution','Expense')),
 title text not null check(length(trim(title)) between 1 and 100),
 detail text not null default '', amount integer not null default 0,
 status text, escalated boolean not null default false,
 history jsonb not null default '[]', created_at timestamptz default now(),
 check((kind in ('Private','Contribution'))=(recipient is not null)),
 check(case when kind in ('Contribution','Expense') then amount>0 else amount=0 end),
 check(kind<>'Private' or recipient<>owner));
alter table public.members enable row level security;
alter table public.entries enable row level security;
revoke all on public.members,public.entries from authenticated,anon;
grant select on public.members,public.entries to authenticated;
grant insert(kind,title,detail,recipient,amount) on public.entries to authenticated;
create function public.is_manager() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from public.members where id=auth.uid() and admin)
$$;
create function public.enrolled() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from public.members where id=auth.uid())
$$;
create policy directory on public.members for select to authenticated using(public.enrolled());
create policy readable on public.entries for select to authenticated using(
 public.enrolled() and (owner=auth.uid() or recipient=auth.uid() or
 case kind when 'Private' then escalated and public.is_manager()
 when 'Contribution' then public.is_manager() else true end));
create policy submit on public.entries for insert to authenticated with check(
 public.enrolled() and owner=auth.uid() and
 (kind in ('Issue','Private','Maintenance','Discussion') or public.is_manager()));
create function public.advance(item bigint, phase text, note text) returns void
language plpgsql security definer set search_path='' as $$
declare e public.entries;
begin
 select * into strict e from public.entries where id=item for update;
 if not public.enrolled() or phase is null or not (
 (e.kind='Private' and (auth.uid()=e.owner or auth.uid()=e.recipient or (e.escalated and public.is_manager()))
 and phase in ('Received','Under Discussion','Awaiting Confirmation','Resolved','Escalated'))
 or (public.is_manager() and (
 (e.kind='Issue' and phase in ('Under Review','Forwarded to Higher Authorities','In Progress','Resolved','Closed'))
 or (e.kind='Maintenance' and phase in ('Reviewed','Scheduled','In Progress','Completed','Unable to Proceed'))))
 or (e.kind='Discussion' and phase='Reply' and length(trim(coalesce(note,'')))>0)
 ) then raise exception 'Invalid update'; end if;
 update public.entries set status=phase, escalated=escalated or phase='Escalated',
 history=history || jsonb_build_array((select label from public.members where id=auth.uid()) || ' · ' || phase || ' · ' || coalesce(note,'') || ' · ' || now()::text)
 where id=item;
end $$;
revoke execute on function public.advance(bigint,text,text) from public,anon;
grant execute on function public.advance(bigint,text,text) to authenticated;
commit;
