"use strict";

// ====== CONFIG ======
const GITHUB_REPO = "mahfuz0712/nexus-browser"; // update source: your GitHub Releases
const SEARCH_URL = "https://www.google.com/search?q=";
const HOME_URL = "https://www.google.com";
const UPDATE_CHECK_HOURS = 6;
const DEFAULT_SHORTCUTS = [
  { name: "Google", url: "https://www.google.com" },
  { name: "YouTube", url: "https://www.youtube.com" },
  { name: "GitHub", url: "https://github.com" },
  { name: "Discord", url: "https://discord.com" },
];

const $ = (id) => document.getElementById(id);
const manifest = chrome.runtime.getManifest();

// ====== CLOCK ======
function tick() {
  const now = new Date();
  $("time").textContent = now.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit", hour12: false });
  $("date").textContent = now.toLocaleDateString("en-US", {
    weekday: "short", month: "short", day: "numeric", year: "numeric",
  });
}
tick();
setInterval(tick, 1000);

// ====== STATUS PANEL ======
function updateStatus() {
  const online = navigator.onLine;
  $("statusText").textContent = online ? "ONLINE" : "OFFLINE";
  $("statusDot").classList.toggle("off", !online);
  const c = navigator.connection;
  $("netInfo").textContent = online ? (c && c.effectiveType ? c.effectiveType : "connected") : "disconnected";
}
updateStatus();
window.addEventListener("online", updateStatus);
window.addEventListener("offline", updateStatus);
$("tzInfo").textContent = Intl.DateTimeFormat().resolvedOptions().timeZone || "-";
$("langInfo").textContent = navigator.language || "-";
$("verLine").textContent = "NEXUS  v" + manifest.version;

