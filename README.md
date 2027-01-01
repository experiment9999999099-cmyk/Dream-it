# Dream It

Dream It is a browser-based 3D workspace built with HTML, CSS, JavaScript and Supabase.

## Current features
- Account sign-in and user profiles through Supabase.
- Private model storage and a personal gallery.
- Browser-based viewing of supported GLB models.
- Explore page with searchable workspace shortcuts and file-format guidance.
- Help Center with getting-started, privacy, file and feature guidance.
- A text/image generation interface connected to a secure Supabase Edge Function.
- Credit and daily-attempt controls managed by the backend.

## Important generation status
**Live AI model generation is not currently enabled.** The Edge Function intentionally returns a safe unavailable response until a compatible provider is configured. The website should not be described as offering working text-to-3D or image-to-3D generation yet. A successful connection to Supabase does not mean an AI model provider is connected.

No provider API key or service-role key belongs in browser code, this repository, or public issue comments. Keep all privileged secrets in Supabase Edge Function secrets.

## Repository layout
- Website pages and assets are in the repository root.
- The current Edge Function source copy is `index.ts` in the repository root.
- For a Supabase CLI deployment, place the function source at `supabase/functions/dream-it-generate/index.ts` in a local deployment copy, then deploy that function. Do not assume the root file is automatically deployed by Supabase.
- `supabase_setup.sql` contains database setup and migration SQL. Do not rerun it blindly on an existing project; review the statements and back up the database first.

## Required Edge Function secrets
The deployed function uses:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `DREAM_IT_PROVIDER_URL` (only when a compatible provider is selected)
- `DREAM_IT_PROVIDER_API_KEY` (only when a compatible provider is selected)

Never expose `SUPABASE_SERVICE_ROLE_KEY` or provider credentials in `config.js`, frontend JavaScript, HTML, or GitHub.

## Provider compatibility
The current function expects a provider adapter that accepts a JSON request containing the generation mode and prompt (and image data for image mode), then returns a GLB as base64 or a URL. Many 3D services use asynchronous job APIs or different request formats and are **not** drop-in compatible. Verify the provider's API, pricing, usage limits, queue behavior, output format and security before connecting it.

The current URL-fetch implementation should receive a security review and strict provider-host allowlisting before any untrusted provider URL is enabled. Do not configure an arbitrary URL as a provider.

## Deploying the website
The public GitHub Pages site is served from the `main` branch. Commit website changes to the repository root. Keep the existing Supabase project and verify the deployed site after each release.

## Privacy and security notes
- Client-side checks are for user experience only; enforce authorization and ownership in Supabase policies and server-side functions.
- Keep private storage private and use short-lived signed URLs for previews/downloads.
- Do not publish private account data, signed storage URLs, access tokens or secrets.
- A `robots.txt` rule is not an access-control mechanism. Private pages must remain protected by authentication and database/storage policies.
