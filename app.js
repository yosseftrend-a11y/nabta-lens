{
/* ============ إعدادات الكشف ============ */
const CFG = {
  holdMs: 2500,     // لازم الزائر يفضل جنب نفس النبتة المدة دي قبل ما الكارت يفتح
  openRadius: 6,    // أقصى مسافة (متر) علشان الكارت يفتح أوتوماتيك
  margin: 2.5,      // لازم أقرب نبتة تبقى أقرب من التانية بالفرق ده، غير كده نعرض أقرب ٣
  nearRadius: 15,   // تحت المسافة دي نعرض "إنت قريب من"
  unlockDist: 8,    // النبتة اللي الزائر قفل كارتها متفتحش تاني غير لما يبعد عنها المسافة دي
  windowMs: 3000,   // متوسط قرايات آخر ٣ ثواني
  walkSpeed: 2.4    // سرعة المشي في العرض التجريبي (متر/ثانية)
};

const PLANTS = window.NABTA_PLANTS || [];
const ZONES = window.NABTA_ZONES || [];
const byId = Object.fromEntries(PLANTS.map(p => [p.id, p]));
const zoneName = id => (ZONES.find(z => z.id === id) || {}).name || "";
const $ = s => document.querySelector(s);
const esc = v => String(v).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const num = n => Math.round(n).toLocaleString("ar-EG");
const meters = d => d < 1.5 ? "جنبك" : `${num(d)} م`;
const store = {
  get(k, d) { try { const v = localStorage.getItem("nabta:" + k); return v == null ? d : JSON.parse(v); } catch (e) { return d; } },
  set(k, v) { try { localStorage.setItem("nabta:" + k, JSON.stringify(v)); } catch (e) { /* مش مهم */ } }
};
const recorded = store.get("geo", {});
const geoOf = p => recorded[p.id] || p.geo;

/* ============ رسم النباتات (SVG) ============ */
let uid = 0;
function seeded(str) {
  let s = 7; for (const c of str) s = (s * 31 + c.charCodeAt(0)) % 2147483647;
  return () => (s = s * 16807 % 2147483647) / 2147483647;
}
function shade(hex, f) {
  const n = parseInt(hex.slice(1), 16), ch = [n >> 16, n >> 8 & 255, n & 255];
  return "#" + ch.map(v => Math.max(0, Math.min(255, Math.round(f < 0 ? v * (1 + f) : v + (255 - v) * f))).toString(16).padStart(2, "0")).join("");
}
function art(p, attrs = "", hero = false) {
  const a = p.art, r = seeded(p.id), id = "g" + (++uid), L = a.leaf, out = [];
  const pc = hero ? ' class="petal"' : "";
  const stems = a.stems || 4, size = a.size || 1;
  const fan = i => (stems === 1 ? 0 : -1 + 2 * i / (stems - 1)) * (a.type === "succulent" ? 72 : 48) + (r() - .5) * 12;
  const tip = (ang, len) => { const t = ang * Math.PI / 180; return [100 + Math.sin(t) * len, 150 - Math.cos(t) * len]; };
  const stem = (x, y, w = 2.2) => `<path d="M100 150 Q${(100 + x) / 2 + (r() - .5) * 10} ${(150 + y) / 2} ${x} ${y}" stroke="${shade(L, -.25)}" stroke-width="${w}" fill="none" stroke-linecap="round"/>`;
  const along = (x, y, t) => [100 + (x - 100) * t, 150 + (y - 150) * t];

  for (let i = 0; i < stems; i++) {
    const ang = fan(i);
    if (a.type === "leafy") {
      const [x, y] = tip(ang, (62 + r() * 30) * size); out.push(stem(x, y));
      [.35, .55, .75, .95].forEach((t, k) => {
        const [lx, ly] = along(x, y, t), rot = ang + (k % 2 ? 48 : -48), c = shade(L, (r() - .5) * .25);
        out.push(`<g transform="translate(${lx} ${ly}) rotate(${rot})"><ellipse cx="0" cy="-${9 * size}" rx="${6.5 * size}" ry="${10.5 * size}" fill="${c}"/><path d="M0 0V-${17 * size}" stroke="${shade(c, -.3)}" stroke-width=".9"/></g>`);
      });
      if (a.flower && i % 2 === 0) for (let k = 0; k < 5; k++) out.push(`<circle${pc} cx="${x + (r() - .5) * 4}" cy="${y - 4 - k * 4}" r="2.4" fill="${a.flower}"/>`);
    } else if (a.type === "needle") {
      const [x, y] = tip(ang * .8, a.short ? 34 + r() * 22 : 60 + r() * 34); out.push(stem(x, y, 2.6));
      for (let t = .2; t <= 1; t += .07) {
        const [lx, ly] = along(x, y, t), len = a.short ? 4 : 7;
        out.push(`<path d="M${lx} ${ly}l${-len} ${-len * .6}M${lx} ${ly}l${len} ${-len * .6}" stroke="${shade(L, (r() - .5) * .3)}" stroke-width="2.3" stroke-linecap="round"/>`);
        if (t > .55 && r() < .35) out.push(`<circle${pc} cx="${lx + (r() - .5) * 8}" cy="${ly - 2}" r="2.3" fill="${a.flower}"/>`);
      }
    } else if (a.type === "daisy") {
      const [x, y] = tip(ang * .9, 50 + r() * 50); out.push(stem(x, y, 1.6));
      const [lx, ly] = along(x, y, .4);
      out.push(`<path d="M${lx} ${ly}q-9 -4 -13 -12M${lx} ${ly}q9 -5 12 -13" stroke="${L}" stroke-width="1.6" fill="none" stroke-linecap="round"/>`);
      const petals = Array.from({ length: 12 }, (_, k) => `<ellipse cx="0" cy="-6.5" rx="2.1" ry="4.6" fill="${a.flower}" transform="rotate(${k * 30})"/>`).join("");
      out.push(`<g transform="translate(${x} ${y})"><g${pc}>${petals}<circle r="4" fill="${a.eye}"/></g></g>`);
    } else if (a.type === "umbel") {
      const [x, y] = tip(ang * .75, (a.tall ? 88 : 62) + r() * 26); out.push(stem(x, y, 2));
      for (let t = .25; t < .85; t += .2) {
        const [lx, ly] = along(x, y, t);
        out.push(`<path d="M${lx} ${ly}q-10 -6 -16 -18M${lx} ${ly}q10 -6 16 -18M${lx} ${ly}q-4 -8 -4 -20" stroke="${shade(L, (r() - .5) * .2)}" stroke-width="1.3" fill="none" stroke-linecap="round"/>`);
      }
      const rays = Array.from({ length: 7 }, (_, k) => { const ra = (-60 + k * 20) * Math.PI / 180, ex = x + Math.sin(ra) * 13, ey = y - Math.cos(ra) * 9 - 3;
        return `<path d="M${x} ${y}L${ex} ${ey}" stroke="${L}" stroke-width="1"/><g${pc}><circle cx="${ex}" cy="${ey}" r="2.6" fill="${a.flower}"/><circle cx="${ex - 2}" cy="${ey + 1.5}" r="1.8" fill="${a.flower}"/><circle cx="${ex + 2}" cy="${ey + 1.5}" r="1.8" fill="${a.flower}"/></g>`; });
      out.push(rays.join(""));
    } else if (a.type === "succulent") {
      const len = 46 + r() * 40, [x, y] = tip(ang, len), t = ang * Math.PI / 180, nx = Math.cos(t) * 8, ny = Math.sin(t) * 8;
      out.push(`<path d="M${100 - nx} ${150 - ny} Q${(100 + x) / 2 - nx} ${(150 + y) / 2 - ny} ${x} ${y} Q${(100 + x) / 2 + nx} ${(150 + y) / 2 + ny} ${100 + nx} ${150 + ny}Z" fill="url(#${id}s)"/>`);
      for (let k = 0; k < 4; k++) { const [sx, sy] = along(x, y, .3 + k * .15); out.push(`<circle cx="${sx}" cy="${sy}" r="1.2" fill="#ffffff" opacity=".55"/>`); }
    } else if (a.type === "lobed") {
      const [x, y] = tip(ang, 40 + r() * 42); out.push(stem(x, y, 2));
      [.45, .8].forEach(t => { const [lx, ly] = along(x, y, t), c = shade(L, (r() - .5) * .25), s = r() < .5 ? -1 : 1;
        out.push(`<g transform="translate(${lx + s * 9} ${ly - 3})" fill="${c}"><circle r="7"/><circle cx="-6" cy="-3" r="5.2"/><circle cx="6" cy="-3" r="5.2"/><circle cy="-7" r="5.2"/></g>`); });
      if (i % 2 === 0) out.push(`<g transform="translate(${x} ${y - 3})"><g${pc}>${[0, 72, 144, 216, 288].map(d => `<circle cx="${Math.sin(d * Math.PI / 180) * 5}" cy="${-Math.cos(d * Math.PI / 180) * 5}" r="3.6" fill="${a.flower}"/>`).join("")}<circle r="2" fill="${shade(a.flower, -.35)}"/></g></g>`);
    } else if (a.type === "flower") {
      const [x, y] = tip(ang * 1.1, 74 + r() * 26); out.push(stem(x, y, 3));
      [.35, .62].forEach((t, k) => { const [lx, ly] = along(x, y, t), rot = ang + (k ? 55 : -55);
        out.push(`<g transform="translate(${lx} ${ly}) rotate(${rot})" fill="${shade(L, (r() - .5) * .2)}"><ellipse cy="-12" rx="6" ry="12"/><ellipse cy="-9" rx="5" ry="10" transform="rotate(-35)"/><ellipse cy="-9" rx="5" ry="10" transform="rotate(35)"/></g>`); });
      if (i === 1) out.push(`<g transform="translate(${x} ${y})"><g${pc}>${[0, 72, 144, 216, 288].map(d => `<ellipse cy="-9" rx="7" ry="9.5" fill="${shade(a.flower, .45)}" transform="rotate(${d})"/>`).join("")}<circle r="5" fill="${a.flower}"/></g></g>`);
      else out.push(`<path${pc} d="M${x} ${y + 2}c-6 -4 -6 -14 0 -20c6 6 6 16 0 20z" fill="${a.flower}"/>`);
    }
  }
  return `<svg ${attrs} viewBox="0 0 200 200" aria-hidden="true">
    <defs><linearGradient id="${id}p" x1="0" x2="1"><stop offset="0" stop-color="#d77a4d"/><stop offset="1" stop-color="#a64e27"/></linearGradient>
    <linearGradient id="${id}s" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="${shade(L, -.2)}"/><stop offset="1" stop-color="${shade(L, .25)}"/></linearGradient></defs>
    <ellipse cx="100" cy="196" rx="44" ry="4" fill="#000" opacity=".18"/>
    ${out.join("")}
    <path d="M70 158H130L123 195H77Z" fill="url(#${id}p)"/><rect x="63" y="148" width="74" height="12" rx="3" fill="#c96a3d"/><rect x="63" y="148" width="74" height="4" rx="2" fill="#e08a5c"/>
  </svg>`;
}

/* ============ الحالة ============ */
const S = {
  mode: null, fixes: [], pos: null, acc: null, truth: { x: 30.5, y: 39 }, target: null, noise: 3,
  candidate: null, candSince: 0, suppressed: new Set(), openId: null, base: "tour", watchId: null,
  demoTimer: null, raf: null, track: [], sheetKey: "", world: null, flash: null
};

/* ============ الإحداثيات ============ */
let origin = null;
function computeOrigin() {
  const g = PLANTS.map(geoOf).filter(Boolean);
  origin = g.length ? { lat: g.reduce((s, v) => s + v.lat, 0) / g.length, lng: g.reduce((s, v) => s + v.lng, 0) / g.length } : null;
}
function toXY(lat, lng) {
  const kx = 111320 * Math.cos(origin.lat * Math.PI / 180);
  return { x: (lng - origin.lng) * kx, y: -(lat - origin.lat) * 110540 };
}
function plantXY(p) {
  if (S.mode === "demo") return p.pos;
  const g = geoOf(p); if (!g) return null;
  const v = toXY(g.lat, g.lng); return { x: v.x - S.world.ox, y: v.y - S.world.oy };
}
const dist = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);

