# MyMoney

## Email OTP configuration

Email verification in the app sends `POST /auth/v1/otp` without a redirect URL, then verifies the entered code through `POST /auth/v1/verify`. **The Flutter app cannot change the hosted email format.** The Supabase email template controls whether the email contains a six-digit code or a confirmation link; a `localhost:3000` link means a hosted template is still rendering `{{ .ConfirmationURL }}` (or the running app is an older build). Updating the app alone will not convert that link to a code.

In the Supabase Dashboard, open **Authentication → Email Templates** and update **both** templates:

- **Confirm signup**: used for new or unconfirmed email addresses.
- **Magic link** (also labelled **Magic link or OTP**): used for confirmed email addresses.

Remove `{{ .ConfirmationURL }}` and any clickable confirmation link from each template, and render `{{ .Token }}` instead. For example:

```html
<h2>Your MyMoney verification code</h2>
<p>Enter this code in the app to verify your email address:</p>
<p style="font-size: 24px; font-weight: bold; letter-spacing: 6px;">{{ .Token }}</p>
```

Save both templates, install/rebuild the current app version, and request a fresh code. Changing only one template is insufficient; links already sent remain invalid. Changing the Supabase Site URL does not turn a link email into an OTP email.

## OTP delivery prerequisites

The app sends email requests to Supabase Auth. It deliberately does not embed
mail-provider credentials in the Flutter app. For real users to receive codes,
configure custom SMTP in the Supabase project:

1. **Email** — go to **Authentication → Settings → SMTP Settings**, enable
   custom SMTP, and enter the host, port, username, password, sender address,
   and sender name from an email provider such as Resend, SES, Postmark,
   SendGrid, ZeptoMail, or Brevo. The built-in Supabase sender only delivers to
   project-team addresses and is limited to two emails per hour.
2. **Templates** — use the `{{ .Token }}` templates above so email messages
   contain the six-digit OTP instead of a redirect link.

## Optional phone verification: reverse WhatsApp message

Phone verification is optional and does not send or charge for SMS. It creates
a unique five-minute challenge for the signed-in user and opens WhatsApp with a
pre-filled message to the configured business number. The Supabase Edge
Function accepts either Meta's signed JSON webhook or Twilio's signed
`application/x-www-form-urlencoded` webhook, matches the sender and code, and
marks the user's challenge and profile as verified. The app listens for
completion through Supabase Realtime and also provides a manual status check.

Deploy the included database migrations and function to the Supabase project.
Only set credentials for the provider in use; these are **server-side** secrets,
never Flutter build values. For Meta, `META_APP_SECRET` validates signed POST
webhooks, while the access token and phone-number ID enable an optional
confirmation reply:

```sh
supabase db push
supabase secrets set \
  WHATSAPP_VERIFY_TOKEN='replace-with-a-long-random-token' \
  WHATSAPP_ACCESS_TOKEN='replace-with-your-permanent-access-token' \
  WHATSAPP_PHONE_NUMBER_ID='replace-with-your-meta-phone-number-id' \
  META_APP_SECRET='replace-with-your-meta-app-secret'
supabase functions deploy whatsapp-reverse-otp --no-verify-jwt
```

For Twilio Sandbox, set its inbound message webhook to
`https://<project-ref>.supabase.co/functions/v1/whatsapp-reverse-otp` using
HTTP POST, and configure the Twilio auth token used to sign webhook requests:

```sh
supabase secrets set TWILIO_AUTH_TOKEN='replace-with-your-twilio-auth-token'
supabase functions deploy whatsapp-reverse-otp --no-verify-jwt
```

Meta continues to use the same function URL with its existing verify token.

Set `WHATSAPP_BUSINESS_NUMBER` to the public destination number in `.env` or
pass it at build time. Flutter does not load `.env` automatically, so source it
before running. Do not hardcode the number in Dart, and keep Meta tokens out of
Flutter builds:

```sh
set -a; . ./.env; set +a
flutter run --dart-define=WHATSAPP_BUSINESS_NUMBER="$WHATSAPP_BUSINESS_NUMBER"
```

In Meta's webhook configuration, use
`https://<project-ref>.supabase.co/functions/v1/whatsapp-reverse-otp` and the
same verify token. Keep `.env` local; only [`.env.example`](.env.example)
belongs in source control.

## Optional authenticator app (TOTP)

The Account → Security toggle enrolls a user-owned authenticator app through
Supabase MFA, shows a QR/setup key, and supports disabling the verified factor.
Enable Supabase MFA in the project before using it. The app stores no TOTP
secret—the secret is displayed once by Supabase for the user to add to their
authenticator app.

## Apply the feedback migration

The feedback client inserts into `public.app_feedback`. Link the CLI to the live
project and apply the checked-in migration:

```sh
supabase link --project-ref sqfmybmrgkjygxnvwwyo
supabase db push --linked
```

