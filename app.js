window.DreamIt = {
  user: null,

  async init() {
    const { data, error } = await sb().auth.getSession();
    if (error) throw error;
    this.user = data.session?.user || null;
    return this.user;
  },

  async requireUser() {
    const user = await this.init();
    if (!user) {
      window.location.href = "auth.html";
      return null;
    }
    return user;
  },

  async profile() {
    const user = await this.requireUser();
    if (!user) return null;

    const { data, error } = await sb()
      .from("profiles")
      .select("*")
      .eq("id", user.id)
      .maybeSingle();

    if (error) throw error;
    return data;
  },

  message(text, type = "info") {
    const box = document.getElementById("message");
    if (!box) return;
    box.textContent = text;
    box.dataset.type = type;
  },

  escape(value) {
    return String(value ?? "").replace(/[&<>"']/g, char => ({
      "&": "&amp;",
      "<": "&lt;",
      ">": "&gt;",
      '"': "&quot;",
      "'": "&#039;"
    })[char]);
  },

  async logPage(page) {
    try {
      const { data, error } = await sb().auth.getSession();
      if (error) throw error;
      if (!data.session) return;

      const { error: insertError } = await sb()
        .from("activity_logs")
        .insert({
          user_id: data.session.user.id,
          page: page,
          event: "page_view"
        });

      if (insertError) {
        console.error("Activity logging failed:", insertError);
      }
    } catch (error) {
      console.error("Activity logging error:", error);
    }
  }
};

document.addEventListener("DOMContentLoaded", () => {
  const page = document.body.dataset.page;
  if (page) {
    window.DreamIt.logPage(page);
  }
});
