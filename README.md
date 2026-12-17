# CampusConnect

CampusConnect is a Flutter app deployed as a web application. Vercel serves only
the Flutter Web build in `build/web`; it does not deploy the Windows desktop app.

## Supabase setup

### Configure automatic migrations

The GitHub Actions workflow applies migrations on pushes to `main` that change
`supabase/migrations`. It connects through the Supabase Session Pooler and does
not require a Supabase CLI login token.

1. In Supabase, open **Connect** and choose the **Session Pooler** connection
   string (session mode, port `5432`). Replace its password placeholder with
   your database password; URL-encode special characters in the password.
2. In GitHub, open the repository's **Settings → Secrets and variables →
   Actions → New repository secret**. Name it `SUPABASE_DB_URL` and use the full
   Session Pooler URI as its value. Do not commit this URI or put it in a
   Flutter/Vercel client-side variable.
3. After the secret is saved, open **Actions → Deploy Supabase migrations →
   Run workflow** to apply the initial migration. Future migration-file pushes
   to `main` run automatically.

The migration is tailored to this app. If your project already has tables with
these names, review the migration against them before running it. It enables
Row Level Security: admins can create announcements, events, and shared class
schedules; signed-in users can view them, and students can RSVP to events.
Profiles, personal schedules, and notifications remain restricted to their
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

### Configure the Flutter client

In Supabase **Project Settings → API**, copy the project URL and publishable
key. The legacy `anon` key can also be used as the publishable key. Never use a
`service_role` or secret key in this app.

In **Authentication → URL Configuration**, set the Site URL to your Vercel
domain and add that domain to the allowed redirect URLs.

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