/* ============ الخريطة ============ */
function buildWorld() {
  if (S.mode === "demo") { S.world = { w: 60, h: 41, ox: 0, oy: 0, zones: ZONES }; return; }
  const pts = PLANTS.filter(geoOf).map(p => ({ p, ...toXY(geoOf(p).lat, geoOf(p).lng) }));
  const pad = 8, minX = Math.min(...pts.map(v => v.x)) - pad, minY = Math.min(...pts.map(v => v.y)) - pad;
  const maxX = Math.max(...pts.map(v => v.x)) + pad, maxY = Math.max(...pts.map(v => v.y)) + pad;
  const zones = ZONES.map(z => { const zp = pts.filter(v => v.p.zone === z.id); if (!zp.length) return null;
    const x0 = Math.min(...zp.map(v => v.x)) - 3, y0 = Math.min(...zp.map(v => v.y)) - 4;
    return { ...z, x: x0 - minX, y: y0 - minY, w: Math.max(...zp.map(v => v.x)) + 3 - x0, h: Math.max(...zp.map(v => v.y)) + 3 - y0 }; }).filter(Boolean);
  S.world = { w: maxX - minX, h: maxY - minY, ox: minX, oy: minY, zones };
}
const leaf = '<path d="M0 -1.15C.95 -.5 .95 .6 0 1.15C-.95 .6 -.95 -.5 0 -1.15Z" transform="rotate(40)"/>';
function renderMap() {
  const W = S.world, svg = $("#map");
  svg.setAttribute("viewBox", `0 0 ${W.w} ${W.h}`);
  svg.setAttribute("preserveAspectRatio", "xMidYMid meet");
  const paths = S.mode === "demo" ? `<rect x="0" y="18.2" width="60" height="4.6" fill="var(--path)"/><rect x="29" y="0" width="4.6" height="41" fill="var(--path)"/><text x="31.3" y="40.3" text-anchor="middle" class="zone-name">المدخل</text>` : "";
  const zones = W.zones.map(z => `<rect class="zone-bed" x="${z.x}" y="${z.y}" width="${z.w}" height="${z.h}" rx="2" fill="${esc(z.tint)}"/><text class="zone-name" x="${z.x + z.w / 2}" y="${z.y + 2.9}" text-anchor="middle">${esc(z.name)}</text>`).join("");
  const pins = PLANTS.map(p => { const v = plantXY(p); if (!v) return "";
    return `<g class="pin" id="pin-${esc(p.id)}" data-id="${esc(p.id)}" transform="translate(${v.x} ${v.y})"><g class="pin-in"><circle class="base" r="1.9"/>${leaf}<text class="pin-name" y="-2.9" text-anchor="middle" visibility="hidden">${esc(p.name.split(" (")[0])}</text></g></g>`; }).join("");
  svg.innerHTML = `<rect width="${W.w}" height="${W.h}" fill="var(--map)"/>${paths}${zones}
    <g id="target" visibility="hidden"><path d="M-1 -1L1 1M1 -1L-1 1" stroke="var(--muted)" stroke-width=".35" stroke-linecap="round"/></g>
    <circle id="truth" r=".6" fill="none" stroke="var(--muted)" stroke-width=".25" stroke-dasharray=".4 .3" visibility="hidden"/>
    ${pins}
    <g id="you" visibility="hidden"><circle class="you-ring" id="you-acc" r="3"/><g class="pin-in"><circle class="pulse" r="1.3"/><circle class="you-dot" r="1.2"/></g></g>`;
  fitMap();
}
/* الدبابيس والكلام يفضلوا بنفس الحجم على الشاشة مهما كبرت الخريطة */
function fitMap() {
  const svg = $("#map"); if (!S.world || !svg.clientWidth) return;
  const px = Math.min(svg.clientWidth / S.world.w, svg.clientHeight / S.world.h);
  svg.style.setProperty("--k", Math.max(.45, Math.min(1.3, 6.5 / px)).toFixed(3));
}
const mapRO = new ResizeObserver(fitMap); mapRO.observe($("#map"));
function updateMap(hot) {
  const you = $("#you"); if (!you) return;
  if (S.pos) { you.setAttribute("visibility", "visible"); you.setAttribute("transform", `translate(${S.pos.x} ${S.pos.y})`); $("#you-acc").setAttribute("r", Math.max(1.5, S.acc || 3)); }
  const t = $("#truth"), g = $("#target");
  if (S.mode === "demo") { t.setAttribute("visibility", "visible"); t.setAttribute("cx", S.truth.x); t.setAttribute("cy", S.truth.y); }
  if (S.target) { g.setAttribute("visibility", "visible"); g.setAttribute("transform", `translate(${S.target.x} ${S.target.y})`); } else g.setAttribute("visibility", "hidden");
  const hotSet = new Set(hot); if (S.flash) hotSet.add(S.flash);
  document.querySelectorAll(".pin").forEach(el => { const on = hotSet.has(el.dataset.id); el.classList.toggle("hot", on); el.querySelector("text").setAttribute("visibility", on ? "visible" : "hidden"); });
}

