
window.DREAM_IT_CONFIG = {
  SUPABASE_URL: "YOUR_SUPABASE_PROJECT_URL",
  SUPABASE_PUBLISHABLE_KEY: "YOUR_SUPABASE_PUBLISHABLE_KEY",

  SITE_URL: "https://experiment9999999099-cmyk.github.io/Dream-it/"
};

window.dreamItSupabase = window.supabase.createClient(
  window.DREAM_IT_CONFIG.SUPABASE_URL,
  window.DREAM_IT_CONFIG.SUPABASE_PUBLISHABLE_KEY,
  {
    auth: {
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: true,
      storageKey: "dream-it-auth"
    }
  }
);

