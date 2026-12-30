
(function () {
  const sb = () => window.dreamItSupabase;

  window.DreamIt = {

    // Get the currently logged-in user
    async user() {
      const { data, error } = await sb().auth.getUser();

      if (error) throw error;

      return data.user;
    },

    // Require login before accessing a page
    async requireUser() {
      const user = await this.user();

      if (!user) {
        location.href = "auth.html";
        return null;
      }

      return user;
    },

    // Retrieve the user's profile
    async profile(userId) {
      const { data, error } = await sb()
        .from("profiles")
        .select("id,email,role,credits,created_at")
        .eq("id", userId)
        .single();

      if (error) throw error;

      return data;
    },

    // Record signed-in page views
    async logPage(page) {
      try {
        const { data } = await sb().auth.getSession();

        if (!data.session) return;

        await sb()
          .from("activity_events")
          .insert({
            user_id: data.session.user.id,
            page_name: page,
            event_type: "page_view"
          });

      } catch (error) {
        // Analytics must never stop the website.
      }
    },

    // Display messages on a page
    message(id, msg, good = false) {
      const el = document.getElementById(id);

      if (el) {
        el.textContent = msg;

        el.style.color = good
          ? "var(--good)"
          : "var(--muted)";
      }
    },

    // Escape text before displaying it as HTML
    escape(value) {
      return String(value ?? "").replace(
        /[&<>"']/g,
        character => ({
          "&": "&amp;",
          "<": "&lt;",
          ">": "&gt;",
          '"': "&quot;",
          "'": "&#39;"
        })[character]
      );
    }

  };

  // Automatically record the current page
  document.addEventListener("DOMContentLoaded", () => {

    const page = document.body.dataset.page;

    if (page) {
      window.DreamIt.logPage(page);
    }

  });

})();