/* ============ تقدير المكان + قرار الفتح ============ */
function onFix(f) {
  const now = f.t;
  S.fixes.push(f); S.fixes = S.fixes.filter(v => now - v.t <= CFG.windowMs);
  let sw = 0, sx = 0, sy = 0;
  for (const v of S.fixes) { const w = 1 / Math.max(1, v.acc) ** 2; sw += w; sx += v.x * w; sy += v.y * w; }
  S.pos = { x: sx / sw, y: sy / sw };
  const accs = S.fixes.map(v => v.acc).sort((a, b) => a - b); S.acc = accs[Math.floor(accs.length / 2)];
  S.track.push({ ...S.pos, t: now }); S.track = S.track.filter(v => now - v.t <= 2000);
  setChip(S.acc); evaluate();
}
/* الزائر واقف؟ (سرعته في آخر ثانيتين أقل من ٠٫٧ متر/ثانية) */
function standing() {
  const t = S.track; if (t.length < 2) return true;
  const a = t[0], b = t[t.length - 1], dt = (b.t - a.t) / 1000;
  return dt < .5 || dist(a, b) / dt < .7;
}
function evaluate() {
  if (!S.pos) { renderSheet({ state: "locating" }); return; }
  const list = PLANTS.map(p => ({ p, v: plantXY(p) })).filter(o => o.v).map(o => ({ p: o.p, d: dist(S.pos, o.v), v: o.v })).sort((a, b) => a.d - b.d);
  if (!list.length) { renderSheet({ state: "nodata" }); return; }
  for (const id of [...S.suppressed]) { const o = list.find(l => l.p.id === id); if (!o || o.d > CFG.unlockDist) S.suppressed.delete(id); }
  const [a, b] = list, openR = Math.max(CFG.openRadius, Math.min(S.acc || 0, 8));
  const clear = !b || b.d - a.d >= CFG.margin;
  const now = performance.now();
  if (!S.openId && a.d <= openR && clear && !S.suppressed.has(a.p.id)) {
    // العدّاد بيبدأ من لحظة ما الزائر يقف جنب النبتة، ويتصفّر لو اتحرك
    const still = standing();
    if (!still) S.candidate = null;
    else {
      if (S.candidate !== a.p.id) { S.candidate = a.p.id; S.candSince = now; }
      const left = CFG.holdMs - (now - S.candSince);
      if (left <= 0) { openPlant(a.p.id, true); return; }
      renderSheet({ state: "lock", a, left: Math.max(600, left) }); updateMap([a.p.id]); return;
    }
  } else S.candidate = null;
  if (a.d <= CFG.nearRadius) { const near = list.filter(l => l.d <= CFG.nearRadius + 4).slice(0, 3); renderSheet({ state: "near", near }); updateMap(near.slice(0, 1).map(l => l.p.id)); }
  else { renderSheet({ state: "walk", a }); updateMap([a.p.id]); }
}
function setChip(acc) {
  const c = $("#acc-chip"); c.className = "chip " + (acc <= 5 ? "good" : acc <= 10 ? "ok" : "weak");
  c.textContent = `دقة الموقع ± ${num(acc)} م`;
}

