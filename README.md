# Dream It — final upgrade package

## Included
- Existing website pages and Supabase browser configuration.
- Additive SQL for a credit ledger, generation records, owner credit adjustments, daily caps, and service-role-only credit reservation/refunds.
- Supabase Edge Function source at `supabase/functions/dream-it-generate/index.ts`.
- Owner Control Center credit adjustment UI.
- Generator calls the secure Edge Function and only reports success when a saved GLB path is returned.

## Credit rules in this package
- New users receive 6 starting credits. Existing user balances are preserved.
- One credit is reserved per generation attempt. If the backend reports failure, the credit is refunded.
- Daily cap is 2 attempts per UTC calendar day. Pending and successful jobs count; failed jobs are refunded and do not count after they are marked failed.
- The owner can add/remove credits from Owner Control Center using a secure database function.
- The browser cannot directly update `profiles.credits`.

## Required Supabase steps
1. Back up the current project and database.
2. In Supabase SQL Editor, run the updated `supabase_setup.sql`. It is additive and preserves existing balances/roles. Review it before execution.
3. Deploy the Edge Function folder `supabase/functions/dream-it-generate`.
4. Set Edge Function secrets: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `DREAM_IT_PROVIDER_URL`, `DREAM_IT_PROVIDER_API_KEY`, and  Never put service-role or provider secrets in `config.js` or GitHub.
5. The provider endpoint must accept JSON `{mode,prompt,style,quality,imageBase64,imageMimeType}` and return either `{model_base64: "..."}` or `{model_url: "https://...glb"}`. It must produce a GLB file. This is a generic adapter contract, not a claim that a free provider currently supports it.
6. Test with a non-owner test account before announcing generation to users.

## Important limitation
The website does not include a verified AI provider. The generation Edge Function deliberately fails closed until a provider URL/key is configured. Therefore real generation will not work yet, and credits will not be charged for an unsubmitted/failed request. A provider that is free, supports both text-to-3D and image-to-3D, has an API, and guarantees no queue has not been verified. Do not configure a paid provider if the project must remain ₹0.

## Deployment
Upload the contents of the `Dream-it-main` folder to the root of the existing GitHub repository on `main`, replacing matching website files. Keep the existing Supabase project; do not create a new one.
