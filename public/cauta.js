// Pretino.ro – interfata din browser: tema, favorite, copiere cupon, cautare cu sugestii, filtre/sortare pe liste.
// Catalogul (/cauta-index.json; campuri: id,t,m,c,s,p,v,r,x,u,i) se incarca DOAR cand e nevoie: cautare, filtre/sortare, „Arata mai multe”, favorite.
// Paginile de lista au deja produsele in HTML (cu linkuri de paginare), deci pornirea nu mai randeaza din nou lista. Fara cookie-uri; favoritele si tema raman doar in acest browser; statistici anonime la sfarsitul fisierului.
(function () {
  "use strict";
  var esc = function (s) { return String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
  var norm = function (s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase(); };
  var lei = function (n) { return Number(n).toLocaleString("ro-RO", { minimumFractionDigits: 2, maximumFractionDigits: 2 }) + " lei"; };
  var leiSup = function (n) { var x = Number(n).toLocaleString("ro-RO", { minimumFractionDigits: 2, maximumFractionDigits: 2 }).split(","); return x[0] + "<sup>," + x[1] + "</sup> lei"; };
  var $ = function (id) { return document.getElementById(id); };
  // „Preț verificat azi, 22:29” / „ieri, 22:29” / „28 nov., 22:29” (ora Romaniei), din data ultimei verificari a magazinului
  var ziRo = function (t) { return new Date(t).toLocaleDateString("sv-SE", { timeZone: "Europe/Bucharest" }); };
  function verifText(iso) {
    var t = Date.parse(iso); if (isNaN(t)) return "";
    var ora = new Date(t).toLocaleTimeString("ro-RO", { timeZone: "Europe/Bucharest", hour: "2-digit", minute: "2-digit" }), z = ziRo(t);
    var cand = z === ziRo(Date.now()) ? "azi" : z === ziRo(Date.now() - 864e5) ? "ieri" : new Date(t).toLocaleDateString("ro-RO", { timeZone: "Europe/Bucharest", day: "numeric", month: "short" });
    return "Preț verificat " + cand + ", " + ora;
  }
  Array.prototype.forEach.call(document.querySelectorAll(".verif[data-t] > span"), function (x) { var v = verifText(x.parentNode.getAttribute("data-t")); if (v) x.textContent = v; });
  var store = {
    get: function (k) { try { return localStorage.getItem(k); } catch (e) { return null; } },
    set: function (k, v) { try { localStorage.setItem(k, v); } catch (e) { /* ignorat */ } }
  };

  /* ---------- tema ---------- */
  var tema = $("tema");
  if (tema) tema.addEventListener("click", function () {
    var root = document.documentElement, acum = root.getAttribute("data-theme") === "light" ? "dark" : "light";
    root.setAttribute("data-theme", acum); store.set("pretino-tema", acum);
    var mt = document.querySelector("meta[name=theme-color]"); if (mt) mt.setAttribute("content", acum === "light" ? "#ffffff" : "#0a1916");
  });

  /* ---------- favorite ---------- */
  var favorite = [];
  try { favorite = JSON.parse(store.get("pretino-fav") || "[]"); if (!Array.isArray(favorite)) favorite = []; } catch (e) { favorite = []; }
  var onFav = null;
  // pretul la salvare si pretul vazut ultima data (doar in acest browser): „alerta de pret” fara cont si fara server
  var jsonStore = function (k) { try { var v = JSON.parse(store.get(k) || "{}"); return v && typeof v === "object" && !Array.isArray(v) ? v : {}; } catch (e) { return {}; } };
  var pretSalvat = jsonStore("pretino-fav-pret"), pretVazut = jsonStore("pretino-fav-vazut");
  function marcheazaFav() {
    var nr = $("fav-nr"), sc = Number(store.get("pretino-fav-sc") || 0);
    if (!favorite.length) sc = 0;
    if (nr) { nr.textContent = favorite.length; nr.hidden = favorite.length === 0; nr.classList.toggle("scazut", sc > 0); }
    var fl = $("fav-link"); if (fl) fl.setAttribute("aria-label", sc > 0 ? "Favorite: " + sc + (sc === 1 ? " ofertă a scăzut" : " oferte au scăzut") + " în preț" : "Favorite"), fl.title = sc > 0 ? sc + (sc === 1 ? " ofertă salvată a scăzut" : " oferte salvate au scăzut") + " în preț de la ultima vizită" : "";
    var btns = document.querySelectorAll(".fav");
    for (var i = 0; i < btns.length; i++) {
      var on = favorite.indexOf(btns[i].getAttribute("data-id")) >= 0;
      btns[i].setAttribute("aria-pressed", on ? "true" : "false");
      btns[i].setAttribute("aria-label", on ? "Scoate de la favorite" : "Adaugă la favorite");
    }
  }
  document.addEventListener("click", function (e) {
    var f = e.target.closest && e.target.closest(".fav");
    if (f) {
      var id = f.getAttribute("data-id"), p = favorite.indexOf(id);
      if (p >= 0) { favorite.splice(p, 1); delete pretSalvat[id]; delete pretVazut[id]; }
      else { favorite.push(id); var pr = Number(f.getAttribute("data-p")); if (pr > 0) { pretSalvat[id] = pr; pretVazut[id] = pr; } }
      store.set("pretino-fav", JSON.stringify(favorite)); store.set("pretino-fav-pret", JSON.stringify(pretSalvat)); store.set("pretino-fav-vazut", JSON.stringify(pretVazut));
      marcheazaFav(); if (onFav) onFav();
      if (p < 0 && !matchMedia("(prefers-reduced-motion: reduce)").matches) {
        f.classList.remove("bate"); void f.offsetWidth; f.classList.add("bate");
        var sc = document.createElement("span"); sc.className = "scantei"; sc.setAttribute("aria-hidden", "true");
        for (var k = 0; k < 8; k++) { var pt = document.createElement("i"); pt.style.setProperty("--u", (k * 45) + "deg"); sc.appendChild(pt); }
        f.appendChild(sc); setTimeout(function () { sc.remove(); f.classList.remove("bate"); }, 700);
        var nrF = $("fav-nr"); if (nrF) { nrF.classList.remove("sare"); void nrF.offsetWidth; nrF.classList.add("sare"); }
      }
      return;
    }
    var b = e.target.closest && e.target.closest(".copiaza");
    if (b) {
      var cod = b.getAttribute("data-cod"), ok = function () { b.textContent = "Copiat!"; setTimeout(function () { b.textContent = "Copiază"; }, 2000); };
      if (navigator.clipboard) navigator.clipboard.writeText(cod).then(ok, function () {});
    }
  });
  marcheazaFav();

  /* ---------- tranzitie lina card -> pagina produsului: poza din card „zboara” in locul pozei mari (doar browserele care stiu View Transitions) ---------- */
  if (document.startViewTransition || "onpagereveal" in window) document.addEventListener("click", function (e) {
    var a = e.target.closest && e.target.closest('a[href^="/produs/"]'); if (!a || e.ctrlKey || e.metaKey || e.shiftKey || e.button) return;
    var c = a.closest(".card, .mini, .mo"), img = c && c.querySelector("img"); if (!img) return;
    Array.prototype.forEach.call(document.querySelectorAll("[style*=view-transition-name]"), function (x) { x.style.viewTransitionName = ""; });
    img.style.viewTransitionName = "poza-produs";
  }, true);
  addEventListener("pageshow", function () { Array.prototype.forEach.call(document.querySelectorAll("img[style*=view-transition-name]"), function (x) { x.style.viewTransitionName = ""; }); });

  /* ---------- cupon la click pe „Vezi oferta” (ex. PC Garage) ----------
     Codul se copiaza automat. Prima data in sesiune apare o fereastra cu codul si butonul „Continuă la <magazin>”;
     dupa aceea doar un mesaj scurt (linkul se deschide normal). Cupoanele vin din <meta name="pretino-cupoane"> (data/magazine.json). */
  var CUP = {};
  try { var mc = document.querySelector('meta[name="pretino-cupoane"]'); if (mc) CUP = JSON.parse(mc.getAttribute("content")) || {}; } catch (e) { CUP = {}; }
  var sesiune = {
    get: function (k) { try { return sessionStorage.getItem(k); } catch (e) { return null; } },
    set: function (k) { try { sessionStorage.setItem(k, "1"); } catch (e) { /* ignorat */ } }
  };
  var copiaza = function (cod) { try { if (navigator.clipboard) return navigator.clipboard.writeText(cod).then(function () { return true; }, function () { return false; }); } catch (e) { /* ignorat */ } return Promise.resolve(false); };
  var toastT = null;
  function toast(html) {
    var t = $("cup-toast");
    if (!t) { t = document.createElement("div"); t.id = "cup-toast"; t.className = "cup-toast"; t.setAttribute("role", "status"); document.body.appendChild(t); }
    t.innerHTML = html; t.classList.add("on"); clearTimeout(toastT); toastT = setTimeout(function () { t.classList.remove("on"); }, 4500);
  }
  function inchideCupon() { var m = $("cup-modal"); if (m) m.remove(); document.removeEventListener("keydown", escCupon); if (inchideCupon.focus) try { inchideCupon.focus.focus(); } catch (e) { /* ignorat */ } }
  function escCupon(e) { if (e.key === "Escape") inchideCupon(); }
  function fereastraCupon(k, a, copiat) {
    inchideCupon(); inchideCupon.focus = a;
    var m = document.createElement("div"); m.id = "cup-modal"; m.className = "cup-modal";
    m.innerHTML = '<div class="cup-box" role="dialog" aria-modal="true" aria-labelledby="cup-tit"><button type="button" class="cup-x" aria-label="Închide">×</button>' +
      '<b class="cup-tit" id="cup-tit">Cod de reducere la ' + esc(k.nume) + "</b>" +
      '<button type="button" class="cup-cod" data-cod="' + esc(k.cod) + '" title="Copiază codul">' + esc(k.cod) + "<small>" + (copiat ? "copiat ✓" : "apasă să copiezi") + "</small></button>" +
      "<p>Lipește codul în coș, la finalizarea comenzii (" + esc(k.text) + "). Prețul afișat pe Pretino nu îl include.</p>" +
      '<a class="btn cup-merg" href="' + esc(a.href) + '" rel="sponsored nofollow noopener" target="_blank">Continuă la ' + esc(k.nume) + " " + ICON_EXTERN + "</a></div>";
    document.body.appendChild(m);
    m.addEventListener("click", function (e) {
      if (e.target === m || e.target.closest(".cup-x")) return inchideCupon();
      var c = e.target.closest(".cup-cod");
      if (c) copiaza(k.cod).then(function (ok) { c.querySelector("small").textContent = ok ? "copiat ✓" : "selectează și copiază"; });
      if (e.target.closest(".cup-merg")) setTimeout(inchideCupon, 50);
    });
    document.addEventListener("keydown", escCupon);
    m.querySelector(".cup-merg").focus();
  }
  document.addEventListener("click", function (e) {
    if (e.defaultPrevented || e.button) return;
    var a = e.target.closest && e.target.closest("a[rel~=sponsored]"); if (!a || a.closest(".cup-modal")) return;
    var box = a.closest("[data-m]"), m = box && box.getAttribute("data-m"), k = m && CUP[m]; if (!k) return;
    var p = copiaza(k.cod);
    if (e.ctrlKey || e.metaKey || e.shiftKey || e.altKey || sesiune.get("pretino-cup-" + m)) {
      p.then(function (ok) { toast(ok ? "Codul <b>" + esc(k.cod) + "</b> a fost copiat. Lipește-l în coș la " + esc(k.nume) + "." : "Cod de reducere " + esc(k.nume) + ": <b>" + esc(k.cod) + "</b> (în coș)."); });
      return;
    }
    e.preventDefault(); sesiune.set("pretino-cup-" + m);
    p.then(function (ok) { fereastraCupon(k, a, ok); });
  });

  /* ---------- catalog ---------- */
  var data = null, loading = null, loadingA = null;
  // in doua bucati: indexul mic (titluri, preturi – destul pentru cautare si sugestii) vine primul; detaliile (linkuri, poze, istoric) se adauga dupa
  function loadA() {
    if (!loadingA) loadingA = fetch("/cauta-index.json").then(function (r) { if (!r.ok) throw new Error("HTTP " + r.status); return r.json(); }).then(function (j) {
      j.o.forEach(function (o) { o.k = norm(o.t + " " + (j.m[o.m] || "") + " " + (j.c[o.c] || "")); o.r2 = o.v > o.p ? Math.round((1 - o.p / o.v) * 100) : 0; });
      data = j; return j;
    });
    return loadingA;
  }
  function load() {
    if (!loading) loading = Promise.all([loadA(), fetch("/cauta-detalii.json").then(function (r) { if (!r.ok) throw new Error("HTTP " + r.status); return r.json(); })]).then(function (x) {
      var j = x[0], d = x[1].d || {};
      j.o = j.o.filter(function (o) { var v = d[o.id]; if (!v) return false; o.u = v[0]; o.i = v[1]; o.l = v[2] ? "/produs/" + v[2] + "/" : ""; if (v[3]) o.h = v[3]; return true; });
      j.complet = true; return j;
    });
    return loading;
  }
  // potrivire pe toti termenii; scor: inceput de cuvant (ex. „lap” in „laptop”) conteaza mai mult decat o bucata din mijlocul unui cuvant (ex. „claps”)
  function cautaExact(t) {
    var rx = t.map(function (x) { return new RegExp("(^|[^a-z0-9])" + x.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")); });
    var r = [];
    data.o.forEach(function (o) {
      var sc = 0;
      for (var i = 0; i < t.length; i++) {
        if (o.k.indexOf(t[i]) < 0) return;
        sc += rx[i].test(o.k) ? 2 : 1;
        if (i === 0 && o.k.indexOf(t[0]) === 0) sc += 2;
      }
      o.sc = sc; r.push(o);
    });
    return r;
  }
  // toleranta la greseli de scriere: cuvintele care nu exista in catalog se inlocuiesc cu cel mai apropiat cuvant real (ex. „lapotp” -> „laptop”, „frigidr” -> „frigider”)
  var vocab = null, ultimaCorectie = "";
  function dist(a, b, max) {
    if (Math.abs(a.length - b.length) > max) return max + 1;
    var d = [], i, j;
    for (i = 0; i <= a.length; i++) { d[i] = [i]; }
    for (j = 0; j <= b.length; j++) d[0][j] = j;
    for (i = 1; i <= a.length; i++) {
      var mn = 99;
      for (j = 1; j <= b.length; j++) {
        var c = a[i - 1] === b[j - 1] ? 0 : 1;
        d[i][j] = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + c);
        if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) d[i][j] = Math.min(d[i][j], d[i - 2][j - 2] + 1);
        if (d[i][j] < mn) mn = d[i][j];
      }
      if (mn > max) return max + 1;
    }
    return d[a.length][b.length];
  }
  function corecteaza(w) {
    if (w.length < 4 || /\d/.test(w)) return null;
    if (!vocab) { vocab = {}; data.o.forEach(function (o) { o.k.split(/[^a-z0-9]+/).forEach(function (x) { if (x.length >= 3 && !/^\d+$/.test(x)) vocab[x] = (vocab[x] || 0) + 1; }); }); }
    var max = w.length >= 7 ? 2 : 1, best = null, bd = max + 1, bn = 0;
    for (var x in vocab) {
      var dd = dist(w, x, max);
      if (dd < bd || (dd === bd && vocab[x] > bn)) { bd = dd; best = x; bn = vocab[x]; }
    }
    return bd <= max ? best : null;
  }
  function cauta(q) {
    var t = norm(q).split(/\s+/).filter(Boolean);
    ultimaCorectie = "";
    if (!t.length) return [];
    var r = cautaExact(t);
    if (r.length) return r;
    // niciun rezultat: corectam doar cuvintele care nu apar nicaieri in catalog
    var schimbat = false, t2 = t.map(function (w) {
      var exista = data.o.some(function (o) { return o.k.indexOf(w) >= 0; });
      if (exista) return w;
      var c = corecteaza(w); if (c && c !== w) { schimbat = true; return c; } return w;
    });
    if (!schimbat) return r;
    r = cautaExact(t2);
    if (r.length) ultimaCorectie = t2.join(" ");
    return r;
  }
  function dupaRelevanta(l) { return l.slice().sort(function (a, b) { return b.sc - a.sc || b.r2 - a.r2 || a.p - b.p; }); }
  // specificatii citite literal din titlu (diagonala, memorie / stocare), doar la electronice
  function specuri(t, c) {
    if (c !== "electronice") return [];
    var r = [], d = t.match(/(?<![\d.,])(\d{2}(?:[.,]\d)?)\s?(?:"|”|″|''|inch|inci)/i), m, re = /(?<![\d.,])(\d{1,4})\s?(GB|TB)\b/gi;
    if (d) r.push(d[1].replace(",", ".") + '"');
    while ((m = re.exec(t))) { var x = m[1] + " " + m[2].toUpperCase(); if (r.indexOf(x) < 0) r.push(x); }
    return r.slice(0, 3);
  }
  var COND = { 1: "Resigilat", 2: "Refurbished" };
  // PC Garage: miniatura -> varianta mare (cu revenire la miniatura daca nu exista)
  // poze mai usoare (aceleasi reguli ca la build): PC Garage /normal/, Otter redimensionat de CDN-ul lor, GSMnet 400x400, Techstar /m/; la eroare revine la original (data-t)
  function imgMare(u) {
    return String(u || "")
      .replace(/^(https:\/\/\d\.grgs\.ro\/images\/products\/.+)\/thumbnails\//, "$1/normal/")
      .replace(/^https:\/\/cdn\.otter\.ro\/media\//, "https://cdn.otter.ro/cdn-cgi/image/width=400,format=auto,quality=80/media/")
      .replace(/^(https:\/\/img\.gsmnet\.ro)\/600x600\//, "$1/400x400/")
      .replace(/^(https:\/\/cdnmpro\.com\/\d+\/p)\/raw\//, "$1/m/");
  }
  // istoricul pretului pe 30 de zile (aceeasi forma ca pe server)
  function spark(v) {
    var mn = Math.min.apply(null, v), mx = Math.max.apply(null, v), w = 84, h = 22, dx = w / (v.length - 1);
    var y = function (x) { return mx === mn ? h / 2 : 3 + (1 - (x - mn) / (mx - mn)) * (h - 6); };
    var pts = v.map(function (x, i) { return (i * dx).toFixed(1) + "," + y(x).toFixed(1); }).join(" ");
    return '<svg class="spark' + (v[v.length - 1] < v[0] ? " jos" : "") + '" viewBox="-2 0 ' + (w + 4) + " " + h + '" width="' + (w + 4) + '" height="' + h + '" aria-hidden="true"><polyline points="' + pts + '" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/><circle cx="' + ((v.length - 1) * dx).toFixed(1) + '" cy="' + y(v[v.length - 1]).toFixed(1) + '" r="2.6" fill="currentColor"/></svg>';
  }
  function istMini(o) {
    var v = o.h; if (!v || v.length < 2) return "";
    var mn = Math.min.apply(null, v), mx = Math.max.apply(null, v), la = o.p <= mn + 0.01;
    return '<span class="ist-mini' + (la ? " la-minim" : "") + '" title="Prețul la Pretino în ultimele 30 de zile: între ' + lei(mn) + " și " + lei(mx) + '">' + spark(v) + "<span>" + (la ? "Cel mai mic preț din 30 de zile" : "Minim 30 zile: " + lei(mn)) + "</span></span>";
  }
  function card(o, i, D) {
    D = D || data;
    var pp = o.l || o.u, mare = o.i ? imgMare(o.i) : "";
    var poza = '<a class="poza' + (o.i ? "" : " fara") + '" href="' + esc(pp) + '" tabindex="-1" aria-hidden="true">' +
      (o.i ? '<img src="' + esc(mare) + '" alt="' + esc(o.t) + '" ' + (i < 4 ? "" : 'loading="lazy" ') + 'decoding="async" referrerpolicy="no-referrer" width="275" height="206"' + (mare !== o.i ? ' data-t="' + esc(o.i) + '"' : "") + ' onload="this.parentNode.classList.add(\'ok\')" onerror="' + (mare !== o.i ? "if(this.dataset.t){this.src=this.dataset.t;delete this.dataset.t;return}" : "") + 'this.parentNode.classList.add(\'fara\')">' : "") + (o.n ? '<span class="minim-poza" title="' + esc(D.en || "") + '">' + ICON_JOS + esc(D.es || "Preț minim urmărit") + "</span>" : "") + "</a>";
    var k = D.k && D.k[o.m], mn = D.m[o.m] || o.m;
    var cupon = k ? '<div class="cupon" title="Introdu codul în coș. Prețul afișat nu îl include."><span class="cupon-et">Cupon <b>' + esc(k.cod) + "</b><small>" + esc(k.text) + ' în coș</small></span><button type="button" class="copiaza" data-cod="' + esc(k.cod) + '">Copiază</button></div>' : "";
    return '<article class="card" data-c="' + esc(o.c || "") + '" data-s="' + esc(o.s || "") + '" data-id="' + esc(o.id) + '" data-m="' + esc(o.m) + '">' + poza + '<span class="badge">-' + o.r2 + '%</span>' + (o.w ? '<span class="nou-b" title="Ofertă apărută la ultima actualizare a prețurilor">NOU</span>' : "") +
      '<button class="fav" type="button" data-id="' + esc(o.id) + '" data-p="' + o.p + '" aria-pressed="false" aria-label="Adaugă la favorite">' + ICON_INIMA + "</button>" +
      '<a class="titlu" href="' + esc(pp) + '">' + esc(o.t) + "</a>" +
      '<span class="magazin"><a href="/magazin/' + esc(o.m) + '/">' + esc(mn) + "</a>" + (o.x ? '<span class="cond">' + COND[o.x] + "</span>" : "") + "</span>" +
      '<div class="pretrand"><span class="pret">' + leiSup(o.p) + '</span><span class="vechi"' + (o.r ? ' title="Preț de referință afișat de magazin"' : "") + ">" + lei(o.v) + '</span><a class="btn-sq" href="' + esc(o.u) + '" rel="sponsored nofollow noopener" target="_blank" aria-label="Vezi oferta la ' + esc(mn) + ' (se deschide în magazin, fereastră nouă)">' + ICON_EXTERN + "</a></div>" +
      '<span class="econ-txt">Economisești ' + lei(o.v - o.p) + "</span>" + istMini(o) +
      (D.T && D.T[o.m] ? '<span class="verif" data-t="' + esc(D.T[o.m]) + '" title="Ultima verificare a prețului făcută de Pretino. Prețul se poate schimba; verifică-l în magazin.">' + ICON_BIFA + "<span>" + esc(verifText(D.T[o.m])) + "</span></span>" : "") +
      cupon + '<a class="btn" href="' + esc(o.u) + '" rel="sponsored nofollow noopener" target="_blank" aria-label="Vezi oferta la ' + esc(mn) + ' (se deschide în magazin, fereastră nouă)" title="Se deschide în magazin">Vezi la ' + esc(mn) + " " + ICON_EXTERN + "</a></article>";
  }

  var svg = function (p) { return '<svg class="ic" viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false">' + p + "</svg>"; };
  // iconitele din sprite-ul /ic.svg (aceeasi versiune ca in pagina); daca pagina nu are sprite, desenul ramane in pagina
  var SPR = (function () { var u = document.querySelector("svg.ic use"); return u ? (u.getAttribute("href") || "").split("#")[0] : ""; })();
  var ic = function (id, p) { return SPR ? '<svg class="ic" viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false"><use href="' + SPR + "#" + id + '"/></svg>' : svg(p); };
  var ICON_INIMA = ic("inima", '<path d="M12 20.500s-7.500-4.600-7.500-10.200A4.300 4.300 0 0 1 12 7.500a4.300 4.300 0 0 1 7.500 2.800c0 5.600-7.500 10.200-7.500 10.200Z"/>');
  var ICON_EXTERN = ic("extern", '<path d="M7 17 17 7M9 7h8v8"/>');
  var ICON_JOS = ic("jos-pret", '<path d="M12 5v14M6 13l6 6 6-6"/>');
  var ICON_BIFA = ic("bifa", '<path d="M12 3 4.500 6v5.500c0 4.400 3.200 8.200 7.500 9.500 4.300-1.300 7.500-5.100 7.500-9.500V6L12 3Z"/><path d="m8.700 12.200 2.300 2.300 4.400-4.600"/>');

  /* ---------- cautare cu sugestii (antet) ---------- */
  var form = $("cautare");
  if (form) {
    var inp = form.querySelector("input"), box = $("sugestii"), timer = null;
    var qUrl = new URLSearchParams(location.search).get("q");
    if (qUrl && location.pathname.indexOf("/cauta/") === 0) inp.value = qUrl;
    var inchide = function () { box.hidden = true; box.innerHTML = ""; };
    var sugestii = function () {
      var q = inp.value.trim();
      if (q.length < 2) return inchide();
      var randeaza = function () {
        if (inp.value.trim() !== q) return;
        var l = dupaRelevanta(cauta(q)).slice(0, 6), plin = !!data.complet, cor = ultimaCorectie;
        box.innerHTML = l.length
          ? (cor ? '<div class="sug-cor">Rezultate pentru „<b>' + esc(cor) + '</b>”</div>' : "") + l.map(function (o) {
              var r = o.v > o.p ? Math.round((1 - o.p / o.v) * 100) : 0, mic = plin && o.i ? imgMare(o.i) : "";
              var h = plin ? ' href="' + esc(o.u) + '" rel="sponsored nofollow noopener" target="_blank"' : ' href="/cauta/?q=' + encodeURIComponent(o.t) + '"';
              return '<a class="sug-o' + (plin ? "" : " sug-asteapta") + '"' + h + '><span class="sug-img" aria-hidden="true">' +
                (mic ? '<img src="' + esc(mic) + '" alt="" decoding="async" referrerpolicy="no-referrer" width="52" height="52"' + (mic !== o.i ? ' data-t="' + esc(o.i) + '"' : "") + ' onerror="if(this.dataset.t){this.src=this.dataset.t;delete this.dataset.t;return}this.remove()">' : "") +
                '</span><span class="sug-t"><span class="sug-n">' + esc(o.t) + '</span><small>' + esc((data.m && data.m[o.m]) || o.m) + (r ? ' · <em>-' + r + "%</em>" : "") + '</small></span><span class="sug-p"><b>' + leiSup(o.p) + "</b>" + (o.v > o.p ? "<s>" + lei(o.v) + "</s>" : "") + "</span></a>";
            }).join("") + '<a class="sug-toate" href="/cauta/?q=' + encodeURIComponent(cor || q) + '">Vezi toate rezultatele</a>'
          : '<div class="sug-gol">Nicio ofertă pentru „' + esc(q) + "”" + (data.pop && data.pop.length ? '<span>Încearcă: ' + data.pop.slice(0, 4).map(function (x) { return '<a href="' + esc(x.u) + '">' + esc(x.n) + "</a>"; }).join(" · ") + "</span>" : "") + "</div>";
        box.hidden = false;
      };
      // textul apare imediat ce vine indexul mic; pozele si linkurile spre magazin se completeaza cand vin detaliile
      loadA().then(function () { if (!data.complet) randeaza(); }).catch(inchide);
      load().then(randeaza).catch(function () {});
    };
    inp.addEventListener("input", function () { clearTimeout(timer); timer = setTimeout(sugestii, 120); });
    var populare = function () {
      if (inp.value.trim()) return;
      loadA().then(function () {
        if (inp.value.trim() || !data.pop || !data.pop.length) return;
        box.innerHTML = '<div class="sug-cap">Căutări populare</div>' + data.pop.map(function (x) { return '<a class="sug-pop" href="' + esc(x.u) + '"><span>' + esc(x.n) + "</span></a>"; }).join("");
        box.hidden = false;
      }).catch(function () {});
    };
    inp.addEventListener("focus", populare);
    inp.addEventListener("input", function () { if (!inp.value.trim()) populare(); });
    inp.addEventListener("keydown", function (e) { if (e.key === "Escape") inchide(); });
    document.addEventListener("click", function (e) { if (!form.contains(e.target)) inchide(); });
  }

  /* ---------- semnalare scaderi de pret la favorite (cel mult o data la 6 ore, doar daca ai favorite; nimic nu pleaca din browser) ---------- */
  function verificaScaderi() {
    if (!favorite.length || /^\/favorite\//.test(location.pathname)) return;
    if (Date.now() - Number(store.get("pretino-fav-t") || 0) < 6 * 3600 * 1000) return;
    (window.requestIdleCallback || function (f) { setTimeout(f, 2500); })(function () {
      loadA().then(function () {
        var n = 0, vaz = jsonStore("pretino-fav-vazut");
        favorite.forEach(function (id) { var o = data.o.filter(function (x) { return x.id === id; })[0]; if (!o) return; if (vaz[id] === undefined) vaz[id] = o.p; else if (o.p < vaz[id] - 0.009) n++; });
        store.set("pretino-fav-vazut", JSON.stringify(vaz)); store.set("pretino-fav-sc", String(n)); store.set("pretino-fav-t", String(Date.now())); marcheazaFav();
        if (n > 0) anuntaScaderi(n);
      }).catch(function () {});
    });
  }
  // mesaj discret (o singura data pe vizita): oferte salvate care s-au ieftinit
  function anuntaScaderi(n) {
    try { if (sessionStorage.getItem("pretino-fav-anunt")) return; sessionStorage.setItem("pretino-fav-anunt", "1"); } catch (e) { /* ignorat */ }
    var t = document.createElement("div"); t.className = "toast-fav"; t.setAttribute("role", "status");
    t.innerHTML = '<span class="tf-ic" aria-hidden="true">' + ICON_JOS + '</span><span><b>' + (n === 1 ? "O ofertă salvată s-a ieftinit" : n + " oferte salvate s-au ieftinit") + '</b><small>de la ultima ta vizită</small></span><a href="/favorite/">Vezi</a><button type="button" aria-label="Închide">' + "×" + "</button>";
    document.body.appendChild(t);
    var x = function () { t.classList.add("iese"); setTimeout(function () { t.remove(); }, 300); };
    t.querySelector("button").addEventListener("click", x); setTimeout(x, 9000);
  }
  verificaScaderi();

  /* ---------- confort pe mobil: indicii de derulare, categoria activa vizibila, blocul „Descopera” strans, „Inapoi sus” ---------- */
  Array.prototype.forEach.call(document.querySelectorAll(".cats, .subcats"), function (el) {
    var act = el.querySelector("[aria-current]");
    if (act && el.scrollWidth > el.clientWidth) el.scrollLeft += act.getBoundingClientRect().left - el.getBoundingClientRect().left - (el.clientWidth - act.offsetWidth) / 2;
    var u = function () { el.classList.toggle("poate-st", el.scrollLeft > 4); el.classList.toggle("poate-dr", el.scrollLeft + el.clientWidth < el.scrollWidth - 4); };
    el.addEventListener("scroll", u, { passive: true }); addEventListener("resize", u); u();
  });
  if (window.matchMedia && matchMedia("(max-width: 760px)").matches) { var dd = document.querySelector(".descopera details"); if (dd) dd.removeAttribute("open"); }
  var sus = document.createElement("button");
  sus.type = "button"; sus.className = "sus"; sus.hidden = true; sus.setAttribute("aria-label", "Înapoi sus"); sus.innerHTML = svg('<path d="M6 14.500 12 8.500l6 6"/>');
  sus.addEventListener("click", function () { var redus = window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches; window.scrollTo({ top: 0, behavior: redus ? "auto" : "smooth" }); });
  document.body.appendChild(sus);
  var susT = null;
  addEventListener("scroll", function () { if (susT) return; susT = setTimeout(function () { susT = null; sus.hidden = window.scrollY < 700; }, 120); }, { passive: true });

  /* ---------- liste: filtre, sortare, „Arata mai multe” ---------- */
  /* ---------- bara de cumparare de jos (pagina produsului, telefon/tableta): apare cand butonul principal iese din ecran ---------- */
  (function () {
    var bara = document.querySelector(".bara-cumpara"), b = document.querySelector(".prod-btn");
    if (!bara || !b || !("IntersectionObserver" in window)) return;
    document.body.classList.add("bara-js");
    new IntersectionObserver(function (e) { var x = e[e.length - 1]; document.body.classList.toggle("bara-on", !x.isIntersecting && x.boundingClientRect.top < 0); }).observe(b);
  })();
  var main = document.querySelector("main[data-lista]");
  // mega-meniu la categorii (doar pe ecrane cu mouse): fragmentul /mega.html se incarca la prima trecere peste categorii
  (function () {
    var cats = document.querySelector(".antet .cats"); if (!cats || !matchMedia("(hover:hover) and (pointer:fine)").matches) return;
    var w = null, cerut = false, tDesch = null, tInch = null, tAscunde = null, activ = "";
    var ascunde = function () { if (!w || w.hidden) return; w.classList.add("iese"); clearTimeout(tAscunde); tAscunde = setTimeout(function () { if (w.classList.contains("iese")) { w.hidden = true; w.classList.remove("iese"); } }, 170); document.documentElement.classList.remove("mega-deschis"); };
    var pregateste = function () {
      if (cerut) return; cerut = true;
      fetch("/mega-meniu.txt?v=" + (document.querySelector('link[href^="/stil.css"]') || {}).href.split("v=")[1]).then(function (r) { return r.ok ? r.text() : ""; }).then(function (h) {
        if (!h) return;
        w = document.createElement("div"); w.className = "mega-w"; w.innerHTML = h; w.hidden = true;
        document.querySelector(".antet").appendChild(w);
        w.addEventListener("mouseenter", function () { clearTimeout(tInch); });
        w.addEventListener("mouseleave", inchide);
        if (activ) arata(activ);
      }).catch(function () {});
    };
    var arata = function (slug) {
      activ = slug; if (!w) return;
      var gasit = false;
      Array.prototype.forEach.call(w.children, function (m) { var ok = m.getAttribute("data-cat") === slug; m.hidden = !ok; if (ok) gasit = true; });
      var eraDeschis = !w.hidden && !w.classList.contains("iese");
      clearTimeout(tAscunde); w.classList.remove("iese"); w.classList.toggle("comuta", eraDeschis);
      var link = cats.querySelector('a[data-cat="' + slug + '"]');
      if (link) w.style.setProperty("--c", getComputedStyle(link).getPropertyValue("--c"));
      w.hidden = !gasit; document.documentElement.classList.toggle("mega-deschis", gasit);
      // meniul se așază sub categoria aleasă (în limitele antetului), iar săgeata cade exact pe mijlocul ei
      if (gasit && link) {
        var ant = w.parentNode.getBoundingClientRect(), rl = link.getBoundingClientRect(), W = w.offsetWidth;
        var centru = rl.left + rl.width / 2 - ant.left, st = Math.max(16, Math.min(ant.width - W - 16, centru - W / 2));
        if (!eraDeschis) w.style.transition = "none";
        w.style.left = st + "px"; w.style.transform = "none"; w.style.setProperty("--ax", Math.round(centru - st) + "px");
        if (!eraDeschis) { void w.offsetWidth; w.style.transition = ""; }
      }
      Array.prototype.forEach.call(cats.querySelectorAll("a[data-cat]"), function (a) { a.classList.toggle("mega-on", gasit && a.getAttribute("data-cat") === slug); });
    };
    var inchide = function () { clearTimeout(tDesch); tInch = setTimeout(function () { activ = ""; ascunde(); Array.prototype.forEach.call(cats.querySelectorAll(".mega-on"), function (a) { a.classList.remove("mega-on"); }); }, 180); };
    Array.prototype.forEach.call(cats.querySelectorAll("a[data-cat]"), function (a) {
      a.addEventListener("mouseenter", function () { pregateste(); clearTimeout(tInch); clearTimeout(tDesch); var sl = a.getAttribute("data-cat"); tDesch = setTimeout(function () { arata(sl); }, w && !w.hidden ? 0 : 140); });
      a.addEventListener("mouseleave", inchide);
    });
    // indicator care alunecă sub categoria peste care e mouse-ul
    var gl = document.createElement("span"); gl.className = "cats-glider"; gl.setAttribute("aria-hidden", "true"); cats.appendChild(gl);
    var muta = function (a) { if (!a) { gl.classList.remove("on"); return; } gl.style.setProperty("--c", getComputedStyle(a).getPropertyValue("--c")); gl.style.width = a.offsetWidth - 24 + "px"; gl.style.transform = "translateX(" + (a.offsetLeft + 12) + "px)"; gl.classList.add("on"); };
    cats.addEventListener("mouseover", function (e) { var a = e.target.closest && e.target.closest("a[data-cat]"); if (a) muta(a); });
    cats.addEventListener("mouseleave", function () { var cur = cats.querySelector("a[aria-current=page]"); if (cur) muta(cur); else gl.classList.remove("on"); });
    var cur0 = cats.querySelector("a[aria-current=page]"); if (cur0) requestAnimationFrame(function () { gl.style.transition = "none"; muta(cur0); requestAnimationFrame(function () { gl.style.transition = ""; }); });
    document.addEventListener("keydown", function (e) { if (e.key === "Escape" && w) ascunde(); });
    addEventListener("scroll", function () { if (w && !w.hidden && window.scrollY > 120) ascunde(); }, { passive: true });
  })();
  // efect premium la click pe categorii și pe bara de navigare: undă din punctul apăsat + iconiță care sare
  document.addEventListener("pointerdown", function (e) {
    var a = e.target.closest && e.target.closest(".antet .cats a, .bara-in a"); if (!a || e.button > 0) return;
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    var r = a.getBoundingClientRect(), d = Math.max(r.width, r.height) * 2.2, u = document.createElement("span");
    u.className = "unda"; u.style.width = u.style.height = d + "px"; u.style.left = e.clientX - r.left - d / 2 + "px"; u.style.top = e.clientY - r.top - d / 2 + "px";
    var cl = document.createElement("span"); cl.className = "unda-w"; cl.appendChild(u); a.appendChild(cl); a.classList.remove("apasat"); void a.offsetWidth; a.classList.add("apasat");
    setTimeout(function () { cl.remove(); a.classList.remove("apasat"); }, 650);
  });
  // insigna „X zile” până la Crăciun, recalculată în browser (ora României)
  (function () {
    var b = document.querySelector("[data-craciun]"); if (!b) return;
    try { var p = new Intl.DateTimeFormat("en-CA", { timeZone: "Europe/Bucharest", year: "numeric", month: "2-digit", day: "2-digit" }).format(new Date()).split("-").map(Number);
      var z = Math.round((Date.UTC(p[0], 11, 25) - Date.UTC(p[0], p[1] - 1, p[2])) / 864e5);
      if (z < 0) b.hidden = true; else { b.textContent = z > 1 ? z + " zile" : z === 1 ? "mâine" : "azi"; b.hidden = false; } } catch (er) {}
  })();
  var miscare = !matchMedia("(prefers-reduced-motion: reduce)").matches;
  // 5. cifrele din bara verde „numără” la prima vizită din sesiune; insigna de Crăciun pulsează discret
  (function () {
    if (!miscare) return;
    var prima = false; try { prima = !sessionStorage.getItem("pretino-nr"); sessionStorage.setItem("pretino-nr", "1"); } catch (e) {}
    if (!prima) return;
    Array.prototype.forEach.call(document.querySelectorAll(".bara-in .bd:not([data-craciun])"), function (b) {
      var t = b.textContent, m = t.match(/^(-?)([\d.]+)(%?)$/); if (!m) return;
      var tinta = Number(m[2].replace(/\./g, "")), t0 = performance.now(), dur = 900;
      var pas = function (now) { var x = Math.min(1, (now - t0) / dur), e = 1 - Math.pow(1 - x, 3), v = Math.round(tinta * e);
        b.textContent = m[1] + v.toLocaleString("ro-RO") + m[3]; if (x < 1) requestAnimationFrame(pas); else b.textContent = t; };
      b.textContent = m[1] + "0" + m[3]; requestAnimationFrame(pas);
    });
  })();
  // 6 + 7. carduri: apar pe rând când intră în ecran; până vine poza se vede o strălucire (schelet)
  (function () {
    var io = miscare && "IntersectionObserver" in window ? new IntersectionObserver(function (ints) {
      var n = 0;
      ints.forEach(function (it) { if (!it.isIntersecting) return; var c = it.target; io.unobserve(c); c.style.setProperty("--d", Math.min(n++, 8) * 55 + "ms"); c.classList.add("vazut"); });
    }, { rootMargin: "0px 0px -6% 0px" }) : null;
    var schelet = function (img) {
      var box = img.parentNode; if (!box || img.complete && img.naturalWidth) return;
      box.classList.add("incarca");
      var gata = function () { box.classList.remove("incarca"); };
      img.addEventListener("load", gata, { once: true }); img.addEventListener("error", gata, { once: true });
      if (img.complete) gata();
    };
    var pregateste = function (rad) {
      if (!rad.querySelectorAll) return;
      var carduri = rad.matches && rad.matches(".card") ? [rad] : rad.querySelectorAll(".card");
      Array.prototype.forEach.call(carduri, function (c) { if (c.classList.contains("ap") || !io) return; c.classList.add("ap"); io.observe(c); });
      Array.prototype.forEach.call(rad.querySelectorAll(".poza img, .zi-poza img, .mo-img img, .prod-poza img"), schelet);
    };
    pregateste(document);
    if ("MutationObserver" in window) new MutationObserver(function (ms) { ms.forEach(function (m) { Array.prototype.forEach.call(m.addedNodes, function (n) { if (n.nodeType === 1) pregateste(n); }); }); }).observe(document.body, { childList: true, subtree: true });
  })();
  // 9. telefon/tabletă: la atingerea unei categorii urcă de jos un panou cu subcategoriile
  (function () {
    var cats = document.querySelector(".antet .cats"); if (!cats || matchMedia("(hover:hover) and (pointer:fine)").matches) return;
    var frag = null, cerut = null, panou = null, fundal = null;
    var incarca = function () {
      if (!cerut) cerut = fetch("/mega-meniu.txt?v=" + ((document.querySelector('link[href^="/stil.css"]') || {}).href || "").split("v=")[1]).then(function (r) { return r.ok ? r.text() : ""; }).then(function (h) { var d = document.createElement("div"); d.innerHTML = h; frag = d; return d; }).catch(function () { return null; });
      return cerut;
    };
    var inchide = function () {
      if (!panou) return; panou.classList.remove("on"); fundal.classList.remove("on"); document.documentElement.classList.remove("panou-deschis");
      var p = panou, f = fundal; panou = fundal = null; setTimeout(function () { p.remove(); f.remove(); }, 320);
    };
    var deschide = function (a, m) {
      var slug = a.getAttribute("data-cat"), nume = a.textContent.trim(), c = getComputedStyle(a).getPropertyValue("--c");
      var subs = m.querySelector(".mega-subs"), jos = m.querySelector(".mega-jos");
      fundal = document.createElement("div"); fundal.className = "panou-fundal";
      panou = document.createElement("div"); panou.className = "panou-cat"; panou.setAttribute("role", "dialog"); panou.setAttribute("aria-modal", "true"); panou.setAttribute("aria-label", nume);
      panou.style.setProperty("--c", c);
      panou.innerHTML = '<span class="pc-maner" aria-hidden="true"></span><div class="pc-cap"><span class="cat-ic">' + (a.querySelector(".cat-ic") || { innerHTML: "" }).innerHTML + '</span><b></b><button type="button" class="pc-x" aria-label="Închide">×</button></div>';
      panou.querySelector("b").textContent = nume;
      if (subs) panou.appendChild(subs.cloneNode(true));
      var tot = document.createElement("a"); tot.className = "pc-tot"; tot.href = a.getAttribute("href");
      var jt = jos && jos.querySelector("a.mare"); tot.textContent = jt ? jt.textContent.replace("Toate ofertele", "Vezi toate ofertele") : "Vezi toate ofertele"; panou.appendChild(tot);
      document.body.appendChild(fundal); document.body.appendChild(panou); document.documentElement.classList.add("panou-deschis");
      requestAnimationFrame(function () { requestAnimationFrame(function () { fundal.classList.add("on"); panou.classList.add("on"); }); });
      fundal.addEventListener("click", inchide); panou.querySelector(".pc-x").addEventListener("click", inchide);
      // tragere în jos pentru închidere
      var y0 = null, dy = 0;
      panou.addEventListener("touchstart", function (e) { if (panou.scrollTop > 0) return; y0 = e.touches[0].clientY; dy = 0; panou.style.transition = "none"; }, { passive: true });
      panou.addEventListener("touchmove", function (e) { if (y0 === null) return; dy = Math.max(0, e.touches[0].clientY - y0); panou.style.transform = "translateY(" + dy + "px)"; }, { passive: true });
      panou.addEventListener("touchend", function () { if (y0 === null) return; y0 = null; panou.style.transition = ""; panou.style.transform = ""; if (dy > 90) inchide(); });
      setTimeout(function () { var x = panou && panou.querySelector(".pc-x"); if (x) x.focus({ preventScroll: true }); }, 50);
    };
    document.addEventListener("keydown", function (e) { if (e.key === "Escape") inchide(); });
    cats.addEventListener("touchstart", incarca, { passive: true, once: true });
    cats.addEventListener("click", function (e) {
      var a = e.target.closest && e.target.closest("a[data-cat]"); if (!a || e.ctrlKey || e.metaKey || e.shiftKey) return;
      var slug = a.getAttribute("data-cat");
      var gata = function (d) { var m = d && d.querySelector('.mega[data-cat="' + slug + '"]'); if (!m || !m.querySelector(".mega-subs a")) { location.href = a.href; return; } deschide(a, m); };
      e.preventDefault();
      if (frag) gata(frag); else incarca().then(gata);
    });
  })();
  // antet compact la derulare
  var antetMic = function () { document.documentElement.classList.toggle("derulat", window.scrollY > 120); };
  addEventListener("scroll", antetMic, { passive: true }); antetMic();
  // pagina produsului: copiere link pentru partajare
  document.addEventListener("click", function (ev) {
    var b = ev.target && ev.target.closest ? ev.target.closest(".copiaza-link") : null; if (!b) return;
    var u = b.getAttribute("data-url"), gata = function () { b.textContent = "Link copiat ✓"; setTimeout(function () { b.textContent = "Copiază linkul"; }, 2000); };
    if (navigator.share && matchMedia("(pointer:coarse)").matches) { navigator.share({ url: u, title: document.title }).catch(function () {}); return; }
    try { navigator.clipboard.writeText(u).then(gata, gata); } catch (e) { gata(); }
  });
  // vitrina prima pagina: butoanele caruselului „Ofertele zilei”
  document.querySelectorAll(".car-b").forEach(function (b) {
    b.addEventListener("click", function () { var sir = b.closest("section").querySelector("[data-carusel]"); if (sir) sir.scrollBy({ left: Number(b.getAttribute("data-dir")) * sir.clientWidth * 0.9, behavior: "smooth" }); });
  });

  /* ---------- interesele vizitatorului (DOAR in browserul lui, fara cookie-uri) + vitrina care se schimba la fiecare vizita ---------- */
  var INT_K = "pretino-interese", REC_K = "pretino-recent";
  var interese = (function () { try { var x = JSON.parse(store.get(INT_K) || "{}"); return x && typeof x === "object" ? x : {}; } catch (e) { return {}; } })();
  interese.c = interese.c || {}; interese.s = interese.s || {};
  (function () { // interesele vechi se estompeaza (scade la jumatate la ~2 saptamani)
    var z = interese.t ? (Date.now() - interese.t) / 864e5 : 0;
    if (z > 1) { var f = Math.pow(0.5, z / 14); ["c", "s"].forEach(function (k) { for (var x in interese[k]) { interese[k][x] *= f; if (interese[k][x] < 0.3) delete interese[k][x]; } }); }
  })();
  function noteaza(c, sub, w) {
    if (!c || !/^[a-z0-9-]+$/.test(c)) return;
    interese.c[c] = (interese.c[c] || 0) + w;
    if (sub && /^[a-z0-9-]+$/.test(sub)) interese.s[c + "/" + sub] = (interese.s[c + "/" + sub] || 0) + w;
    interese.t = Date.now(); store.set(INT_K, JSON.stringify(interese));
  }
  // semnale: categoria/subcategoria vizitata, produsul deschis, oferta apasata, cautarea facuta
  (function () {
    var m = location.pathname.match(/^\/categorie\/([a-z0-9-]+)\/(?:([a-z0-9-]+)\/)?/);
    if (m) noteaza(m[1], m[2] && !/^pagina-\d+$/.test(m[2]) ? m[2] : "", 3);
    else if (/^\/produs\//.test(location.pathname) && document.body.getAttribute("data-cat")) noteaza(document.body.getAttribute("data-cat"), "", 2);
  })();
  document.addEventListener("click", function (ev) {
    var el = ev.target && ev.target.closest ? ev.target.closest("[data-c]") : null; if (!el || !ev.target.closest("a")) return;
    noteaza(el.getAttribute("data-c"), el.getAttribute("data-s"), 4);
    var f = el.querySelector(".fav[data-id]"), id = f ? f.getAttribute("data-id") : el.getAttribute("data-id");
    if (id) { var r = []; try { r = JSON.parse(store.get(REC_K) || "[]"); } catch (e) {} r = [id].concat(r.filter(function (x) { return x !== id; })).slice(0, 20); store.set(REC_K, JSON.stringify(r)); }
  }, true);
  var qCauta = /^\/cauta\//.test(location.pathname) ? (new URLSearchParams(location.search).get("q") || "").trim() : "";
  if (qCauta.length >= 2) load().then(function () {
    var n = {}; dupaRelevanta(cauta(qCauta)).slice(0, 30).forEach(function (o) { var k = o.c + "/" + o.s; n[k] = (n[k] || 0) + 1; });
    var top = Object.keys(n).sort(function (a, b) { return n[b] - n[a]; })[0];
    if (top) noteaza(top.split("/")[0], top.split("/")[1], 3);
  }).catch(function () {});
  // greutatea unei oferte pentru vizitator: 1 fara interese; mai mare la categoriile / subcategoriile la care s-a uitat
  var totC = 0, totS = 0; for (var kc in interese.c) totC += interese.c[kc]; for (var ks in interese.s) totS += interese.s[ks];
  var POP = {}; // id oferta -> scor (cele mai apasate de vizitatori primesc o sansa mai mare in vitrina)
  function greutate(o) { return 1 + (totC ? 8 * (interese.c[o.c] || 0) / totC : 0) + (totS ? 6 * (interese.s[o.c + "/" + o.s] || 0) / totS : 0) + (POP[o.id] ? 2 + POP[o.id] / 10 : 0); }
  function cheieAleatoare(o) { if (o._rk === undefined) o._rk = Math.pow(Math.random(), 1 / greutate(o)); return o._rk; } // tragere ponderata (Efraimidis-Spirakis)
  function alege(l, n, maxMag) {
    var s = l.slice().sort(function (a, b) { return cheieAleatoare(b) - cheieAleatoare(a); }), r = [], pm = {};
    for (var i = 0; i < s.length && r.length < n; i++) { var m = s[i].m; if (maxMag && (pm[m] = (pm[m] || 0) + 1) > maxMag) continue; r.push(s[i]); }
    return r;
  }
  var catPreferata = (function () { var b = null; for (var c in interese.c) if (interese.c[c] >= 3 && (!b || interese.c[c] > interese.c[b])) b = c; return b; })();
  var VIT = null;
  (function () {
    var zi = document.querySelector('[data-vit="zi"]'), top = document.querySelector('[data-vit="top"]');
    // randurile simple de pe prima pagina: aceleasi oferte, alta ordine la fiecare vizita
    Array.prototype.forEach.call(document.querySelectorAll('[data-vit="amesteca"]'), function (r) {
      var k = Array.prototype.slice.call(r.children); k.sort(function () { return Math.random() - 0.5; }); k.forEach(function (x) { r.appendChild(x); });
    });
    if (!zi && !top) return;
    var ver = ((document.querySelector('link[href^="/stil.css"]') || {}).href || "").split("v=")[1] || "";
    // ofertele cele mai apasate de vizitatori (ultimele 14 zile, panou /_s/p); daca lipsesc, vitrina merge normal
    var pop = /(^|\.)pretino\.ro$/.test(location.hostname) ? fetch("/_s/p").then(function (r) { return r.ok ? r.json() : { o: [] }; }).catch(function () { return { o: [] }; }) : Promise.resolve({ o: [] });
    Promise.all([fetch("/vitrina.json?v=" + ver).then(function (r) { if (!r.ok) throw new Error(r.status); return r.json(); }), pop]).then(function (rez) {
      var D = rez[0], P = {}, PA = {}; ((rez[1] && rez[1].o) || []).forEach(function (x, i) { if (x && x[0]) P[x[0]] = 40 - i; });
      ((rez[1] && rez[1].a) || []).forEach(function (x, i) { if (x && x[0]) PA[x[0]] = 40 - i; });
      POP = P;
      D.o.forEach(function (o) { o.r2 = Math.round((1 - o.p / o.v) * 100); });
      VIT = D;
      var folosite = {}, ziId = {};
      var marcheaza = function (l) { l.forEach(function (o) { folosite[o.id] = 1; }); return l; };
      var libere = function (o) { return !folosite[o.id]; };
      // 1) Ofertele zilei: 8 oferte bune (min. 150 lei, min. -15%), cel mult 2 de la acelasi magazin, alese din nou la fiecare vizita
      if (zi) {
        var lz = marcheaza(alege(D.o.filter(function (o) { return o.p >= 150 && o.r2 >= 15; }), 8, 2));
        lz.forEach(function (o) { ziId[o.id] = 1; });
        if (lz.length >= 3) { zi.innerHTML = lz.map(function (o) { return slide(o, D); }).join(""); zi.scrollLeft = 0; }
      }
      // 2) Recomandate pentru tine: doar daca vizitatorul s-a uitat deja la ceva
      var pt = $("vit-pentru-tine");
      if (pt && catPreferata) {
        var lp = marcheaza(alege(D.o.filter(function (o) { return libere(o) && (interese.c[o.c] || 0) >= 3 && o.r2 >= 10; }), 12, 3));
        if (lp.length >= 4) pt.innerHTML = '<section class="rand rand-tine" aria-label="Recomandate pentru tine"><div class="rand-cap"><h2>Recomandate pentru tine<small>după ce te-a interesat pe Pretino</small></h2><button type="button" class="rand-tot vit-uita">Nu mai personaliza</button></div><div class="rand-sir">' + lp.map(function (o, i) { return card(o, 9, D); }).join("") + "</div></section>";
      }
      // 3) Cele mai mari reduceri: file pe categorii; implicit categoria preferata; 12 alese din primele 40 ale categoriei, la fiecare vizita altele
      if (top) {
        var sec = top.closest("section"), tabs = sec.querySelector(".vit-tabs"), linkTot = sec.querySelector(".rand-tot");
        var nr = {}; D.o.forEach(function (o) { nr[o.c] = (nr[o.c] || 0) + 1; });
        var cats = Object.keys(nr).filter(function (c) { return nr[c] >= 8 && D.c[c]; }).sort(function (a, b) { return nr[b] - nr[a]; });
        var arata = function (c) {
          var l = D.o.filter(function (o) { return (!c || o.c === c) && !ziId[o.id]; }).sort(function (a, b) { return b.r2 - a.r2 || a.p - b.p; }).slice(0, c ? 40 : 60);
          var x = alege(l, 12, c ? 0 : 3).sort(function (a, b) { return b.r2 - a.r2; });
          top.innerHTML = x.map(function (o) { return card(o, 9, D); }).join(""); top.scrollLeft = 0; marcheazaFav();
          Array.prototype.forEach.call(tabs.children, function (b) { b.setAttribute("aria-selected", String(b.getAttribute("data-c") === (c || ""))); });
          if (linkTot) linkTot.setAttribute("href", c ? (D.t && D.t[c]) || "/categorie/" + c + "/" : "/top-oferte/");
        };
        tabs.innerHTML = ['<button type="button" role="tab" data-c="">Toate</button>'].concat(cats.map(function (c) { return '<button type="button" role="tab" data-c="' + esc(c) + '">' + esc(D.c[c]) + "</button>"; })).join("");
        tabs.hidden = false;
        tabs.addEventListener("click", function (ev) { var b = ev.target.closest("button"); if (b) arata(b.getAttribute("data-c") || null); });
        arata(catPreferata && nr[catPreferata] >= 8 ? catPreferata : null);
      }
      // 3b) Populare: ofertele la care au dat click cei mai multi vizitatori (doar cele inca in vitrina.json)
      var vp = $("vit-populare");
      if (vp) {
        // „Cele mai accesate azi” (click-urile reale de azi); daca azi sunt prea putine, ultimele 14 zile
        var dupa = function (M) { return D.o.filter(function (o) { return M[o.id]; }).sort(function (a, b) { return M[b.id] - M[a.id]; }).slice(0, 12); };
        var lazi = dupa(PA), azi = lazi.length >= 4, lpop = azi ? lazi : dupa(POP);
        var tpop = azi ? "Cele mai accesate azi" : "Cele mai accesate în ultimele 14 zile";
        if (lpop.length >= 4) vp.innerHTML = '<section class="rand rand-pop" aria-label="' + tpop + '"><div class="rand-cap"><h2>' + tpop + '<small>după click-urile reale ale vizitatorilor Pretino</small></h2></div><div class="rand-sir">' + lpop.map(function (o, i) { return card(o, 9, D).replace('<span class="badge">', '<span class="loc-pop" title="Locul ' + (i + 1) + ' după click-uri">#' + (i + 1) + '</span><span class="badge">'); }).join("") + "</div></section>";
      }
      // 4) Vazute recent: ofertele pe care vizitatorul le-a deschis (doar cele inca in bazin)
      var vr = $("vit-recent"), rec = []; try { rec = JSON.parse(store.get(REC_K) || "[]"); } catch (e) {}
      if (vr && rec.length) {
        var dupaId = {}; D.o.forEach(function (o) { dupaId[o.id] = o; });
        var lr = rec.map(function (id) { return dupaId[id]; }).filter(Boolean).slice(0, 12);
        if (lr.length >= 2) vr.innerHTML = '<section class="rand" aria-label="Văzute recent"><div class="rand-cap"><h2>Văzute recent</h2><button type="button" class="rand-tot vit-sterge-rec">Șterge istoricul</button></div><div class="rand-sir">' + lr.map(function (o) { return card(o, 9, D); }).join("") + "</div></section>";
      }
      marcheazaFav();
      document.dispatchEvent(new CustomEvent("pretino-vitrina"));
    }).catch(function () { /* ramane vitrina din HTML */ });
    document.addEventListener("click", function (ev) {
      if (ev.target.closest(".vit-uita")) { store.set(INT_K, "{}"); var s = ev.target.closest("section"); if (s) s.remove(); }
      if (ev.target.closest(".vit-sterge-rec")) { store.set(REC_K, "[]"); var s2 = ev.target.closest("section"); if (s2) s2.remove(); }
    });
  })();
  function slide(o, D) {
    var mn = D.m[o.m] || o.m, u = esc(o.u), ext = ' rel="sponsored nofollow noopener" target="_blank"';
    var mare = imgMare(o.i);
    return '<article class="zi-slide" data-c="' + esc(o.c) + '" data-s="' + esc(o.s || "") + '" data-id="' + esc(o.id) + '" data-m="' + esc(o.m) + '"><a class="zi-poza" href="' + u + '"' + ext + ' tabindex="-1" aria-hidden="true"><img src="' + esc(mare) + '" alt="' + esc(o.t) + '" loading="lazy" decoding="async" referrerpolicy="no-referrer" width="320" height="240"' + (mare !== o.i ? ' data-t="' + esc(o.i) + '"' : "") + ' onerror="if(this.dataset.t){this.src=this.dataset.t;delete this.dataset.t;return}this.parentNode.classList.add(\'fara\')"></a><div class="zi-info"><span class="zi-red">-' + o.r2 + '%</span><a class="zi-tit" href="' + u + '"' + ext + ">" + esc(o.t) + '</a><span class="zi-mag">la ' + esc(mn) + '</span><span class="zi-pret"><b>' + lei(o.p) + "</b><s>" + lei(o.v) + '</s></span><span class="zi-ec">Economisești ' + lei(o.v - o.p) + '</span>' + (D && D.k && D.k[o.m] ? '<div class="cupon" title="Introdu codul în coș. Prețul afișat nu îl include."><span class="cupon-et">Cupon <b>' + esc(D.k[o.m].cod) + "</b><small>" + esc(D.k[o.m].text) + ' în coș</small></span><button type="button" class="copiaza" data-cod="' + esc(D.k[o.m].cod) + '">Copiază</button></div>' : "") + '<a class="btn zi-btn" href="' + u + '"' + ext + ">Vezi oferta " + ICON_EXTERN + "</a></div></article>";
  }
  if (!main) return;
  var cfg = JSON.parse(main.getAttribute("data-lista"));
  var lista = $("lista"), mai = $("mai"), gol = $("rez-gol"), nrRez = $("nr-rez"), PAS = cfg.pe || 48;
  var elMin = $("p-min"), elMax = $("p-max"), rMin = $("p-min-r"), rMax = $("p-max-r"), umplere = $("umplere"), sortSel = $("sortare");
  var ACASA1 = cfg.mod === "acasa" && !/\/pagina-\d+\/$/.test(location.pathname);
  var IMPL = cfg.mod === "cauta" ? "rel" : ACASA1 ? "rec" : "red";   // la cautare lista porneste de la relevanta; pe prima pagina: recomandate (se schimba la fiecare vizita)
  var state = { sub: "", mags: [], min: 0, max: cfg.max, red: 0, sort: IMPL, nou: false };
  if (ACASA1) { var oRec = document.createElement("option"); oRec.value = "rec"; oRec.textContent = "Recomandate"; sortSel.insertBefore(oRec, sortSel.firstChild); sortSel.value = "rec"; }
  if (cfg.mod === "cauta") { var oRel = document.createElement("option"); oRel.value = "rel"; oRel.textContent = "Relevanță"; $("sortare").insertBefore(oRel, $("sortare").firstChild); }
  var baza = [], rez = [], shown = 0, maxScope = cfg.max;
  var params = new URLSearchParams(location.search);
  var pregatit = false, client = false;   // client = lista e (re)construita din catalog in browser; altfel ramane HTML-ul primit
  var SORT = {
    rec: function (a, b) { return cheieAleatoare(b) - cheieAleatoare(a); },
    rel: function (a, b) { return (b.sc || 0) - (a.sc || 0) || b.r2 - a.r2 || a.p - b.p; },
    red: function (a, b) { return b.r2 - a.r2 || a.p - b.p || (a.id < b.id ? -1 : a.id > b.id ? 1 : 0); },
    econ: function (a, b) { return (b.v - b.p) - (a.v - a.p) || a.p - b.p; },
    "pret-cresc": function (a, b) { return a.p - b.p; },
    "pret-desc": function (a, b) { return b.p - a.p; }
  };
  var PARAMETRI = ["sub", "m", "min", "max", "red", "sort", "nou"];
  var areParametri = PARAMETRI.some(function (k) { return params.has(k); });
  var numar = function (v) { var n = Number(v); return isFinite(n) && n >= 0 ? n : null; };

  // parametri din URL: valorile invalide sunt ignorate (nu produc liste goale sau erori)
  function citesteUrl() {
    var sub = params.get("sub") || "";
    state.sub = /^[a-z0-9-]+$/.test(sub) ? sub : "";
    state.mags = (params.get("m") || "").split(",").filter(function (x) { return /^[a-z0-9-]+$/.test(x); });
    var red = Number(params.get("red"));
    state.red = [20, 30, 40, 50].indexOf(red) >= 0 ? red : 0;
    var sort = params.get("sort");
    state.sort = SORT[sort] && (sort !== "rel" || cfg.mod === "cauta") && (sort !== "rec" || ACASA1) ? sort : IMPL;
    state.nou = params.get("nou") === "1";
    state.min = numar(params.get("min")) || 0;
    state.max = params.get("max") === null ? null : numar(params.get("max"));
  }
  function scrieUrl() {
    var p = new URLSearchParams();
    if (cfg.mod === "cauta" && params.get("q")) p.set("q", params.get("q"));
    if (state.sub) p.set("sub", state.sub);
    if (state.mags.length) p.set("m", state.mags.join(","));
    if (state.min > 0) p.set("min", state.min);
    if (state.max !== null && state.max < maxScope) p.set("max", state.max);
    if (state.red) p.set("red", state.red);
    if (state.sort !== IMPL) p.set("sort", state.sort);
    if (state.nou) p.set("nou", "1");
    var s = p.toString();
    // dupa filtrare in browser lista porneste de la inceput: adresa revine la prima pagina a listei (cfg.baza)
    try { history.replaceState(null, "", (cfg.baza || location.pathname) + (s ? "?" + s : "")); } catch (e) { /* ignorat */ }
  }
  function ascundePagini() { var n = document.querySelector(".pagini"); if (n) n.hidden = true; }
  function aplica() {
    client = true; ascundePagini();
    var mn = state.min, mx = state.max === null ? Infinity : state.max;
    rez = baza.filter(function (o) {
      return (!state.sub || o.s === state.sub) && (!state.mags.length || state.mags.indexOf(o.m) >= 0) && o.p >= mn && o.p <= mx && o.r2 >= state.red && (!state.nou || !o.x);
    }).sort(SORT[state.sort] || SORT.red);
    shown = 0; lista.innerHTML = ""; randeaza(); scrieUrl();
    nrRez.textContent = rez.length + (rez.length === 1 ? " ofertă" : " oferte");
    gol.hidden = rez.length > 0;
    var na = $("nr-aplica"); if (na) na.textContent = rez.length;
    if (!rez.length) stareGoala();
    main.classList.toggle("fav-gol", cfg.mod === "favorite" && !favorite.length);
    afiseazaActive(); decoreazaCarduri();
  }
  // ---- filtre active (etichete care se pot sterge) si contorul de pe butonul „Filtre” ----
  function filtreActive() {
    var l = [];
    if (state.sub) { var c = document.querySelector('.subcats .chip[data-sub="' + state.sub + '"]'); l.push({ k: "sub", t: c ? c.textContent.trim() : state.sub }); }
    state.mags.forEach(function (m) { l.push({ k: "m:" + m, t: data.m[m] || m }); });
    if (state.min > 0 || state.max !== null) l.push({ k: "pret", t: "Preț: " + state.min + (state.max === null ? "+" : "–" + state.max) + " lei" });
    if (state.red) l.push({ k: "red", t: "Reducere min. " + state.red + "%" });
    if (state.nou) l.push({ k: "nou", t: "Doar produse noi" });
    return l;
  }
  function afiseazaActive() {
    var l = filtreActive(), box = $("active"), cnt = $("cnt-filtre");
    if (cnt) { cnt.textContent = l.length; cnt.hidden = !l.length; }
    if (!box) return;
    box.hidden = !l.length;
    box.innerHTML = l.length ? l.map(function (x) { return '<button type="button" class="ach" data-k="' + esc(x.k) + '" aria-label="Scoate filtrul ' + esc(x.t) + '">' + esc(x.t) + ' <span aria-hidden="true">✕</span></button>'; }).join("") + '<button type="button" class="ach tot" data-k="*">Șterge toate</button>' : "";
  }
  function scoateFiltru(k) {
    if (k === "*") return reseteaza();
    if (k === "sub") state.sub = ""; else if (k === "pret") { state.min = 0; state.max = null; } else if (k === "red") state.red = 0; else if (k === "nou") state.nou = false;
    else if (k.indexOf("m:") === 0) state.mags = state.mags.filter(function (m) { return m !== k.slice(2); });
    seteazaControale(); cuDate(aplica);
  }
  // ---- stari goale utile ----
  var catLinks = function () { return Array.prototype.map.call(document.querySelectorAll(".cats a"), function (a) { return '<a class="btn-link" href="' + esc(a.getAttribute("href")) + '">' + esc(a.textContent.trim()) + "</a>"; }).join(""); };
  function stareGoala() {
    var q = (params.get("q") || "").trim();
    if (cfg.mod === "favorite" && !favorite.length) {
      gol.innerHTML = '<div class="gol-ic" aria-hidden="true">' + ICON_INIMA + '</div><b>Nu ai salvat nicio ofertă</b>Apasă pe inimă la o ofertă ca s-o găsești aici, cu prețul de la salvare și cu semnalarea scăderilor de preț.<div class="gol-acte"><a class="btn-link mare" href="/">Vezi ofertele</a><a class="btn-link" href="/top-oferte/">Top economii</a></div>';
    } else if (cfg.mod === "cauta") {
      var h = q ? "<b>Nicio ofertă pentru „" + esc(q) + "”</b>Verifică ortografia sau încearcă mai puține cuvinte, mai generale." : "<b>Ce cauți?</b>Scrie în caseta de sus numele produsului sau al magazinului.", cuv = q.split(/\s+/).filter(Boolean);
      for (var n = cuv.length - 1; n >= 1; n--) { var q2 = cuv.slice(0, n).join(" "); if (cauta(q2).length) { h += '<p>Încearcă: <a href="/cauta/?q=' + encodeURIComponent(q2) + '">' + esc(q2) + "</a></p>"; break; } }
      // in loc de pagina goala: cele mai bune oferte din catalog, ca vizitatorul sa aiba de unde alege
      var bune = data && data.complet ? data.o.filter(function (o) { return o.i && o.r2 >= 20 && o.p >= 50; }).sort(function (a, b) { return (b.v - b.p) - (a.v - a.p); }).slice(0, 40) : [];
      for (var bi = bune.length - 1; bi > 0; bi--) { var bj = Math.floor(Math.random() * (bi + 1)), bt = bune[bi]; bune[bi] = bune[bj]; bune[bj] = bt; }
      gol.innerHTML = h + '<p class="gol-et">Sau alege o categorie:</p><div class="gol-acte">' + catLinks() + "</div>" + (bune.length >= 4 ? '<p class="gol-et">Poate te interesează:</p><div class="grid gol-grid">' + bune.slice(0, 4).map(function (o, i) { return card(o, 9); }).join("") + "</div>" : "");
      if (bune.length) marcheazaFav();
    } else {
      gol.innerHTML = "<b>Nicio ofertă cu filtrele alese</b>Poți scoate un filtru sau le poți șterge pe toate." + (filtreActive().length ? '<div class="gol-acte"><button type="button" class="btn-link mare reset-gol">Resetează filtrele</button></div>' : "");
    }
  }
  // ---- carduri: pret la salvare (favorite) si bifa „Compară” ----
  var cmpSel = [];
  function decoreazaCarduri() {
    if (cfg.mod !== "favorite") return;
    Array.prototype.forEach.call(lista.querySelectorAll(".card"), function (c) {
      if (c.querySelector(".cmp")) return;
      var f = c.querySelector(".fav"), id = f && f.getAttribute("data-id"), o = data.o.filter(function (x) { return x.id === id; })[0];
      if (!o) return;
      var sv = pretSalvat[id];
      if (!sv) { sv = pretSalvat[id] = o.p; store.set("pretino-fav-pret", JSON.stringify(pretSalvat)); }
      var diff = Math.round((sv - o.p) * 100) / 100;
      if (Math.abs(diff) >= 0.01) {
        var pr = c.querySelector(".pretrand"), n = document.createElement("span");
        n.className = "pret-salvat " + (diff > 0 ? "scazut" : "crescut");
        n.textContent = "La salvare: " + lei(sv) + " · " + (diff > 0 ? "a scăzut cu " + lei(diff) : "a crescut cu " + lei(-diff));
        c.insertBefore(n, pr);
      }
      var lb = document.createElement("label"); lb.className = "cmp";
      lb.innerHTML = '<input type="checkbox" data-cmp="' + esc(id) + '"' + (cmpSel.indexOf(id) >= 0 ? " checked" : "") + "> Compară";
      c.appendChild(lb);
    });
    // bifele peste limita de 3 se dezactiveaza
    var bife = lista.querySelectorAll("[data-cmp]");
    Array.prototype.forEach.call(bife, function (b) { b.disabled = cmpSel.length >= 3 && !b.checked; });
    randeazaComparare();
    // preturile vazute acum devin referinta pentru semnalarea din antet
    if (data) { var nou = {}; favorite.forEach(function (id) { var o = data.o.filter(function (x) { return x.id === id; })[0]; if (o) nou[id] = o.p; }); pretVazut = nou; store.set("pretino-fav-vazut", JSON.stringify(nou)); store.set("pretino-fav-sc", "0"); store.set("pretino-fav-t", String(Date.now())); marcheazaFav(); }
  }
  function randeazaComparare() {
    var box = $("compara"); if (!box) return;
    if (lista.previousElementSibling !== box) lista.parentNode.insertBefore(box, lista);
    if (cmpSel.length < 2) { box.hidden = cmpSel.length === 0; box.innerHTML = cmpSel.length ? '<p class="cmp-ind">Alege încă o ofertă pentru comparare (maximum 3).</p>' : ""; return; }
    var of = cmpSel.map(function (id) { return data.o.filter(function (x) { return x.id === id; })[0]; }).filter(Boolean);
    var minP = Math.min.apply(null, of.map(function (o) { return o.p; }));
    var rand = function (et, f, cls) { return "<tr><th scope=\"row\">" + et + "</th>" + of.map(function (o) { return "<td" + (cls && cls(o) ? ' class="' + cls(o) + '"' : "") + ">" + f(o) + "</td>"; }).join("") + "</tr>"; };
    box.hidden = false;
    box.innerHTML = '<div class="cmp-cap"><h3>Comparare (' + of.length + ')</h3><button type="button" class="ach tot" data-cmp-gol="1">Închide comparația</button></div><div class="cmp-tabel"><table><caption class="sr">Comparare oferte salvate</caption><thead><tr><th scope="col"><span class="sr">Caracteristică</span></th>' + of.map(function (o) { return '<th scope="col">' + esc(o.t) + "</th>"; }).join("") + "</tr></thead><tbody>" +
      rand("Magazin", function (o) { return esc(data.m[o.m] || o.m); }) +
      rand("Preț", function (o) { return "<b>" + lei(o.p) + "</b>" + (o.p === minP && of.length > 1 ? " · cel mai mic" : ""); }, function (o) { return o.p === minP ? "cel-mai-bun" : ""; }) +
      rand("Preț de referință", function (o) { return lei(o.v); }) +
      rand("Reducere", function (o) { return "-" + o.r2 + "%"; }) +
      rand("Economie", function (o) { return lei(o.v - o.p); }) +
      rand("Condiție", function (o) { return o.x ? COND[o.x] : "Nou"; }) +
      rand("Specificații din titlu", function (o) { var sp = specuri(o.t, o.c); return sp.length ? esc(sp.join(" · ")) : "–"; }) +
      rand("Oferta", function (o) { return '<a href="' + esc(o.u) + '" rel="sponsored nofollow noopener" target="_blank">Vezi la ' + esc(data.m[o.m] || o.m) + "</a>"; }) +
      "</tbody></table></div>";
  }
  function randeaza() {
    var ex = {}, next = [], j = shown, start = lista.querySelectorAll(".card").length;   // fara dubluri fata de ce e deja in lista
    Array.prototype.forEach.call(lista.querySelectorAll(".fav[data-id]"), function (b) { ex[b.getAttribute("data-id")] = 1; });
    while (j < rez.length && next.length < PAS) { if (!ex[rez[j].id]) next.push(rez[j]); j++; }
    lista.insertAdjacentHTML("beforeend", next.map(function (o, i) { return card(o, start + i); }).join(""));
    shown = j; mai.hidden = shown >= rez.length; marcheazaFav(); if (cfg.mod === "favorite") decoreazaCarduri();
  }
  // „Arata mai multe” pe lista primita in HTML: continua de unde se termina pagina curenta (aceeasi ordine ca in HTML, fara dubluri sau salturi)
  function maiMulte() {
    cuDate(function () {
      if (client) return randeaza();
      if (!shown) { rez = baza; shown = cfg.fin; }
      randeaza(); ascundePagini();
    });
  }
  mai.addEventListener("click", maiMulte);

  function sincronizeazaPret(sursa) {
    var a, b;
    if (sursa === "rmin" || sursa === "rmax") { a = Number(rMin.value); b = Number(rMax.value); }
    else { a = Number(elMin.value) || 0; b = elMax.value === "" ? maxScope : Number(elMax.value); }
    if (a > b) { if (sursa === "max" || sursa === "rmax") a = b; else b = a; }
    a = Math.max(0, a); b = Math.min(maxScope, b);
    if (sursa !== "min" || document.activeElement !== elMin) elMin.value = a;
    if (sursa !== "max" || document.activeElement !== elMax) elMax.value = b;
    rMin.value = a; rMax.value = b;
    umplere.style.left = (a / maxScope * 100) + "%"; umplere.style.right = (100 - b / maxScope * 100) + "%";
    state.min = a; state.max = b >= maxScope ? null : b;
  }
  function seteazaControale() {
    elMin.value = state.min; elMax.value = state.max === null ? maxScope : state.max;
    sincronizeazaPret("max");
    var radios = document.querySelectorAll('input[name="red"]');
    for (var i = 0; i < radios.length; i++) radios[i].checked = Number(radios[i].value) === state.red;
    var nn = $("f-nou"); if (nn) nn.checked = state.nou;
    var cbs = document.querySelectorAll('#f-mag input');
    for (var j = 0; j < cbs.length; j++) cbs[j].checked = state.mags.indexOf(cbs[j].value) >= 0;
    var chips = document.querySelectorAll(".subcats .chip[data-sub]");
    for (var k = 0; k < chips.length; k++) { if (chips[k].getAttribute("data-sub") === state.sub) chips[k].setAttribute("aria-current", "page"); else chips[k].removeAttribute("aria-current"); }
    sortSel.value = state.sort;
  }
  function construiesteMagazine() {
    var f = $("f-mag"); if (!f) return;
    var c = {}; baza.forEach(function (o) { c[o.m] = (c[o.m] || 0) + 1; });
    f.innerHTML = Object.keys(c).sort(function (a, b) { return c[b] - c[a]; }).map(function (m) {
      return '<label class="opt"><input type="checkbox" name="m" value="' + esc(m) + '"><span>' + esc(data.m[m] || m) + '</span><span class="nr">' + c[m] + "</span></label>";
    }).join("");
  }
  function pregatesteScope() {
    var q = params.get("q") || "";
    if (cfg.mod === "categorie") baza = data.o.filter(function (o) { return o.c === cfg.cat && (!cfg.sub || o.s === cfg.sub) && (!cfg.tip || o.g === cfg.tip); });
    else if (cfg.mod === "brand") baza = data.o.filter(function (o) { return o.b === cfg.brand; });
    else if (cfg.mod === "magazin") baza = data.o.filter(function (o) { return o.m === cfg.mag; });
    else if (cfg.mod === "cauta") baza = cauta(q);
    else if (cfg.mod === "favorite") baza = data.o.filter(function (o) { return favorite.indexOf(o.id) >= 0; });
    else baza = data.o.slice();
    var mx = 10; baza.forEach(function (o) { if (o.p > mx) mx = o.p; });
    maxScope = mx <= 500 ? Math.ceil(mx / 10) * 10 : mx <= 5000 ? Math.ceil(mx / 100) * 100 : Math.ceil(mx / 1000) * 1000;
    [elMin, elMax, rMin, rMax].forEach(function (e) { e.max = maxScope; });
    if (cfg.mod === "cauta") {
      $("h1").textContent = q ? "Rezultate pentru „" + q + "”" : "Căutare";
      $("sub-titlu").textContent = q ? (ultimaCorectie ? "Nu am găsit „" + q + "”. Îți arătăm rezultatele pentru „" + ultimaCorectie + "”." : "Oferte care conțin toți termenii căutați.") : "Scrie ce cauți în caseta de sus.";
      var mg = $("migaja-curenta"); if (mg) mg.textContent = "Căutare";
      document.title = (q ? "„" + q + "” – " : "") + "Căutare | Pretino";
    }
    if (cfg.mod === "favorite") { var s = $("sub-titlu"); if (s) s.textContent = baza.length ? "Ofertele pe care le-ai salvat în acest browser. Poți compara până la 3 și vezi cum s-a schimbat prețul de la salvare." : "Salvează oferte cu inima de pe carduri și le găsești aici."; }
  }
  function pregateste() {
    pregatit = true; pregatesteScope();
    if (cfg.mod === "cauta" || cfg.mod === "favorite") construiesteMagazine();
    // valori invalide din URL fata de catalogul real: magazine / subcategorii inexistente se ignora
    state.mags = state.mags.filter(function (m) { return !!data.m[m]; });
    if (state.sub && !baza.some(function (o) { return o.s === state.sub; })) state.sub = "";
    if (state.max !== null && state.max > maxScope) state.max = null;
    seteazaControale();
  }
  // ruleaza fn dupa incarcarea catalogului (o singura data, doar la prima interactiune)
  function cuDate(fn) {
    if (pregatit) return fn();
    load().then(function () { if (!pregatit) pregateste(); fn(); }).catch(function () { /* fara catalog ramane lista din HTML */ });
  }
  function reseteaza() { state.sub = ""; state.mags = []; state.min = 0; state.max = null; state.red = 0; state.sort = IMPL; state.nou = false; seteazaControale(); if (client) cuDate(aplica); }

  // evenimente
  var ft = $("filtre");
  ft.addEventListener("change", function (e) {
    var t = e.target;
    if (t.name === "m") state.mags = Array.prototype.map.call(document.querySelectorAll('#f-mag input:checked'), function (x) { return x.value; });
    else if (t.name === "red") state.red = Number(t.value);
    else if (t.name === "nou") state.nou = t.checked;
    else return;
    cuDate(aplica);
  });
  var pretTimer = null, pretAplica = function () { clearTimeout(pretTimer); pretTimer = setTimeout(function () { cuDate(aplica); }, 120); };
  elMin.addEventListener("input", function () { sincronizeazaPret("min"); pretAplica(); });
  elMax.addEventListener("input", function () { sincronizeazaPret("max"); pretAplica(); });
  rMin.addEventListener("input", function () { sincronizeazaPret("rmin"); pretAplica(); });
  rMax.addEventListener("input", function () { sincronizeazaPret("rmax"); pretAplica(); });
  $("reset").addEventListener("click", reseteaza);
  // filtre rapide: un click aplica (sau scoate) filtrul; butoanele arata ce e activ
  var rapide = document.querySelectorAll("[data-rapid]");
  var marcheazaRapide = function () {
    for (var i = 0; i < rapide.length; i++) {
      var v = rapide[i].getAttribute("data-rapid").split(":"), on = v[0] === "max" ? state.max === Number(v[1]) : v[0] === "red" ? state.red === Number(v[1]) : state.nou;
      rapide[i].setAttribute("aria-pressed", on ? "true" : "false");
    }
  };
  for (var ri = 0; ri < rapide.length; ri++) rapide[ri].addEventListener("click", function () {
    var b = this, v = b.getAttribute("data-rapid").split(":"), on = b.getAttribute("aria-pressed") === "true";
    cuDate(function () {
      if (v[0] === "max") { state.min = 0; state.max = on ? null : Number(v[1]); }
      else if (v[0] === "red") state.red = on ? 0 : Number(v[1]);
      else state.nou = !on;
      seteazaControale(); aplica(); marcheazaRapide();
    });
  });
  ft.addEventListener("change", function () { setTimeout(marcheazaRapide, 0); });
  $("reset").addEventListener("click", function () { setTimeout(marcheazaRapide, 0); });
  document.addEventListener("click", function (e) {
    var t = e.target.closest && e.target.closest("button");
    if (!t) return;
    if (t.classList.contains("ach") && t.hasAttribute("data-k")) scoateFiltru(t.getAttribute("data-k"));
    else if (t.classList.contains("reset-gol")) reseteaza();
    else if (t.hasAttribute("data-cmp-gol")) { cmpSel = []; Array.prototype.forEach.call(lista.querySelectorAll("[data-cmp]"), function (b) { b.checked = false; b.disabled = false; }); randeazaComparare(); }
  });
  lista.addEventListener("change", function (e) {
    var b = e.target; if (!b.hasAttribute || !b.hasAttribute("data-cmp")) return;
    var id = b.getAttribute("data-cmp"), i = cmpSel.indexOf(id);
    if (b.checked && i < 0 && cmpSel.length < 3) cmpSel.push(id); else if (!b.checked && i >= 0) cmpSel.splice(i, 1);
    Array.prototype.forEach.call(lista.querySelectorAll("[data-cmp]"), function (x) { x.disabled = cmpSel.length >= 3 && !x.checked; });
    randeazaComparare();
  });
  sortSel.addEventListener("change", function () { state.sort = sortSel.value; cuDate(aplica); });
  // chipurile cu data-sub sunt filtre in browser (subcategorii fara pagina proprie); celelalte sunt linkuri normale catre pagini
  document.addEventListener("click", function (e) {
    var c = e.target.closest && e.target.closest(".subcats .chip[data-sub]");
    if (!c) return;
    e.preventDefault();
    var nou = c.getAttribute("data-sub") || "";
    if (nou === state.sub && !client) return;   // deja afisata
    state.sub = nou; seteazaControale(); cuDate(aplica);
  });
  onFav = function () { cmpSel = cmpSel.filter(function (id) { return favorite.indexOf(id) >= 0; }); if (cfg.mod === "favorite" && pregatit) { pregatesteScope(); aplica(); } };
  // pregatire discreta a catalogului cand utilizatorul se apropie de controale (fara cost la incarcarea paginii)
  [ft, document.querySelector(".sort"), mai, $("btn-filtre")].forEach(function (el) {
    if (el) ["pointerover", "focusin", "touchstart"].forEach(function (ev) { el.addEventListener(ev, function () { load().catch(function () {}); }, { once: true, passive: true }); });
  });

  // panou de filtre pe ecrane mici
  var vala = $("vala"), btnF = $("btn-filtre");
  var deschide = function (da) { ft.classList.toggle("deschis", da); vala.hidden = !da; if (da) $("filtre-x").focus(); else btnF.focus(); };
  btnF.addEventListener("click", function () { deschide(true); });
  $("filtre-x").addEventListener("click", function () { deschide(false); });
  $("aplica").addEventListener("click", function () { deschide(false); });
  vala.addEventListener("click", function () { deschide(false); });
  document.addEventListener("keydown", function (e) { if (e.key === "Escape" && ft.classList.contains("deschis")) deschide(false); });

  // pornire
  citesteUrl();
  // adresa veche ?sub=<subcategorie> -> pagina proprie a subcategoriei (acelasi continut), pastrand ceilalti parametri
  if (cfg.mod === "categorie" && !cfg.sub && state.sub && (cfg.subRute || []).indexOf(state.sub) >= 0) {
    params.delete("sub"); var rest = params.toString();
    location.replace("/categorie/" + cfg.cat + "/" + state.sub + "/" + (rest ? "?" + rest : "")); return;
  }
  if (cfg.mod === "cauta" || cfg.mod === "favorite" || areParametri) {
    // lista se construieste in browser (cautare, favorite sau filtre din adresa); pentru cautare/favorite HTML-ul nu are produse
    if (cfg.mod === "cauta" || cfg.mod === "favorite") lista.innerHTML = '<div class="skel"></div><div class="skel"></div><div class="skel"></div><div class="skel"></div>';
    load().then(function () { pregateste(); aplica(); }).catch(function () {
      if (cfg.mod === "cauta" || cfg.mod === "favorite") { lista.innerHTML = ""; gol.hidden = false; gol.innerHTML = "<b>Nu am putut încărca ofertele</b>Verifică conexiunea și reîncarcă pagina."; }
    });
  } else {
    mai.hidden = cfg.fin >= cfg.total;   // lista din HTML ramane neschimbata; „Arata mai multe” continua dupa ultimul produs al paginii
    // prima pagina: „Oferte disponibile” = recomandate, alese din nou la fiecare vizita (si dupa interesele vizitatorului)
    if (ACASA1) document.addEventListener("pretino-vitrina", function () {
      if (client || !VIT) return;
      var vaz = {}; Array.prototype.forEach.call(document.querySelectorAll(".vitrina .fav[data-id], .vitrina [data-id]"), function (b) { vaz[b.getAttribute("data-id")] = 1; });
      var l = alege(VIT.o.filter(function (o) { return !vaz[o.id] && o.r2 >= 10; }), lista.querySelectorAll(".card").length || PAS, 14);
      if (l.length >= 12) { lista.innerHTML = l.map(function (o, i) { return card(o, i, VIT); }).join(""); marcheazaFav(); }
    });
  }
})();

/* ---------- statistici anonime (fara cookie-uri, fara stocare in browser, fara IP) ----------
   Trimite catre /_s/c (acelasi domeniu): pagina fara parametri, domeniul sursei si secundele cat pagina a fost vizibila. Nu se trimit pe previzualizare locala,
   pe pagini DEMO, la „Do Not Track”/Global Privacy Control, la browsere automate sau pe dispozitivele excluse cu ?fara-statistici=1 (se anuleaza cu ?cu-statistici=1). */
(function () {
  "use strict";
  try {
    if (!/(^|\.)pretino\.ro$/.test(location.hostname) || document.querySelector(".demo")) return;
    if (navigator.doNotTrack === "1" || navigator.globalPrivacyControl || navigator.webdriver) return;
    var CHEIE = "pretino-fara-stat";
    if (/[?&]fara-statistici=1/.test(location.search)) localStorage.setItem(CHEIE, "1");
    if (/[?&]cu-statistici=1/.test(location.search)) localStorage.removeItem(CHEIE);
    if (localStorage.getItem(CHEIE) === "1") return;
  } catch (e) { /* stocarea indisponibila: se masoara normal */ }
  var trimite = function (o) {
    try { fetch("/_s/c", { method: "POST", body: JSON.stringify(o), keepalive: true, credentials: "omit" }).catch(function () {}); } catch (e) { /* ignorat */ }
  };
  var pid = Array.prototype.map.call(crypto.getRandomValues(new Uint8Array(8)), function (b) { return ("0" + b.toString(16)).slice(-2); }).join("");
  var sursa = "";
  try { var h = new URL(document.referrer).hostname; if (h && h !== location.hostname && h !== "www." + location.hostname) sursa = h; } catch (e) { /* fara sursa */ }
  var acum = function () { return Date.now(); }, vizibil = document.visibilityState === "visible", start = acum(), total = 0;
  trimite({ e: "v", p: pid, c: location.pathname, r: sursa });
  var opreste = function () {
    if (vizibil) { total += acum() - start; vizibil = false; }
    trimite({ e: "t", p: pid, s: Math.round(total / 1000) });
  };
  document.addEventListener("visibilitychange", function () {
    if (document.visibilityState === "hidden") opreste(); else if (!vizibil) { vizibil = true; start = acum(); }
  });
  addEventListener("pagehide", opreste);
  // click pe „Vezi oferta”/titlu/poza spre magazin: magazinul, codul ofertei, categoria si titlul ofertei (pentru panou). Nimic despre vizitator.
  document.addEventListener("click", function (ev) {
    var a = ev.target && ev.target.closest ? ev.target.closest("a[rel~=sponsored]") : null, box = a && a.closest("[data-m]");
    var m = box && box.getAttribute("data-m");
    if (!m || !/^[a-z0-9-]{2,40}$/.test(m)) return;
    var tEl = box.querySelector(".titlu, .zi-tit, .cmp-r > a, h1") || document.querySelector(".prod h1");
    trimite({ e: "c", c: location.pathname, m: m, o: box.getAttribute("data-id") || "", k: box.getAttribute("data-c") || "", t: tEl ? tEl.textContent.trim().slice(0, 120) : "" });
  }, true);

})();