/* ============ اللوحة اللي تحت الخريطة ============ */
function renderSheet(st) {
  const el = $("#sheet");
  let key = st.state;
  if (st.state === "lock") key += st.a.p.id;
  if (st.state === "near") key += st.near.map(n => n.p.id + Math.round(n.d)).join();
  if (st.state === "walk") key += st.a.p.id + Math.round(st.a.d) + Math.round(bearing(st.a.v) / 15);
  if (key === S.sheetKey) return; S.sheetKey = key;
  const mini = p => art(p, 'class="mini"');
  if (st.state === "locating") el.innerHTML = `<p class="kicker">ثانية واحدة</p><p class="big">بنحدد مكانك في المعرض…</p><p class="fine">لو الموبايل سألك عن الموقع، اختار "السماح".</p>`;
  else if (st.state === "nodata") el.innerHTML = `<p class="big">أماكن النباتات لسه متسجلتش</p><p class="fine">الفريق يسجّلها من وضع الفريق قبل المعرض.</p><button class="btn ghost" type="button" data-act="demo">جرّب العرض التجريبي</button>`;
  else if (st.state === "denied") el.innerHTML = `<p class="big">محتاجين إذن الموقع</p><p>من غير الموقع مش هنعرف إنت جنب أنهي نبتة. فعّل الموقع للمتصفح من الإعدادات، أو تصفّح كل النباتات.</p><button class="btn ghost" type="button" data-act="demo">جرّب العرض التجريبي</button>`;
  else if (st.state === "lock") el.innerHTML = `<div class="lock"><svg class="ring go" viewBox="0 0 54 54" style="--hold:${Math.round(st.left)}ms"><circle class="track" cx="27" cy="27" r="22"/><circle class="fill" cx="27" cy="27" r="22"/></svg><div><p class="kicker">إنت جنب</p><p class="big">${esc(byId[st.a.p.id].name)}</p></div></div><p class="fine">اقف مكانك ثانيتين وكارتها هيفتح لوحده.</p>`;
  else if (st.state === "near") el.innerHTML = `<p class="kicker">إنت قريب من النباتات دي. دوس على اللي قدامك:</p><div class="cands">${st.near.map(n => `<button class="cand" type="button" data-open="${esc(n.p.id)}">${mini(n.p)}<b>${esc(n.p.name.split(" (")[0])}</b><span class="dist">${meters(n.d)}</span></button>`).join("")}</div>`;
  else if (st.state === "walk") el.innerHTML = `<p class="kicker">اتمشى في المعرض، وأول ما تقرّب من نبتة هتعرّفك بنفسها.</p><div class="nearest"><span class="arrow"><svg viewBox="0 0 24 24" style="transform:rotate(${bearing(st.a.v)}deg)"><path d="M12 3l7 16-7-4-7 4z"/></svg></span><div><p class="kicker">أقرب نبتة</p><p class="big">${esc(st.a.p.name)} <span class="dist">· ${meters(st.a.d)}</span></p></div></div>`;
}
const bearing = v => S.pos ? Math.atan2(v.y - S.pos.y, v.x - S.pos.x) * 180 / Math.PI + 90 : 0;