The migration grants authenticated users insert access only for rows whose
`user_id` matches `auth.uid()`; it grants no authenticated read access. Verify
the migration history and table in the Supabase Dashboard after the push.
The cloud-sync hardening migration also replaces policies on any existing
MyMoney sync tables with a single authenticated-owner policy. The original
cloud-sync table-creation schema is not checked into this repository; if the
migration reports a missing table, deploy that schema first, then rerun
`supabase db push --linked`. Confirm every table name in
`cloud_sync_service.dart` exists and has its expected owner column.

## Web market-data proxy

Browser builds route market requests through the included `market-proxy` Edge
Function because direct publisher requests are blocked by CORS. Its exact
host/path allowlist covers OroPocket, Westmetall, Frankfurter, National
Recycling, Groww, MFAPI, TrackLivePrice, and Dharun; it is not an open proxy.
Deploy with:

```sh
supabase functions deploy market-proxy --no-verify-jwt
```

The function needs no third-party secrets; the client sends the public Supabase
publishable/anon key as the Edge Function `apikey`. Configure the app's public
Supabase URL and publishable/anon key in the Web build. The function limits
origins, target paths, request rate, duration, and upstream body size. Native
builds keep their direct provider requests, and saved prices remain visible
when a live source or the proxy is unavailable.
For GitHub Pages reverse-WhatsApp setup, add `WHATSAPP_BUSINESS_NUMBER` as a
repository Actions secret before running the Pages workflow; use a public
business destination, not a private personal number. Configure it under
**Repository Settings → Secrets and variables → Actions**. The build embeds the
destination so it is publicly recoverable from the deployed app; it must not be
treated as an authentication secret.

## Edge Function secrets checklist

- `ai-finance-assistant`: set `GEMINI_API_KEY` (optionally `GEMINI_MODEL`) with
  `supabase secrets set`, then deploy `supabase functions deploy
  ai-finance-assistant`. The function validates the user's bearer token and
  keeps provider credentials server-side.
- `whatsapp-reverse-otp`: set only the credentials for the selected provider:
  `META_APP_SECRET`, `WHATSAPP_VERIFY_TOKEN`, and optionally
  `WHATSAPP_ACCESS_TOKEN`/`WHATSAPP_PHONE_NUMBER_ID` for Meta; or
  `TWILIO_AUTH_TOKEN` for Twilio. Deploy with
  `supabase functions deploy whatsapp-reverse-otp --no-verify-jwt` because
  webhook signatures are verified inside the function.
- `market-proxy` requires no custom secret. Never put a service-role key,
  Gemini key, SMTP password, or WhatsApp provider token in Dart defines, GitHub
  Pages artifacts, or app configuration.

## Run locally

MyMoney is a Flutter personal-finance tracker. Install the Flutter SDK, then run
`flutter pub get` followed by `flutter run`. Platform release builds can be
created with `flutter build web --release`, `flutter build apk --release`, or
`flutter build macos --release` on a supported macOS environment.

Supabase URL and publishable key can be supplied with `SUPABASE_URL` and
`SUPABASE_ANON_KEY` Dart defines. The app also has a public client configuration
for its Supabase project. A publishable/anon key is intentionally visible in
client apps and browser bundles; it is **not** an API secret or an authorization
boundary. Protect user data with correctly configured Row Level Security (RLS)
and least-privilege policies. Never put a Supabase `service_role`/secret key,
SMTP password, Gemini key, WhatsApp token, or other provider credential in
Flutter source or any client build configuration. Use Supabase Function secrets
for deployed server-side credentials.

## Security and privacy

- Keep real local credentials in an untracked `.env` file. `.env.example` must
  contain placeholders only. The repository ignores `.env*` except that example.
- Set Edge Function credentials with Supabase Function secrets, for example
  `supabase secrets set GEMINI_API_KEY='...'`; do not commit secret values or
  paste them into client build arguments. Rotate any provider secret that was
  ever committed or shared.
- Generated `.nexus/` indexes and `supabase/.temp/` CLI metadata are local-only;
  do not add them to version control. Never commit SQLite databases, exports,
  backups, logs, screenshots, or real transaction/account data.
- Feedback contact details and screenshots are optional user-submitted data.
  Review the feedback migration's RLS and private storage policies before
  deploying. When configured, the AI assistant forwards a compact finance
  summary and the user's question to Gemini; do not enable a provider without
  reviewing its privacy terms.
- Git history can retain information from older revisions after files are
  removed. If sensitive information is exposed, rotate credentials and
  coordinate any history rewrite/force-push with collaborators; a normal new
  commit does not erase old public objects. Use GitHub's private noreply address
  for future commits.

No repository scan can prove that already-public GitHub objects, forks, caches,
or clones have been erased. If a genuine credential was exposed, revoke/rotate
it first, then coordinate history cleanup and verify the public repository.

## Flutter resources

- [Flutter documentation](https://docs.flutter.dev/)
- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
