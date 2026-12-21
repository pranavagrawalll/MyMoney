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

For Twilio Sandbox testing, the direct command is:

```sh
flutter run --dart-define=WHATSAPP_BUSINESS_NUMBER=17372508034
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

## Web market-data proxy

Browser builds use the included `market-proxy` Edge Function for the three
publishers that do not allow direct browser CORS requests (Westmetall,
National Recycling, and Groww). It only permits HTTPS URLs on those exact
domains; it is not an open proxy. Deploy it with:

```sh
supabase functions deploy market-proxy --no-verify-jwt
```

The function has no secrets. Native builds continue to fetch the publishers
directly, while Web falls back to previously saved prices if the proxy or an
upstream source is unavailable.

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
- Git history and commit metadata can retain information after a file is
  removed from the latest revision. This repository's existing history contains
  a non-noreply author address, older developer/contact labels, and local
  machine-path metadata. Fully removing those requires a coordinated history
  rewrite and force-push; changing files in a new commit alone does not erase
  the old public objects. Use GitHub's
  private noreply address for future commits and coordinate history cleanup
  with every repository collaborator before rewriting.

No repository scan can prove that already-public GitHub objects, forks, caches,
or clones have been erased. If a genuine credential was exposed, revoke/rotate
it first, then coordinate history cleanup and verify the public repository.

## Flutter resources

- [Flutter documentation](https://docs.flutter.dev/)
- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