/* ============ مصادر الموقع ============ */
function stopSources() {
  if (S.watchId != null && navigator.geolocation) navigator.geolocation.clearWatch(S.watchId);
  clearInterval(S.demoTimer); cancelAnimationFrame(S.raf); S.watchId = null;
}
function startDemo(msg) {
  stopSources(); S.mode = "demo"; S.fixes = []; S.track = []; S.pos = null; S.sheetKey = ""; S.suppressed.clear();
  buildWorld(); renderMap();
  $("#demo-bar").hidden = false;
  $("#demo-msg").textContent = msg || "عرض تجريبي: دوس على أي مكان في الخريطة علشان تمشي له.";
  const gauss = () => Math.sqrt(-2 * Math.log(1 - Math.random())) * Math.cos(2 * Math.PI * Math.random());
  const emit = () => onFix({ x: S.truth.x + gauss() * S.noise * .6, y: S.truth.y + gauss() * S.noise * .6, acc: S.noise * 1.4 + 1.5, t: performance.now() });
  let last = performance.now();
  const step = now => {
    const dt = (now - last) / 1000; last = now;
    if (S.target) { const d = dist(S.truth, S.target), m = CFG.walkSpeed * dt;
      if (d <= m) { S.truth = { ...S.target }; S.target = null; } else { S.truth = { x: S.truth.x + (S.target.x - S.truth.x) / d * m, y: S.truth.y + (S.target.y - S.truth.y) / d * m }; }
      updateMap([...document.querySelectorAll(".pin.hot")].map(e => e.dataset.id)); }
    S.raf = requestAnimationFrame(step);
  };
  S.raf = requestAnimationFrame(step);
  emit(); S.demoTimer = setInterval(emit, 500);
}
function startGPS() {
  computeOrigin();
  if (!origin) { startDemo("أماكن النباتات الحقيقية لسه متسجلتش، فده عرض تجريبي. دوس على الخريطة علشان تمشي."); return; }
  if (!navigator.geolocation) { startDemo("الجهاز ده مش بيدعم تحديد الموقع، فده عرض تجريبي."); return; }
  stopSources(); S.mode = "gps"; S.fixes = []; S.track = []; S.pos = null; S.sheetKey = ""; $("#demo-bar").hidden = true;
  buildWorld(); renderMap(); renderSheet({ state: "locating" });
  S.watchId = navigator.geolocation.watchPosition(pos => {
    const v = toXY(pos.coords.latitude, pos.coords.longitude);
    onFix({ x: v.x - S.world.ox, y: v.y - S.world.oy, acc: pos.coords.accuracy, t: performance.now() });
  }, err => {
    if (err.code === 1) startDemo("إذن الموقع مش متاح هنا، فده عرض تجريبي. دوس على الخريطة علشان تمشي.");
  }, { enableHighAccuracy: true, maximumAge: 0, timeout: 20000 });
}

