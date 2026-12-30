
DREAM IT — WEBSITE SETUP GUIDE
==============================

WEBSITE
-------
Homepage:
https://experiment9999999099-cmyk.github.io/Dream-it/

GitHub Repository:
https://github.com/experiment9999999099-cmyk/Dream-it


1. WEBSITE FILES
----------------

Your repository should contain these 13 files:

1. index.html
2. auth.html
3. dashboard.html
4. gallery.html
5. viewer.html
6. generate.html
7. profile.html
8. owner.html
9. config.js
10. styles.css
11. app.js
12. supabase_setup.sql
13. README.txt


2. GITHUB PAGES
---------------

1. Open your GitHub repository.
2. Go to Settings.
3. Open Pages.
4. Select Deploy from a branch.
5. Select the main branch.
6. Select the / (root) folder.
7. Save.

Your website will be published at:

https://experiment9999999099-cmyk.github.io/Dream-it/


3. SUPABASE CONFIGURATION
-------------------------

1. Open your Supabase project.
2. Open Project Settings.
3. Find the API section.
4. Copy your Project URL.
5. Copy your Publishable key.
6. Open config.js in GitHub.
7. Replace the two placeholder values with your own values.
8. Save and commit the file.

IMPORTANT:
Never put your Supabase service_role or secret key
inside website files.


4. RUN THE DATABASE SQL
-----------------------

1. Open your Supabase project.
2. Select SQL Editor.
3. Open a new query.
4. Paste the contents of supabase_setup.sql.
5. Click Run.
6. Check that the query completes without errors.

The SQL creates the profiles and activity_logs tables,
security policies, and private model storage configuration.

To make your own account the website owner, run this
separately in Supabase SQL Editor:

UPDATE public.profiles
SET role = 'owner'
WHERE email = 'YOUR_LOGIN_EMAIL';

Replace YOUR_LOGIN_EMAIL with the email address
you use to sign in.

Do not share your password or secret keys.


5. AUTHENTICATION SETTINGS
--------------------------

In Supabase:

1. Open Authentication.
2. Open URL Configuration.
3. Set Site URL to:

https://experiment9999999099-cmyk.github.io/Dream-it/

4. Add this Redirect URL:

https://experiment9999999099-cmyk.github.io/Dream-it/auth.html

5. Save your settings.


6. TEST YOUR WEBSITE
--------------------

Test in this order:

1. Open the homepage.
2. Create a new account.
3. Confirm your email if requested.
4. Log in.
5. Open the dashboard.
6. Open your profile.
7. Open the gallery.
8. Upload a GLB model.
9. Open the model viewer.
10. Test the logout button.
11. Log in using your owner account.
12. Open the Owner Control Center.


7. OWNER CONTROL CENTER
----------------------

Owner page:

https://experiment9999999099-cmyk.github.io/Dream-it/owner.html

Only an account with the owner role should be
allowed to access owner information.

The owner role is assigned through Supabase SQL,
not through a normal website registration form.

Keep your owner account secure.
Enable multi-factor authentication if available.


8. 3D MODEL STORAGE
-------------------

Storage bucket:
3d-models

The bucket should remain PRIVATE.

Users should only be able to access their own models.

The current gallery supports GLB uploads.
A GLTF file may require additional texture files.


9. AI GENERATION
----------------

The website contains Text-to-3D and Image-to-3D
interface sections.

IMPORTANT:
An AI generation provider has not yet been connected.

The interface must not be treated as a working AI
generator until a real provider and secure backend
have been configured.

Never put an AI provider's secret API key in
HTML or JavaScript files.


10. CREDITS AND ANALYTICS
-------------------------

The dashboard displays a credit balance.

At this stage, credits are display information.
They are not a secure generation limit until
a backend enforces them.

Activity logging provides basic signed-in page
activity. It is not a complete public traffic
analytics system.


11. TROUBLESHOOTING
-------------------

If the website shows 404:
Check GitHub Pages settings and repository name.

If login does not work:
Check the Supabase Project URL, Publishable key,
and Authentication Redirect URLs.

If the gallery does not load:
Check the 3d-models bucket and its storage policies.

If the owner page denies access:
Check that your profile role is set to owner.

If a model does not open:
Check that the uploaded file is a valid GLB model.

If AI generation does not work:
A real AI provider and secure backend still need
to be connected.


12. SECURITY REMINDERS
---------------------

Never publish:
- Supabase service_role keys
- Secret API keys
- Account passwords
- Private user data

Do not remove database security policies
without understanding their purpose.

Keep your owner account secure.

Always test changes before relying on them.


END OF DREAM IT SETUP GUIDE
===========================
