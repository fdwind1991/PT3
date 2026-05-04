# Configuration

PT 3.0 can run without Supabase configuration. Missing config puts sync in disabled/offline-only mode.

Use:

- `Config/Supabase.xcconfig.example` as the committed template.
- `Config/Supabase.local.xcconfig` for local simulator/device values.
- `.env.example` for shell/previews.

Never commit:

- `.env`
- `.env.*`
- `supabase/.env`
- `supabase/.env.*`
- `Config/Local.xcconfig`
- `Config/Supabase.local.xcconfig`
- `*.secrets.xcconfig`

The iOS/watchOS app may use only Supabase URL plus publishable/anon key for client-authenticated requests. Secret keys and server-side credentials must not be added to Swift, Xcode configs, SwiftPM manifests or Git.
