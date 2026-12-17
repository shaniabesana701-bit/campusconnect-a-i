# CampusConnect

CampusConnect is a Flutter application. The Vercel deployment serves the Flutter
Web build only; it does not deploy the Windows desktop app.

## Deploy the web app to Vercel

1. Import `https://github.com/shaniabesana701-bit/campusconnect-a-i` in Vercel.
2. Keep the project root set to the repository root.
3. Use the `Other` framework preset. Vercel reads the build command and output
   directory from `vercel.json`.
4. Deploy the `main` branch. Vercel builds the app with Flutter and serves
   `build/web`.

The build script downloads Flutter 3.41.9 on Vercel when Flutter is not already
installed. Set the `FLUTTER_VERSION` environment variable in Vercel only if you
need to pin a different Flutter release.

## Backend requirement

Vercel hosts the web client; it does not host the API or database. The Flutter
app's general API service currently calls the Render API, while authentication
still points to a local development URL. Login and registration will not work
online until authentication is configured to use the deployed API. The backend
source is not included in this repository, so Supabase must be configured by
the backend project rather than by adding a database key to this web app.

Never put a Supabase service-role key or database password in Flutter code or
Vercel client-side environment variables.