// ====== SEARCH ======
function looksLikeUrl(text) {
  if (/^[a-z][a-z0-9+.-]*:\/\//i.test(text)) return true;
  return !/\s/.test(text) && /^[^\s.]+\.[^\s]{2,}$/.test(text);
}
$("searchForm").addEventListener("submit", (e) => {
  e.preventDefault();
  const text = $("q").value.trim();
  if (!text) return;
  if (looksLikeUrl(text)) {
    window.location.href = /^[a-z][a-z0-9+.-]*:\/\//i.test(text) ? text : "https://" + text;
  } else {
    window.location.href = SEARCH_URL + encodeURIComponent(text);
  }
});

// ====== SIDEBAR ======
document.querySelectorAll(".side-btn").forEach((btn) => {
  btn.addEventListener("click", () => {
    if (btn.dataset.action === "home") {
      window.location.href = HOME_URL;
    } else if (btn.dataset.url) {
      chrome.tabs.create({ url: btn.dataset.url });
    }
  });
});

// ====== SHORTCUTS ======
let shortcuts = [];

function faviconUrl(pageUrl) {
  const u = new URL(chrome.runtime.getURL("/_favicon/"));
  u.searchParams.set("pageUrl", pageUrl);
  u.searchParams.set("size", "32");
  return u.toString();
}

async function loadShortcuts() {
  try {
    const data = await chrome.storage.local.get("shortcuts");
    shortcuts = Array.isArray(data.shortcuts) ? data.shortcuts : DEFAULT_SHORTCUTS.slice();
  } catch (_) {
    shortcuts = DEFAULT_SHORTCUTS.slice();
  }
  renderShortcuts();
}

function saveShortcuts() {
  chrome.storage.local.set({ shortcuts }).catch(() => {});
}

function renderShortcuts() {
  const box = $("shortcuts");
  box.textContent = "";

  shortcuts.forEach((s, i) => {
    const a = document.createElement("a");
    a.className = "tile";
    a.href = s.url;

    const img = document.createElement("img");
    img.alt = "";
    img.src = faviconUrl(s.url);
    img.addEventListener("error", () => {
      const l = document.createElement("div");
      l.className = "letter";
      l.textContent = (s.name[0] || "?").toUpperCase();
      img.replaceWith(l);
    });

    const name = document.createElement("div");
    name.className = "name";
    name.textContent = s.name;

    const rm = document.createElement("button");
    rm.className = "remove";
    rm.title = "Remove";
    rm.textContent = "\u00d7";
    rm.addEventListener("click", (e) => {
      e.preventDefault();
      e.stopPropagation();
      shortcuts.splice(i, 1);
      saveShortcuts();
      renderShortcuts();
    });

    a.append(img, name, rm);
    box.appendChild(a);
  });

  const add = document.createElement("a");
  add.className = "tile add";
  add.href = "#";
  add.innerHTML = '<div class="plus">+</div><div class="name">Add Shortcut</div>';
  add.addEventListener("click", (e) => {
    e.preventDefault();
    $("modal").hidden = false;
    $("addName").focus();
  });
  box.appendChild(add);
}

$("addCancel").addEventListener("click", () => { $("modal").hidden = true; });
$("addForm").addEventListener("submit", (e) => {
  e.preventDefault();
  const name = $("addName").value.trim();
  let url = $("addUrl").value.trim();
  if (!name || !url) return;
  if (!/^[a-z][a-z0-9+.-]*:\/\//i.test(url)) url = "https://" + url;
  try { new URL(url); } catch (_) { return; }
  shortcuts.push({ name, url });
  saveShortcuts();
  renderShortcuts();
  $("addForm").reset();
  $("modal").hidden = true;
});

loadShortcuts();

// ====== UPDATE CHECK (GitHub Releases only) ======
function parseVersion(v) {
  return String(v).replace(/^v/i, "").split(".").map((n) => parseInt(n, 10) || 0);
}
function isNewer(remote, local) {
  const a = parseVersion(remote), b = parseVersion(local);
  for (let i = 0; i < Math.max(a.length, b.length); i++) {
    const x = a[i] || 0, y = b[i] || 0;
    if (x > y) return true;
    if (x < y) return false;
  }
  return false;
}

async function checkUpdate() {
  try {
    const stored = await chrome.storage.local.get(["updateCheckedAt", "updateInfo", "updateDismissed"]);
    let info = stored.updateInfo;
    const fresh = stored.updateCheckedAt && Date.now() - stored.updateCheckedAt < UPDATE_CHECK_HOURS * 3600 * 1000;

    if (!fresh) {
      const res = await fetch(`https://api.github.com/repos/${GITHUB_REPO}/releases/latest`, {
        headers: { Accept: "application/vnd.github+json" },
      });
      if (!res.ok) return;
      const rel = await res.json();
      info = { tag: rel.tag_name, url: rel.html_url };
      await chrome.storage.local.set({ updateCheckedAt: Date.now(), updateInfo: info });
    }

    if (info && isNewer(info.tag, manifest.version) && stored.updateDismissed !== info.tag) {
      $("updateText").textContent = `Nexus ${info.tag} is available (you have v${manifest.version}).`;
      $("updateLink").href = info.url;
      $("updateBanner").hidden = false;
      $("updateClose").onclick = () => {
        $("updateBanner").hidden = true;
        chrome.storage.local.set({ updateDismissed: info.tag });
      };
    }
  } catch (_) { /* offline or rate-limited: ignore */ }
}
checkUpdate();

// ====== HOLOGRAPHIC GLOBE ======
(function globe() {
  const canvas = $("globe");
  const ctx = canvas.getContext("2d");
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  let W = 0, H = 0;

  function resize() {
    W = canvas.clientWidth; H = canvas.clientHeight;
    canvas.width = W * dpr; canvas.height = H * dpr;
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  }
  window.addEventListener("resize", resize);
  resize();

  // pseudo "land" mask so the sphere looks like continents, not a uniform ball
  function isLand(lat, lon) {
    const v = Math.sin(lon * 2.1 + 0.6) * Math.cos(lat * 1.7) +
              0.6 * Math.sin(lat * 4.3 + lon * 1.3) +
              0.4 * Math.cos(lon * 5.2 - lat * 2.2);
    return v > 0.55;
  }

  const pts = [];
  const N = 2600;
  for (let i = 0; i < N; i++) {
    const y = 1 - (i / (N - 1)) * 2;
    const r = Math.sqrt(1 - y * y);
    const theta = Math.PI * (3 - Math.sqrt(5)) * i;
    const lat = Math.asin(y);
    const lon = Math.atan2(Math.sin(theta) * r, Math.cos(theta) * r);
    pts.push({ x: Math.cos(theta) * r, y, z: Math.sin(theta) * r, land: isLand(lat, lon) });
  }

  let angle = 0;
  function frame() {
    ctx.clearRect(0, 0, W, H);
    const R = Math.min(W, H) * 0.30;
    const cx = W / 2, cy = H * 0.40;

    // glow
    const g = ctx.createRadialGradient(cx, cy, R * 0.6, cx, cy, R * 1.35);
    g.addColorStop(0, "rgba(25,184,255,0.18)");
    g.addColorStop(1, "rgba(25,184,255,0)");
    ctx.fillStyle = g;
    ctx.beginPath(); ctx.arc(cx, cy, R * 1.35, 0, Math.PI * 2); ctx.fill();

    // outline + rings
    ctx.strokeStyle = "rgba(25,184,255,0.55)"; ctx.lineWidth = 1.5;
    ctx.beginPath(); ctx.arc(cx, cy, R, 0, Math.PI * 2); ctx.stroke();
    ctx.strokeStyle = "rgba(25,184,255,0.25)"; ctx.lineWidth = 1;
    ctx.beginPath(); ctx.ellipse(cx, cy, R * 1.5, R * 0.28, 0, 0, Math.PI * 2); ctx.stroke();
    ctx.setLineDash([6, 8]);
    ctx.beginPath(); ctx.arc(cx, cy, R * 1.22, 0, Math.PI * 2); ctx.stroke();
    ctx.setLineDash([]);

    // dots
    const cosA = Math.cos(angle), sinA = Math.sin(angle);
    for (const p of pts) {
      const x = p.x * cosA + p.z * sinA;
      const z = -p.x * sinA + p.z * cosA;
      if (z < -0.05) continue;
      const a = 0.15 + 0.85 * z;
      const size = p.land ? 1.7 : 0.9;
      ctx.fillStyle = p.land
        ? `rgba(60,200,255,${a})`
        : `rgba(25,120,200,${a * 0.45})`;
      ctx.fillRect(cx + x * R, cy - p.y * R, size, size);
    }

    if (!reduce) angle += 0.0035;
    requestAnimationFrame(frame);
  }
  frame();
})();