/* ============ كارت النبتة ============ */
let lastFocus = null;
function openPlant(id, auto) {
  const p = byId[id]; if (!p) return;
  S.openId = id; S.candidate = null; lastFocus = document.activeElement;
  const pin = document.getElementById("pin-" + id), box = $("#v-plant");
  if (pin && !$("#v-tour").hidden) { const r = pin.getBoundingClientRect(); box.style.setProperty("--bx", r.left + r.width / 2 + "px"); box.style.setProperty("--by", r.top + r.height / 2 + "px"); }
  else { box.style.setProperty("--bx", "50%"); box.style.setProperty("--by", "40%"); }
  $("#p-art").innerHTML = art(p, "", true);
  $("#p-zone").textContent = zoneName(p.zone);
  $("#p-name").textContent = p.name; $("#p-latin").textContent = p.latin; $("#p-family").textContent = p.family;
  $("#p-about").textContent = p.about; $("#p-fact").textContent = p.fact;
  $("#p-uses").innerHTML = p.uses.map(u => `<li>${esc(u)}</li>`).join("");
  const icons = {
    water: '<svg viewBox="0 0 36 36"><path d="M18 5c5 7 9 12 9 17a9 9 0 0 1-18 0c0-5 4-10 9-17z" fill="#4a90c2"/><path d="M14 23a4 4 0 0 0 4 4" stroke="#fff" stroke-width="2" fill="none" stroke-linecap="round"/></svg>',
    sun: '<svg viewBox="0 0 36 36"><circle cx="18" cy="18" r="7" fill="#f2b705"/><g stroke="#f2b705" stroke-width="2.4" stroke-linecap="round"><path d="M18 4v4M18 28v4M4 18h4M28 18h4M8 8l3 3M25 25l3 3M28 8l-3 3M11 25l-3 3"/></g></svg>',
    soil: '<svg viewBox="0 0 36 36"><path d="M4 20h28v10H4z" fill="#8a5a3b"/><path d="M4 20q7-4 14 0t14 0" fill="#a86f49"/><path d="M18 20V9" stroke="#3f9b4f" stroke-width="2.2"/><path d="M18 13q-6-1-7-6 6 0 7 6zM18 11q5-1 6-6-5 0-6 6z" fill="#3f9b4f"/></svg>',
    season: '<svg viewBox="0 0 36 36"><rect x="6" y="9" width="24" height="21" rx="3" fill="none" stroke="#1f5c35" stroke-width="2.2"/><path d="M6 15h24M12 6v6M24 6v6" stroke="#1f5c35" stroke-width="2.2" stroke-linecap="round"/><circle cx="18" cy="22" r="3" fill="#c0643a"/></svg>'
  };
  const labels = { water: "الري", sun: "الشمس", soil: "التربة", season: "الموسم" };
  $("#p-care").innerHTML = Object.keys(labels).map(k => `<div>${icons[k]}<b>${labels[k]}</b><span>${esc(p.care[k])}</span></div>`).join("");
  box.hidden = false; box.classList.remove("open"); void box.offsetWidth; box.classList.add("open");
  box.querySelector(".plant-inner").scrollTop = 0;
  if (auto) { try { navigator.vibrate && navigator.vibrate([30, 40, 60]); } catch (e) { /* مش مدعوم */ } }
  if (location.hash !== "#plant-" + id) history.pushState(null, "", "#plant-" + id);
  setTimeout(() => $("#p-close").focus({ preventScroll: true }), 400);
}
function closePlant(fromRoute) {
  if (!S.openId) return;
  const id = S.openId; S.openId = null; stopSpeak();
  const box = $("#v-plant"); box.classList.remove("open"); box.hidden = true;
  if (S.mode) { S.suppressed.add(id); S.sheetKey = ""; evaluate(); }
  if (!fromRoute) history.pushState(null, "", "#" + S.base);
  if (lastFocus && lastFocus.focus) lastFocus.focus({ preventScroll: true });
}
let speaking = false;
function stopSpeak() { if (window.speechSynthesis) speechSynthesis.cancel(); speaking = false; $("#p-speak").lastChild.textContent = "اسمع"; }
$("#p-speak").addEventListener("click", () => {
  if (!window.speechSynthesis) return;
  if (speaking) { stopSpeak(); return; }
  const p = byId[S.openId]; if (!p) return;
  const u = new SpeechSynthesisUtterance(`${p.name}. ${p.about} ${p.uses.join(". ")}`);
  u.lang = "ar-EG"; u.rate = .95; u.onend = stopSpeak;
  try { speechSynthesis.speak(u); speaking = true; $("#p-speak").lastChild.textContent = "إيقاف"; } catch (e) { stopSpeak(); }
});
if (!window.speechSynthesis) $("#p-speak").hidden = true;
$("#p-close").addEventListener("click", () => closePlant(false));
$("#p-map").addEventListener("click", () => {
  const id = S.openId; S.base = "tour"; closePlant(false); S.flash = id; setTimeout(() => { S.flash = null; }, 4000);
  route(); updateMap([id]);
});
document.addEventListener("keydown", e => { if (e.key === "Escape" && S.openId) closePlant(false); });

