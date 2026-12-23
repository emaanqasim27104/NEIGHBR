# NEIGHBR 1.2

A Flutter app for a residential community. The Android test APK and web build from the Android and web workflow connect to the existing NEIGHBR Supabase project. Local builds without URL and KEY open a separate sample community. The sample data resets on restart.

## First sign-in

Use your enrolled household email. For a first password, choose **Set or reset password**, request a fresh email and copy the **Reset password** link without opening it. Paste it into NEIGHBR, choose a strong password with at least 10 characters, and submit. Keep that link private. An expired or previously opened link may need to be replaced. Supabase email delivery limits may apply.

## Using the app

- **Home** shows public issues, repair requests and live polls. Select a count to see the relevant list. Use the plus button to create an item.
- **Polls and Events** are on Home. An administrator can publish a poll with two to five options or an event with a date and location. Each household can change its response before the deadline. Totals appear after submitting or refreshing. Other members see totals, not a list of voters.
- **Issues and Repairs** have open and finished filters. Private complaints are visible to the parties involved until escalation, which grants the administrator ongoing access.
- **Community** includes announcements, discussions and the directory. **Finance** records contributions and expenses manually in PKR. No money is transferred.
- Select the household menu to refresh, sign out or switch roles in demo mode.

## Development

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

1. Use a fresh test project. Run supabase/setup.sql and then community.sql once each in SQL Editor. Skip this step for the existing NEIGHBR database. The migration also provisions profile and bookmark tables for future use. Those features are outside this release. In Authentication create three confirmed email/password users. Copy their user UUIDs.
2. Replace all three placeholders and execute this in SQL Editor as project owner.

```sql
insert into public.members(id,label,admin) values
('ADMIN_UUID','Administrator',true),
('FIRST_UUID','House 12',false),
('SECOND_UUID','House 18',false);
```

3. Copy config.example.json to config.json. Set URL to the project HTTPS origin without trailing slash and KEY to its publishable key. Never place a service role or secret key in the app. Choose NEIGHBR Supabase in Run and Debug or run `flutter run -d chrome --dart-define-from-file=config.json`.
4. Repeat the demo walkthrough by signing out and in. Also verify that unrelated residents cannot read another household's contributions or private threads through the API. Test restricted inserts and status changes directly with resident tokens before real use. Only the operator should edit membership. The database permits at most one admin and setup supplies that account.

## Build notes

The private repository's Android and web workflow supplies the client URL and publishable key directly. If using a different project, change both build commands. Keep privileged keys out of client code. To build a connected test APK locally, use the following commands with your own config.json.

```sh
flutter pub get
flutter test
flutter build apk --debug --dart-define-from-file=config.json
flutter build web --dart-define-from-file=config.json
```

Flutter regenerates the Android Gradle wrapper on build. The generated test APK is for direct installation on Android. For a Play Store release, configure a permanent signing key first. Debug builds from different runners may require uninstalling a previous build, which removes local app data.

The app uses Supabase Auth and PostgREST. Sign in again when the session expires. Forwarding an issue records a status and note inside the app. No external authority receives a message. Test with separate member accounts before using real household data.
