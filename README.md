# LUMIA | لوميا

Flutter starter for the LUMIA social app.

## Included
- Supabase email sign-in and account creation
- Dark purple/cyan LUMIA interface
- Basic public room directory using `public.lumia_rooms`
- Read-only wallet balance using `public.lumia_wallets`

## Not finished
Live voice audio, gifts and coin transactions, clans, owner administration, messaging, and production security policies are not implemented or verified. This is not yet a production-ready app or a tested APK.

## Configure locally
```bash
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Never put a Supabase service-role key in the mobile app.

## Build APK through GitHub Actions
1. In GitHub, open Settings → Secrets and variables → Actions.
2. Add repository secrets named `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`.
3. Open Actions → Build LUMIA Android APK → Run workflow.
4. Download the generated `lumia-android-apk` artifact after the run succeeds.

Configure and test Supabase Row Level Security and server-side authorization before using wallets or administrative actions. A successful upload does not mean an APK has already been built or tested.