/* ============ كل النباتات ============ */
let zoneFilter = "all";
const norm = s => s.toLowerCase().replace(/[ً-ْـ]/g, "").replace(/[أإآ]/g, "ا").replace(/ة/g, "ه").replace(/ى/g, "ي");
function renderList() {
  $("#filters").innerHTML = [{ id: "all", name: "الكل" }, ...ZONES].map(z => `<button type="button" data-zone="${esc(z.id)}" aria-pressed="${z.id === zoneFilter}">${esc(z.name)}</button>`).join("");
  const q = norm($("#q").value.trim());
  const items = PLANTS.filter(p => (zoneFilter === "all" || p.zone === zoneFilter) && (!q || norm(p.name + " " + p.latin).includes(q)));
  $("#grid").innerHTML = items.map(p => `<button class="card" type="button" data-open="${esc(p.id)}">${art(p, 'class="mini"')}<b>${esc(p.name)}</b><i>${esc(p.latin)}</i></button>`).join("");
  $("#empty").hidden = items.length > 0;
}
$("#q").addEventListener("input", renderList);
$("#filters").addEventListener("click", e => { const b = e.target.closest("[data-zone]"); if (b) { zoneFilter = b.dataset.zone; renderList(); } });

/* ============ وضع الفريق ============ */
const T = { watch: null, accs: [] };
function geoBlocked() { $("#team-geo-note").hidden = false; }
function stopTest() { if (T.watch != null) navigator.geolocation.clearWatch(T.watch); T.watch = null; $("#t-toggle").textContent = "ابدأ الاختبار"; }
$("#t-toggle").addEventListener("click", () => {
  if (T.watch != null) { stopTest(); return; }
  if (!navigator.geolocation) { geoBlocked(); return; }
  T.accs = []; $("#t-toggle").textContent = "وقّف الاختبار";
  T.watch = navigator.geolocation.watchPosition(pos => {
    const a = pos.coords.accuracy; T.accs.push(a);
    $("#t-acc").textContent = `± ${num(a)} م`;
    $("#t-acc-label").textContent = a <= 5 ? "ممتازة: الكارت هيفتح أوتوماتيك" : a <= 10 ? "مقبولة: هيظهر أقرب ٣ نباتات" : "ضعيفة: الزائر هيختار من القايمة";
    $("#t-best").textContent = `${num(Math.min(...T.accs))} م`;
    $("#t-avg").textContent = `${num(T.accs.reduce((s, v) => s + v, 0) / T.accs.length)} م`;
    $("#t-n").textContent = num(T.accs.length);
  }, err => { stopTest(); if (err.code === 1) geoBlocked(); }, { enableHighAccuracy: true, maximumAge: 0 });
});
function renderRecorded() {
  $("#r-plant").innerHTML = PLANTS.map(p => `<option value="${esc(p.id)}">${esc(p.name)}${recorded[p.id] ? " ✓" : ""}</option>`).join("");
  const rows = PLANTS.filter(p => recorded[p.id]);
  $("#r-rows").innerHTML = rows.length ? rows.map(p => { const g = recorded[p.id];
    return `<tr><td>${esc(p.name.split(" (")[0])}</td><td class="num">${g.lat.toFixed(6)}</td><td class="num">${g.lng.toFixed(6)}</td><td class="num">±${g.acc.toFixed(1)}</td></tr>`; }).join("")
    : `<tr><td colspan="4">لسه مفيش نباتات متسجلة.</td></tr>`;
  $("#r-json").value = JSON.stringify(recorded, null, 1);
}
$("#r-go").addEventListener("click", () => {
  if (!navigator.geolocation) { geoBlocked(); return; }
  const id = $("#r-plant").value, fixes = [], st = $("#r-status"), btn = $("#r-go");
  btn.disabled = true; let left = 10; st.textContent = `اقف مكانك… ${num(left)} ثواني`;
  const w = navigator.geolocation.watchPosition(pos => fixes.push(pos.coords), err => { if (err.code === 1) geoBlocked(); }, { enableHighAccuracy: true, maximumAge: 0 });
  const tick = setInterval(() => {
    left--; if (left > 0) { st.textContent = `اقف مكانك… ${num(left)} ثواني`; return; }
    clearInterval(tick); navigator.geolocation.clearWatch(w); btn.disabled = false;
    if (!fixes.length) { st.textContent = "مقدرناش ناخد أي قراية. جرّب تاني في مكان مفتوح."; return; }
    let sw = 0, la = 0, ln = 0; fixes.forEach(c => { const k = 1 / Math.max(1, c.accuracy) ** 2; sw += k; la += c.latitude * k; ln += c.longitude * k; });
    const acc = Math.min(...fixes.map(c => c.accuracy));
    recorded[id] = { lat: la / sw, lng: ln / sw, acc }; store.set("geo", recorded); renderRecorded();
    st.textContent = `اتسجّل مكان ${byId[id].name} بدقة ± ${num(acc)} م (من ${num(fixes.length)} قراية).`;
  }, 1000);
});
$("#r-copy").addEventListener("click", () => {
  const t = $("#r-json");
  const done = () => { $("#r-copy").textContent = "اتنسخ"; setTimeout(() => { $("#r-copy").textContent = "انسخ الأماكن (JSON)"; }, 1800); };
  try { navigator.clipboard.writeText(t.value).then(done, () => { t.select(); }); } catch (e) { t.select(); }
});

