GitHub Actions builds demo artifacts by default. Set repository variables SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY to enable the configured backend after database setup. Only use the public sb_publishable_ key. The debug APK is for testing.

# NEIGHBR • VS Code quick start

Extract the ZIP. Open the folder containing pubspec.yaml in VS Code. Install Flutter SDK (tested with 3.32.8), add its bin folder to PATH and install the Flutter extension. Chrome is enough for the first demo.

```sh
flutter doctor
flutter pub get
flutter test
flutter run -d chrome
```

For Android, install Android Studio with Android SDK, accept SDK licenses via flutter doctor --android-licenses and start a virtual device in Device Manager or connect a USB debugging phone. Select it in VS Code, choose NEIGHBR demo and press F5.

## Demo walkthrough

Use the top-right menu to switch between House 12, House 18 and the administrator. Create a private complaint from House 12 to House 18. Verify it is absent from the administrator's Issues tab. Switch to House 18, expand it and choose Update status → Escalated. Check again as administrator. Escalation shares the whole thread permanently. Demo data resets on restart. The switcher only simulates roles.

## Optional Supabase setup for fictional accounts

1. Use a fresh test project. Run supabase/setup.sql once in SQL Editor. In Authentication create three confirmed email/password users. Copy their user UUIDs.
2. Replace all three placeholders and execute this in SQL Editor as project owner.

```sql
insert into public.members(id,label,admin) values
('ADMIN_UUID','Administrator',true),
('FIRST_UUID','House 12',false),
('SECOND_UUID','House 18',false);
```

3. Copy config.example.json to config.json. Set URL to the project HTTPS origin without trailing slash and KEY to its publishable key. Never place a service role or secret key in the app. Choose NEIGHBR Supabase in Run and Debug or run `flutter run -d chrome --dart-define-from-file=config.json`.
4. Repeat the demo walkthrough by signing out and in. Also verify that unrelated residents cannot read another household's contributions or private threads through the API. Test restricted inserts and status changes directly with resident tokens before real use. Only the operator should edit membership. The database permits at most one admin and setup supplies that account.

## Scope

First working slice. Supabase Auth and PostgREST use package:http. Sign in again after token expiry. Refresh manually. One login per household. All amounts are manually recorded in PKR. Forwarding is a status and note, with no external dispatch. Status options are role restricted but do not enforce a strict sequence. Private threads can be sent directly to the administrator by choosing that recipient.

Still to implement — photo storage, polls, map, dedicated profiles, live notifications, community-wide contribution totals for residents, structured authority follow-up and stricter resolution confirmation. Test SQL policies and device builds before using real data.
