# AI Finance Assistant deployment

1. Apply migrations with `supabase db push --linked` from the repository root.
   For a new local CLI link, use
   `supabase link --project-ref sqfmybmrgkjygxnvwwyo` first.
2. Deploy the assistant function with the Supabase CLI:

   ```sh
   supabase functions deploy ai-finance-assistant
   ```

3. If Gemini responses are desired, configure `GEMINI_API_KEY` as a Supabase Function secret (and optionally set `GEMINI_MODEL`). Never add the provider key to Flutter configuration, source code, or a client environment variable. The function verifies the user's Supabase access token before sending the user's compact finance summary and question to Gemini; review Google's applicable data-processing and retention terms before enabling this integration.
4. The provider secret is optional. If it is absent or the function/provider is unavailable, the Flutter client falls back to its local read-only finance analyzer.

Feedback submissions are stored in `public.app_feedback`. Authenticated users can insert only their own rows; the migration grants no client read policy. Contact email and screenshots are optional and only submitted when the user opts in. Private screenshot objects are stored under the submitting user's folder and are not readable through an authenticated client. Developers should review submissions through a trusted Supabase dashboard/service-role workflow; never ship a service-role key or provider credential in Flutter source or build configuration.