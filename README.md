# CampusConnect

CampusConnect is a Flutter app deployed as a web application. Vercel serves only
the Flutter Web build in `build/web`; it does not deploy the Windows desktop app.

## Supabase setup

1. Install the [Supabase CLI](https://supabase.com/docs/guides/local-development/cli/getting-started).
2. From the repository root, initialize the local CLI config if it is not
   already present, then log in and link the project:

   ```sh
   supabase init
   supabase login
   supabase link --project-ref YOUR_PROJECT_REF
   ```

3. Apply the checked-in migration through the CLI:

   ```sh
   supabase db push --remote
   ```

`supabase link` uses the Session Pooler by default. Do not pass `--skip-pooler`
(that selects a direct database connection). Enter the database password only
in the local CLI prompt; do not commit it or put it in Flutter/Vercel settings.

The migration is tailored to this app. If your project already has tables with
these names, review the migration against them before pushing. It enables Row
Level Security; student records and content management are restricted to
admins, while profiles, schedules, and notifications are restricted to their
owner. The database starts empty, so add announcements, events, schedules, and
notifications as needed.

After applying the migration, create an account in the app. To give your
account student-management access, change its `role` to `admin` in the
Supabase Table Editor, or run this once in SQL Editor, replacing the email:

```sql
update public.profiles
set role = 'admin'
where id = (
  select id from auth.users where email = 'you@example.com'
);
```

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