/* ============ التنقل ============ */
const VIEWS = ["welcome", "tour", "plants", "team"];
function route() {
  const h = location.hash.slice(1);
  if (h.startsWith("plant-") && byId[h.slice(6)]) { if (S.openId !== h.slice(6)) openPlant(h.slice(6), false); return; }
  if (S.openId) closePlant(true);
  let v = VIEWS.includes(h) ? h : (store.get("seen", false) ? "tour" : "welcome");
  if (v === "tour" || v === "plants") S.base = v;
  VIEWS.forEach(n => { $("#v-" + n).hidden = n !== v; });
  $("#tabs").hidden = !(v === "tour" || v === "plants");
  document.querySelectorAll("#tabs a").forEach(a => { if (a.dataset.tab === v) a.setAttribute("aria-current", "page"); else a.removeAttribute("aria-current"); });
  if (v === "tour" && !S.mode) startGPS();
  if (v === "tour") { S.sheetKey = ""; evaluate(); }
  if (v === "plants") renderList();
  if (v === "team") { renderRecorded(); if (!navigator.geolocation) geoBlocked(); }
  if (v !== "team") stopTest();
}
window.addEventListener("hashchange", route);
window.addEventListener("popstate", route);

document.addEventListener("click", e => {
  const o = e.target.closest("[data-open]"); if (o) { openPlant(o.dataset.open, false); return; }
  const a = e.target.closest("[data-act=demo]"); if (a) { startDemo(); location.hash = "#tour"; }
});
$("#btn-start").addEventListener("click", () => { store.set("seen", true); S.mode = null; location.hash = "#tour"; route(); });
$("#btn-demo").addEventListener("click", () => { store.set("seen", true); startDemo(); location.hash = "#tour"; });
$("#map").addEventListener("click", e => {
  const pin = e.target.closest(".pin"); if (pin) { openPlant(pin.dataset.id, false); return; }
  if (S.mode !== "demo") return;
  const svg = $("#map"), pt = svg.createSVGPoint(); pt.x = e.clientX; pt.y = e.clientY;
  const v = pt.matrixTransform(svg.getScreenCTM().inverse());
  S.target = { x: Math.max(0, Math.min(S.world.w, v.x)), y: Math.max(0, Math.min(S.world.h, v.y)) }; updateMap([]);
});
document.querySelectorAll("[data-noise]").forEach(b => b.addEventListener("click", () => {
  S.noise = +b.dataset.noise; S.fixes = [];
  document.querySelectorAll("[data-noise]").forEach(x => x.setAttribute("aria-checked", x === b));
}));

/* ============ رسمة الترحيب ============ */
const scene = ["chamomile", "fennel", "hibiscus", "geranium", "aloe"].map((id, i) => art(byId[id], `x="${18 + i * 78}" y="${120 + (i % 2) * 6}" width="96" height="96"`)).join("");
$("#welcome-art").innerHTML = `<svg viewBox="0 0 420 260" preserveAspectRatio="xMidYMax slice" width="100%" height="100%">
  <circle cx="338" cy="74" r="44" fill="#f2b705" opacity=".95"/>
  <path d="M0 170Q80 120 170 150T340 135T420 150V260H0Z" fill="#1a5230"/>
  <path d="M0 205Q120 188 240 200T420 196V260H0Z" fill="#0e3320"/>
  <path d="M10 250C80 246 150 240 214 232" stroke="#f2b705" stroke-width="2.4" stroke-dasharray="2 7" stroke-linecap="round" fill="none" opacity=".75"/>
  ${scene}
  <circle cx="216" cy="232" r="16" fill="none" stroke="#f2b705" stroke-width="1.5" opacity=".5"/>
  <circle cx="216" cy="232" r="9" fill="#f2b705" opacity=".25"/>
  <circle cx="216" cy="232" r="5.5" fill="#f2b705" stroke="#123d23" stroke-width="2"/>
</svg>`;

route();
}
