(function () {
  const TOKEN_KEY = "prakira_admin_token";
  const EMAIL_KEY = "prakira_admin_email";

  const FLAG_DESCRIPTIONS = {
    citizen_reports_enabled: "Menu & API Laporan Air Warga (buat, konfirmasi, sekitar)",
    citizen_report_photos: "Unggah foto genangan pada laporan warga",
    citizen_report_push: "Notifikasi push warga sekitar laporan terkorroborasi",
    citizen_report_live_effect: "Pengaruh laporan terkorroborasi pada status live",
    outdoor_enabled: "Menu Kegiatan Outdoor & Jendela Hujan 60 menit",
    outdoor_reminders: "Pengingat otomatis sebelum aktivitas outdoor",
  };

  let activeTab = "users";
  let usersOffset = 0;
  const usersLimit = 30;
  let currentPhotoUrl = null;

  const $ = (id) => document.getElementById(id);

  function escapeHtml(val) {
    if (val === null || val === undefined) return "";
    return String(val)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
      .replace(/'/g, "&#39;");
  }

  function formatWib(isoStr) {
    if (!isoStr) return "-";
    const d = new Date(isoStr);
    if (Number.isNaN(d.getTime())) return escapeHtml(isoStr);
    return d.toLocaleString("id-ID", {
      timeZone: "Asia/Jakarta",
      day: "2-digit",
      month: "short",
      year: "numeric",
      hour: "2-digit",
      minute: "2-digit",
    });
  }

  function showToast(msg) {
    const el = $("global-toast");
    el.textContent = msg;
    el.classList.remove("hidden");
    setTimeout(() => el.classList.add("hidden"), 3500);
  }

  function getToken() {
    return sessionStorage.getItem(TOKEN_KEY) || "";
  }

  function clearSession() {
    sessionStorage.removeItem(TOKEN_KEY);
    sessionStorage.removeItem(EMAIL_KEY);
  }

  async function apiFetch(path, options = {}) {
    const headers = Object.assign({}, options.headers || {});
    const token = getToken();
    if (token) headers["Authorization"] = "Bearer " + token;
    if (options.body && !headers["Content-Type"]) {
      headers["Content-Type"] = "application/json";
    }
    const resp = await fetch("/api/v1" + path, Object.assign({}, options, { headers }));
    if (resp.status === 401) {
      clearSession();
      showLogin("Sesi habis, silakan masuk ulang.");
      throw new Error("Unauthorized");
    }
    if (!resp.ok) {
      let detail = "HTTP " + resp.status;
      try {
        const err = await resp.json();
        detail = err.message || err.detail || detail;
      } catch (_) {}
      throw new Error(detail);
    }
    return resp;
  }

  function showLogin(errMsg) {
    $("dashboard-view").classList.add("hidden");
    $("login-view").classList.remove("hidden");
    const errEl = $("login-error");
    if (errMsg) {
      errEl.textContent = errMsg;
      errEl.classList.remove("hidden");
    } else {
      errEl.classList.add("hidden");
    }
  }

  function showDashboard() {
    $("login-view").classList.add("hidden");
    $("dashboard-view").classList.remove("hidden");
    $("admin-email-badge").textContent = sessionStorage.getItem(EMAIL_KEY) || "Admin";
    loadCurrentTab();
  }

  function switchTab(tabName) {
    activeTab = tabName;
    document.querySelectorAll(".tab-btn").forEach((btn) => {
      btn.classList.toggle("active", btn.dataset.tab === tabName);
    });
    document.querySelectorAll(".tab-panel").forEach((panel) => {
      panel.classList.toggle("hidden", panel.id !== "tab-" + tabName);
    });
    loadCurrentTab();
  }

  async function loadCurrentTab() {
    try {
      if (activeTab === "users") await loadUsers();
      else if (activeTab === "login-activity") await loadLoginActivity();
      else if (activeTab === "reports") await loadReports();
      else if (activeTab === "flags") await loadFlags();
      else if (activeTab === "outdoor") await loadOutdoorEval();
    } catch (e) {
      if (e.message !== "Unauthorized") {
        showToast("Gagal memuat data: " + e.message);
      }
    }
  }

  async function loadUsers() {
    const q = $("users-search").value.trim();
    const provider = $("users-provider").value;
    const params = new URLSearchParams({ limit: String(usersLimit), offset: String(usersOffset) });
    if (q) params.set("q", q);
    if (provider) params.set("auth_provider", provider);

    const data = await (await apiFetch("/admin/users?" + params.toString())).json();
    const s = data.summary;
    $("users-stats").innerHTML = [
      { label: "Total Pengguna", value: s.total_users },
      { label: "Login Google", value: s.google_users },
      { label: "Login Email", value: s.local_users },
      { label: "Terverifikasi", value: s.verified_users },
    ]
      .map(
        (c) =>
          `<div class="stat-box"><div class="stat-label">${escapeHtml(c.label)}</div><div class="stat-value">${escapeHtml(c.value)}</div></div>`
      )
      .join("");

    const tbody = $("users-tbody");
    if (!data.items.length) {
      tbody.innerHTML = '<tr><td colspan="7" class="muted">Belum ada pengguna yang cocok.</td></tr>';
    } else {
      tbody.innerHTML = data.items
        .map((u) => {
          const methodBadge =
            u.auth_provider === "google"
              ? '<span class="pill pill-blue">Google</span>'
              : '<span class="pill pill-gray">Email</span>';
          const statusBadge = u.is_active
            ? '<span class="pill pill-green">Aktif</span>'
            : '<span class="pill pill-red">Nonaktif</span>';
          const roleBadge =
            u.role === "ADMIN"
              ? '<span class="pill pill-amber">ADMIN</span>'
              : '<span class="pill pill-gray">USER</span>';
          const lastLogin = u.last_login_at
            ? `<div>${formatWib(u.last_login_at)}</div><div class="muted-small">${escapeHtml(
                u.last_login_platform || "-"
              )} • ${escapeHtml(u.last_login_device || "-")}</div>`
            : '<span class="muted-small">Belum tercatat</span>';
          const toggleLabel = u.is_active ? "Nonaktifkan" : "Aktifkan";
          const nextState = !u.is_active;
          return `<tr>
            <td><strong>${escapeHtml(u.full_name || u.username)}</strong><div class="muted-small">${escapeHtml(
              u.email || u.username
            )}</div></td>
            <td>${methodBadge}</td>
            <td>${roleBadge}</td>
            <td>${statusBadge}</td>
            <td>${lastLogin}</td>
            <td>${formatWib(u.created_at)}</td>
            <td><button type="button" class="btn-secondary btn-xs js-toggle-user" data-id="${escapeHtml(
              u.id
            )}" data-next="${nextState}">${toggleLabel}</button></td>
          </tr>`;
        })
        .join("");
    }

    const pagEl = $("users-pagination");
    const end = Math.min(usersOffset + data.items.length, data.total);
    const start = data.total === 0 ? 0 : usersOffset + 1;
    pagEl.innerHTML = `<span>Menampilkan ${start}-${end} dari ${data.total} pengguna</span>
      <div class="toolbar-controls">
        <button type="button" class="btn-secondary btn-xs" id="users-prev" ${usersOffset <= 0 ? "disabled" : ""}>Sebelumnya</button>
        <button type="button" class="btn-secondary btn-xs" id="users-next" ${usersOffset + usersLimit >= data.total ? "disabled" : ""}>Berikutnya</button>
      </div>`;
  }

  async function loadLoginActivity() {
    const q = $("activity-search").value.trim();
    const platform = $("activity-platform").value;
    const method = $("activity-method").value;
    const params = new URLSearchParams({ limit: "60", offset: "0" });
    if (q) params.set("q", q);
    if (platform) params.set("platform", platform);
    if (method) params.set("auth_method", method);

    const data = await (await apiFetch("/admin/login-activity?" + params.toString())).json();
    $("active-devices-count").textContent = String(data.total_active_devices);

    const evBody = $("activity-events-tbody");
    if (!data.events.length) {
      evBody.innerHTML = '<tr><td colspan="7" class="muted">Belum ada riwayat login yang tercatat.</td></tr>';
    } else {
      evBody.innerHTML = data.events
        .map((ev) => {
          const verText = [ev.os_version, ev.app_version ? "v" + ev.app_version : ""]
            .filter(Boolean)
            .join(" / ");
          return `<tr>
            <td>${formatWib(ev.logged_in_at)}</td>
            <td><strong>${escapeHtml(ev.email || ev.user_id)}</strong><div class="muted-small">${escapeHtml(
              ev.full_name || ""
            )}</div></td>
            <td><span class="pill ${ev.auth_method === "google" ? "pill-blue" : "pill-gray"}">${escapeHtml(
              ev.auth_method
            )}</span></td>
            <td>${escapeHtml(ev.platform || "-")}</td>
            <td>${escapeHtml(ev.device_name || "-")}<div class="muted-small">${escapeHtml(
              ev.user_agent || ""
            )}</div></td>
            <td>${escapeHtml(verText || "-")}</td>
            <td>${escapeHtml(ev.ip_address || "-")}</td>
          </tr>`;
        })
        .join("");
    }

    const devBody = $("activity-devices-tbody");
    if (!data.devices.length) {
      devBody.innerHTML = '<tr><td colspan="5" class="muted">Belum ada token perangkat terdaftar.</td></tr>';
    } else {
      devBody.innerHTML = data.devices
        .map((d) => {
          const pill = d.is_active
            ? '<span class="pill pill-green">Aktif</span>'
            : '<span class="pill pill-gray">Nonaktif</span>';
          return `<tr>
            <td><strong>${escapeHtml(d.email || d.user_id)}</strong><div class="muted-small">${escapeHtml(
              d.full_name || ""
            )}</div></td>
            <td>${escapeHtml(d.platform)}</td>
            <td>${escapeHtml(d.device_identifier || "-")}</td>
            <td>${pill}</td>
            <td>${formatWib(d.last_seen_at)}</td>
          </tr>`;
        })
        .join("");
    }
  }

  async function loadReports() {
    const flaggedOnly = $("reports-flagged-only").checked;
    const statusFilter = $("reports-status-filter").value;
    const params = new URLSearchParams({ limit: "60" });
    if (flaggedOnly) params.set("flagged_only", "true");
    if (statusFilter) params.set("status", statusFilter);

    const data = await (await apiFetch("/admin/reports?" + params.toString())).json();
    const tbody = $("reports-tbody");
    if (!data.items.length) {
      tbody.innerHTML = '<tr><td colspan="7" class="muted">Belum ada laporan warga.</td></tr>';
      return;
    }

    tbody.innerHTML = data.items
      .map((r) => {
        const photoCell = r.has_photo
          ? `<button type="button" class="btn-secondary btn-xs js-view-photo" data-id="${escapeHtml(r.id)}">Lihat Foto</button>`
          : '<span class="muted-small">-</span>';
        const hideAction = r.hidden ? "unhide" : "hide";
        const hideLabel = r.hidden ? "Tampilkan" : "Sembunyikan";
        return `<tr>
          <td>${formatWib(r.observed_at)}</td>
          <td>${escapeHtml(r.area_id || "-")}<div class="muted-small">${r.lat.toFixed(4)}, ${r.lng.toFixed(4)}</div></td>
          <td><strong>${escapeHtml(r.level_label)}</strong><div class="muted-small">${escapeHtml(r.trend)} • ${escapeHtml(r.spot_type)}</div></td>
          <td><span class="pill ${r.status === "corroborated" ? "pill-green" : "pill-amber"}">${escapeHtml(r.status)}</span>${r.hidden ? ' <span class="pill pill-red">Tersembunyi</span>' : ""}</td>
          <td>Trust: ${Number(r.trust_score).toFixed(2)}<div class="muted-small">Flag: ${r.flag_count}</div></td>
          <td>${photoCell}</td>
          <td class="toolbar-controls">
            <button type="button" class="btn-secondary btn-xs js-moderate" data-id="${escapeHtml(r.id)}" data-action="${hideAction}">${hideLabel}</button>
            <button type="button" class="btn-secondary btn-xs js-moderate" data-id="${escapeHtml(r.id)}" data-action="corroborate">Validasi</button>
            <button type="button" class="btn-danger-outline btn-xs js-moderate" data-id="${escapeHtml(r.id)}" data-action="reject">Tolak</button>
          </td>
        </tr>`;
      })
      .join("");
  }

  async function loadFlags() {
    const data = await (await apiFetch("/config/flags")).json();
    const tbody = $("flags-tbody");
    const entries = Object.entries(data.flags || {});
    tbody.innerHTML = entries
      .map(([key, enabled]) => {
        const desc = FLAG_DESCRIPTIONS[key] || "";
        const pill = enabled
          ? '<span class="pill pill-green">AKTIF</span>'
          : '<span class="pill pill-gray">MATI</span>';
        const btnLabel = enabled ? "Matikan" : "Aktifkan";
        const btnClass = enabled ? "btn-danger-outline" : "btn-primary-sm";
        return `<tr>
          <td><code>${escapeHtml(key)}</code></td>
          <td>${escapeHtml(desc)}</td>
          <td>${pill}</td>
          <td><button type="button" class="${btnClass} btn-xs js-toggle-flag" data-key="${escapeHtml(key)}" data-next="${!enabled}">${btnLabel}</button></td>
        </tr>`;
      })
      .join("");
  }

  async function loadOutdoorEval() {
    const days = $("outdoor-days").value || "14";
    const data = await (await apiFetch("/admin/outdoor/eval-summary?days=" + encodeURIComponent(days))).json();
    const cards = [
      { label: "Total Evaluasi", value: data.total_samples },
      { label: "POD (Deteksi Tepat)", value: (Number(data.pod || 0) * 100).toFixed(1) + "%" },
      { label: "FAR (Alarm Palsu)", value: (Number(data.far || 0) * 100).toFixed(1) + "%" },
      { label: "CSI (Indeks Keberhasilan)", value: (Number(data.csi || 0) * 100).toFixed(1) + "%" },
    ];
    $("outdoor-summary-grid").innerHTML = cards
      .map(
        (c) =>
          `<div class="stat-box"><div class="stat-label">${escapeHtml(c.label)}</div><div class="stat-value">${escapeHtml(c.value)}</div></div>`
      )
      .join("");
  }

  async function handleLoginSubmit(ev) {
    ev.preventDefault();
    const email = $("login-email").value.trim();
    const password = $("login-password").value;
    $("login-error").classList.add("hidden");
    try {
      const resp = await fetch("/api/v1/auth/login", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          email,
          password,
          device_platform: "web",
          device_name: "PRAKIRA Admin Web Console",
        }),
      });
      const body = await resp.json();
      if (!resp.ok) {
        throw new Error(body.message || body.detail || "Login gagal");
      }
      const token = body.data && body.data.access_token;
      if (!token) throw new Error("Token tidak ditemukan");

      sessionStorage.setItem(TOKEN_KEY, token);
      sessionStorage.setItem(EMAIL_KEY, email);

      // Verify ADMIN role right away
      await apiFetch("/admin/users?limit=1");
      showDashboard();
    } catch (e) {
      clearSession();
      showLogin(e.message === "You do not have permission to perform this action." ? "Akun ini bukan Administrator." : e.message);
    }
  }

  document.addEventListener("DOMContentLoaded", () => {
    $("login-form").addEventListener("submit", handleLoginSubmit);
    $("logout-btn").addEventListener("click", () => {
      clearSession();
      showLogin("");
    });
    $("refresh-btn").addEventListener("click", loadCurrentTab);

    document.querySelectorAll(".tab-btn").forEach((btn) => {
      btn.addEventListener("click", () => switchTab(btn.dataset.tab));
    });

    $("users-filter-btn").addEventListener("click", () => {
      usersOffset = 0;
      loadUsers();
    });
    $("activity-filter-btn").addEventListener("click", loadLoginActivity);
    $("reports-filter-btn").addEventListener("click", loadReports);
    $("outdoor-refresh-btn").addEventListener("click", loadOutdoorEval);

    $("users-pagination").addEventListener("click", (ev) => {
      if (ev.target.id === "users-prev" && usersOffset >= usersLimit) {
        usersOffset -= usersLimit;
        loadUsers();
      } else if (ev.target.id === "users-next") {
        usersOffset += usersLimit;
        loadUsers();
      }
    });

    $("users-tbody").addEventListener("click", async (ev) => {
      const btn = ev.target.closest(".js-toggle-user");
      if (!btn) return;
      try {
        await apiFetch(`/admin/users/${encodeURIComponent(btn.dataset.id)}/status`, {
          method: "PATCH",
          body: JSON.stringify({ is_active: btn.dataset.next === "true" }),
        });
        showToast("Status pengguna diperbarui.");
        await loadUsers();
      } catch (e) {
        showToast("Gagal: " + e.message);
      }
    });

    $("flags-tbody").addEventListener("click", async (ev) => {
      const btn = ev.target.closest(".js-toggle-flag");
      if (!btn) return;
      try {
        await apiFetch(`/admin/flags/${encodeURIComponent(btn.dataset.key)}`, {
          method: "PUT",
          body: JSON.stringify({ enabled: btn.dataset.next === "true", config: {} }),
        });
        showToast(`Feature flag ${btn.dataset.key} diperbarui.`);
        await loadFlags();
      } catch (e) {
        showToast("Gagal mengubah flag: " + e.message);
      }
    });

    $("reports-tbody").addEventListener("click", async (ev) => {
      const modBtn = ev.target.closest(".js-moderate");
      if (modBtn) {
        try {
          await apiFetch(`/admin/reports/${encodeURIComponent(modBtn.dataset.id)}/moderate`, {
            method: "PATCH",
            body: JSON.stringify({ action: modBtn.dataset.action }),
          });
          showToast("Moderasi laporan berhasil.");
          await loadReports();
        } catch (e) {
          showToast("Gagal moderasi: " + e.message);
        }
        return;
      }
      const photoBtn = ev.target.closest(".js-view-photo");
      if (photoBtn) {
        try {
          const resp = await apiFetch(`/admin/reports/${encodeURIComponent(photoBtn.dataset.id)}/photo`);
          const blob = await resp.blob();
          if (currentPhotoUrl) URL.revokeObjectURL(currentPhotoUrl);
          currentPhotoUrl = URL.createObjectURL(blob);
          $("photo-modal-img").src = currentPhotoUrl;
          $("photo-modal").classList.remove("hidden");
        } catch (e) {
          showToast("Gagal memuat foto: " + e.message);
        }
      }
    });

    const closeModal = () => {
      $("photo-modal").classList.add("hidden");
      if (currentPhotoUrl) {
        URL.revokeObjectURL(currentPhotoUrl);
        currentPhotoUrl = null;
      }
    };
    $("photo-modal-close").addEventListener("click", closeModal);
    $("photo-modal-backdrop").addEventListener("click", closeModal);

    if (getToken()) {
      showDashboard();
    } else {
      showLogin("");
    }
  });
})();
