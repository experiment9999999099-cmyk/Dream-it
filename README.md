# Dream It

Dream It is a browser-based 3D workspace built with HTML, CSS, JavaScript, Three.js and Supabase.

## Website features
- Email/password account signup, login and password recovery through Supabase Auth.
- Private model storage and a personal GLB gallery with upload, search, sorting, rename, download and delete controls.
- Browser-based GLB viewing.
- A browser-based Three.js editor with primitive creation, transforms, undo/redo, import and export.
- Private cloud project saving and reopening, with Dashboard rename, duplicate and delete controls.
- Explore, Help, Privacy Policy and Terms pages.
- A text/image 3D generation interface with server-side credit and daily-attempt controls.

## AI generation provider

The deployed Supabase Edge Function `dream-it-generate` is configured to use three.ws:
- Text-to-3D uses the provider's 3D generation endpoint.
- Image-to-3D uses the Forge upload and image-generation flow.
- The browser calls the Supabase Edge Function; provider credentials remain server-side.
- The function is configured with a daily limit of two generation attempts per user.
- The function validates GLB output and stores completed models in the private `3d-models` bucket.

**Important:** The provider integration has been configured in the backend, but a real generation request has not been made. Therefore successful end-to-end generation is not yet confirmed. The Help Centre and Production Lab must describe this accurately; do not advertise generation as verified until a provider job completes and a GLB is delivered. No paid/x402 route is intended to be used.

Keep the `THREE_WS_API_KEY` secret only in Supabase Edge Function Secrets. Never place provider keys, Supabase service-role keys, access tokens, or signed private-storage URLs in frontend code or this repository.

## Supabase resources

The website uses an existing Supabase project for authentication, profiles, credits, generation records, project metadata and private storage. The deployed Edge Function and existing database policies are the runtime source of truth.

The root-level `index.ts` is a legacy adapter snapshot and is **not** the currently deployed Edge Function source. Do not deploy it over the active function without first reconciling it with the deployed implementation.

Do not rerun `supabase_setup.sql` blindly against an existing project. Review migrations and back up data before any schema changes.

## Storage and privacy
- The `3d-models` and `3d-projects` buckets are private.
- User-owned paths and database records must be checked server-side and by Supabase Row Level Security/storage policies.
- Use short-lived signed URLs for previews and downloads.
- Never treat frontend checks as a substitute for server-side authorization.

## Deployment
The public site is served from the `main` branch through GitHub Pages:

https://experiment9999999099-cmyk.github.io/Dream-it/

Commit website changes to the repository root. Supabase Edge Function deployments are separate from GitHub Pages deployments.
