# CampusConnect

CampusConnect is a Flutter app deployed as a web application. Vercel serves only
the Flutter Web build in `build/web`; it does not deploy the Windows desktop app.

## Supabase setup

1. In Supabase, open **SQL Editor** and run
   `supabase/migrations/20261217110000_initial_schema.sql`.
   This schema is tailored to this app. If your project already has tables
   with these names, review the migration against them before running it.
2. In **Project Settings → API**, copy the project URL and publishable key.
   The legacy `anon` key can also be used as the publishable key. Never use a
   `service_role` or secret key in this app.
3. In **Authentication → URL Configuration**, set the Site URL to your Vercel
   domain and add that domain to the allowed redirect URLs.
4. Create an account in the app. To give your account student-management access,
   run this in the SQL Editor, replacing the email:

   ```sql
   update public.profiles
   set role = 'admin'
   where id = (
     select id from auth.users where email = 'you@example.com'
   );
   ```

The migration enables Row Level Security. Student records and content
management are restricted to admins; profiles, schedules, and notifications are
restricted to their owner. The database starts empty, so add announcements,
events, schedules, and notifications in Supabase as needed.

## Deploy the Flutter web app to Vercel

1. Import `https://github.com/shaniabesana701-bit/campusconnect-a-i` in Vercel.
2. Keep the project root at the repository root and use the `Other` framework
   preset. Vercel reads its build command and output directory from
   `vercel.json`.
3. Add these Vercel environment variables for Production (and Preview if
   desired):
   - `SUPABASE_URL`: your Supabase project URL
   - `SUPABASE_PUBLISHABLE_KEY`: your Supabase publishable/anon key
4. Deploy the `main` branch.

The Vercel build script downloads Flutter 3.41.9 if Flutter is not already
installed. Set `FLUTTER_VERSION` in Vercel only if you need a different release.

For local web development, run:

```sh
flutter run -d chrome --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```

The Flutter app uses Supabase directly for authentication and database access;
it no longer depends on the Render API. Never put a database password or
Supabase service-role/secret key in Flutter code or Vercel client-side
environment variables.
