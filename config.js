
window.DREAM_IT_CONFIG = {
  SUPABASE_URL: "    https://ibvirridpphdsspfguvo.supabase.co  ",
  SUPABASE_PUBLISHABLE_KEY: "     sb_publishable_dCjLdeW_rK2JxI3iwIbt3w_TAa4RCAm    ",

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

