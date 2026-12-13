// Iconite proprii Pretino (contur 24x24, stroke currentColor). Caile sunt desenate pentru Pretino; nu provin dintr-un pachet extern.
const I = {
  // bara de navigare
  flacara: '<path class="f" d="M12 21.5c-3.9 0-6.5-2.6-6.5-6.2 0-3.3 2.3-5.4 3.6-7.6.4 1.6 1.3 2.6 2.4 3.1C11.4 7.3 12.6 4.6 15 2.5c.2 3.3 3.5 6 3.5 11 0 4.4-2.8 8-6.5 8Z"/><path d="M12 21.5c-3.9 0-6.5-2.6-6.5-6.2 0-3.3 2.3-5.4 3.6-7.6.4 1.6 1.3 2.6 2.4 3.1C11.4 7.3 12.6 4.6 15 2.5c.2 3.3 3.5 6 3.5 11 0 4.4-2.8 8-6.5 8Z"/>',
  procent: '<path d="M19 5 5 19"/><circle cx="7" cy="7" r="2.3"/><circle cx="17" cy="17" r="2.3"/>',
  scadere: '<path d="m3 7 6.5 6.5 4-4L21 17"/><path d="M15 17h6v-6"/>',
  cadou: '<rect class="f" x="4" y="11" width="16" height="10" rx="1.5"/><rect x="3" y="7.5" width="18" height="3.5" rx="1"/><path d="M4 11v8.5A1.5 1.5 0 0 0 5.5 21h13a1.5 1.5 0 0 0 1.5-1.5V11M12 7.5V21"/><path d="M12 7.5C10.5 3.5 6.5 3.8 7 6.2c.3 1.3 2.6 1.3 5 1.3 2.4 0 4.7 0 5-1.3.5-2.4-3.5-2.7-5 1.3"/>',
  magazin: '<path d="M4 9.5V20h16V9.5"/><path d="M3 9.5 5 4h14l2 5.5c0 1.5-1.3 2.5-2.75 2.5S15.5 11 15.5 9.5c0 1.5-1.4 2.5-2.75 2.5h-1.5C9.9 12 8.5 11 8.5 9.5 8.5 11 7.2 12 5.75 12S3 11 3 9.5Z"/><path d="M10 20v-4.5h4V20"/>',
  carte: '<path d="M4 5.5A1.5 1.5 0 0 1 5.5 4H11v16H5.5A1.5 1.5 0 0 1 4 18.5Z"/><path d="M20 5.5A1.5 1.5 0 0 0 18.5 4H13v16h5.5a1.5 1.5 0 0 0 1.5-1.5Z"/>',
  // categorii
  electronice: '<rect x="4" y="4.5" width="16" height="11" rx="2"/><path d="M2.5 19h19"/><path d="M7.5 12.5 10 10l2 2 4.5-4.5"/><path d="M14 7.5h2.5V10"/>',
  electrocasnice: '<rect x="4.5" y="2.5" width="15" height="19" rx="2.5"/><circle cx="12" cy="13.5" r="4.6"/><path class="f" d="M8.2 14.2a3.9 3.9 0 0 0 7.6 0c-1.3.8-2.5.8-3.8 0s-2.5-.8-3.8 0Z"/><path d="M7.5 6h.01M10.5 6h.01M15 6h2"/>',
  "casa-si-gradina": '<path class="f" d="M5.5 10.5 12 4.8l6.5 5.7v9h-13Z"/><path d="M3.5 11.5 12 4l8.5 7.5"/><path d="M5.5 10v9.5h13V10"/><path d="M10 19.5v-5h4v5"/><path d="M20.5 2.5c-2 0-3.2 1.3-3.2 3 2 0 3.2-1.3 3.2-3Z"/>',
  moda: '<path class="f" d="M9 4 3.5 7l2 4 2.5-1v10h8V10l2.5 1 2-4L15 4a3 3 0 0 1-6 0Z"/><path d="M9 4 3.5 7l2 4 2.5-1v10h8V10l2.5 1 2-4L15 4a3 3 0 0 1-6 0Z"/><path d="M10 15h4"/>',
  auto: '<path class="f" d="M5 15.5v-3l1.6-3.8A1.6 1.6 0 0 1 8.1 7.8h7.8a1.6 1.6 0 0 1 1.5.9l1.6 3.8v3Z"/><path d="M4 15.5v-3l1.7-4.3A2 2 0 0 1 7.6 7h8.8a2 2 0 0 1 1.9 1.2L20 12.5v3"/><path d="M3 15.5h18v2.5H3z"/><path d="M6 13h1.5M16.5 13H18"/><circle cx="7.5" cy="19.5" r="1.4"/><circle cx="16.5" cy="19.5" r="1.4"/>',
  sport: '<circle cx="15.5" cy="4.8" r="1.9"/><path d="m11 21 2-5.5-3-2.5 1.5-4.5 4 1.5 2.5 3.5"/><path d="m10 8.5-3.5 1.5L5 13.5M13 15.5l3.5 5"/><path d="M2.5 16h3M3.5 19h2.5"/>',
  copii: '<circle cx="12" cy="13.5" r="6"/><circle cx="6.5" cy="7.5" r="2.5"/><circle cx="17.5" cy="7.5" r="2.5"/><path d="M10 13h.01M14 13h.01M11 16c.6.5 1.4.5 2 0"/>',
  supermarket: '<path class="f" d="M6.6 7h13.4l-2.2 7.2H8.1Z"/><path d="M3 4h2.5l2.2 10.2h10.1L20 7H6.4"/><circle cx="9.5" cy="19" r="1.5"/><circle cx="17" cy="19" r="1.5"/><path d="M11 10.5h5"/>',
  // subcategorii
  cos: '<path d="M4 9.5h16l-1.4 9a1.5 1.5 0 0 1-1.5 1.3H6.9a1.5 1.5 0 0 1-1.5-1.3Z"/><path d="M8 9.5 10 4.5M16 9.5l-2-5"/>',
  frunza: '<path d="M5 19C4 11 9 5 19 5c0 9-5 14-12 13"/><path d="M5 19 13 11"/>',
  lampa: '<path d="M8.5 4h7L18 12H6Z"/><path d="M12 12v6.5M8.5 20h7"/>',
  "cheie-fixa": '<path d="M20.5 7.3a4.500 4.500 0 0 1-5.800 5.400L7 20.400a2.100 2.100 0 0 1-3-3l7.700-7.700a4.500 4.500 0 0 1 5.400-5.800l-2.900 2.900.7 2.100 2.100.7Z"/>',
  tablou: '<rect x="3.5" y="4.5" width="17" height="15" rx="2"/><circle cx="9" cy="10" r="1.6"/><path d="m4 18 5-5 3.5 3.5 3-3L20 17"/>',
  "casa-inteligenta": '<path d="M3.5 11.5 12 4l8.5 7.5"/><path d="M5.5 10v9.5h13V10"/><path d="M9.2 14.2a4 4 0 0 1 5.6 0M10.8 16.4a1.7 1.7 0 0 1 2.4 0"/>',
  laptop: '<rect x="4.5" y="5" width="15" height="10.5" rx="1.6"/><path d="M2.5 18.5h19"/>',
  telefon: '<rect x="7" y="2.5" width="10" height="19" rx="2.2"/><path d="M11 18.5h2"/>',
  cip: '<rect x="6.5" y="6.5" width="11" height="11" rx="1.5"/><path d="M10 10h4v4h-4zM9 3v3.5M12 3v3.5M15 3v3.5M9 17.5V21M12 17.5V21M15 17.5V21M3 9h3.5M3 12h3.5M3 15h3.5M17.5 9H21M17.5 12H21M17.5 15H21"/>',
  monitor: '<rect x="3" y="4" width="18" height="12" rx="1.6"/><path d="M9 20h6M12 16v4"/>',
  mouse: '<rect x="6.5" y="3" width="11" height="18" rx="5.5"/><path d="M12 3v6.5M6.5 9.5h11"/>',
  wifi: '<path d="M3 9.5a13 13 0 0 1 18 0M6 12.8a8.5 8.5 0 0 1 12 0M9 16a4 4 0 0 1 6 0"/><circle cx="12" cy="19" r=".6"/>',
  imprimanta: '<path d="M7 9V3.5h10V9"/><rect x="3.5" y="9" width="17" height="8" rx="1.8"/><path d="M7 14.5h10v6H7z"/>',
  stecher: '<path d="M9 3v5M15 3v5"/><path d="M6.5 8h11v3.5a5.5 5.5 0 0 1-11 0Z"/><path d="M12 17v4"/>',
  cafea: '<path d="M4.5 9h12v5a5 5 0 0 1-5 5h-2a5 5 0 0 1-5-5Z"/><path d="M16.5 10.5h1.5a2.2 2.2 0 0 1 0 4.4h-1.7M8 3.5c0 1.2 1 1.3 1 2.5M12 3.5c0 1.2 1 1.3 1 2.5"/>',
  frigider: '<rect x="6" y="2.5" width="12" height="19" rx="2"/><path d="M6 10h12M9 6v1.5M9 13v3"/>',
  aspirator: '<path d="M6 4h5l2 9"/><circle cx="14" cy="17.5" r="3"/><path d="M13 13H20l-1.6 4.5"/>',
  "uscator-par": '<path d="M4 8.5a5 3.5 0 0 1 5-3.5h6a5 3.5 0 0 1 0 7H9a5 3.5 0 0 1-5-3.5Z"/><path d="M14.5 12 13 20.5h-3L11 12"/>',
  ventilator: '<circle cx="12" cy="12" r="1.500"/><path d="M12 10.500C11 6 12 3.500 14.500 3.500c1.800 0 2 3-.5 7M13.400 12.800c4 2 4.500 4.800 2.500 6.300-1.400 1-3.600-.8-4.400-5.200M10.700 12.800C6.700 14.800 4.500 12.800 4.800 10.500c.3-1.800 3-1.800 6.400.5"/>',
  fier: '<path d="M3.5 17.5h17a0 0 0 0 0 0 0c0-4.500-3.500-8-8-8h-3.500V15"/><path d="M3.5 17.5V20h17v-2.500M9 7.500h5"/>',
  pantof: '<path d="M3.5 17.5V9l4 1.800c1.300.6 2.500-.5 3-1.800l.5-1.500 4.500 6.500 5 1.500v3Z"/><path d="M3.500 17.500h17"/>',
  geanta: '<rect x="4" y="8" width="16" height="12" rx="2"/><path d="M9 8V6.500A1.500 1.500 0 0 1 10.500 5h3A1.500 1.500 0 0 1 15 6.500V8M4 13h16"/>',
  ceas: '<circle cx="12" cy="12" r="5"/><path d="M12 9.500V12l1.800 1.200M9.500 7 10 3h4l.5 4M9.500 17 10 21h4l.5-4"/>',
  tricou: '<path d="M9 4 3.500 7l2 4 2.500-1v10h8V10l2.500 1 2-4L15 4a3 3 0 0 1-6 0Z"/>',
  cheie: '<circle cx="8" cy="12" r="4"/><path d="M12 12h9M17 12v3M20 12v2"/>',
  "camera-auto": '<rect x="3" y="7" width="18" height="12" rx="2"/><circle cx="12" cy="13" r="3.500"/><path d="M8 7l1.500-2.500h5L16 7"/>',
  ulei: '<path d="M8 21h8M10 21V9l-2-3h6l-2 3v12M17 6l3 2-2 3"/>',
  volan: '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="2.500"/><path d="M3 12h6.500M14.500 12H21M12 14.500V21"/>',
  trotineta: '<path d="M5 19.500h7M17 4l-4.500 15.500M14.500 4H18"/><circle cx="5.500" cy="19.500" r="1.500"/><circle cx="17.500" cy="19.500" r="1.500"/>',
  bicicleta: '<circle cx="6" cy="16.500" r="3.500"/><circle cx="18" cy="16.500" r="3.500"/><path d="M6 16.500 9.500 8H14l4 8.500M9.500 8 12 16.500h-6M14 8l-1-3h3"/>',
  gantera: '<path d="M6 8v8M3.500 10v4M18 8v8M20.500 10v4M6 12h12"/>',
  cort: '<path d="M3 20 12 4l9 16Z"/><path d="M12 4v16M9 20l3-6 3 6"/>',
  jucarii: '<rect x="3.500" y="12" width="7" height="7.500" rx="1"/><rect x="13.500" y="12" width="7" height="7.500" rx="1"/><rect x="8.500" y="4.500" width="7" height="7.500" rx="1"/>',
  scoala: '<path d="M7 7.500A3 3 0 0 1 10 4.500h4a3 3 0 0 1 3 3V20H7Z"/><path d="M7 12h10M10 15.500h4M9.500 4.500V3h5v1.500"/>',
  bebe: '<circle cx="12" cy="9" r="4.500"/><path d="M10.200 8.500h.01M13.800 8.500h.01M10.800 10.800c.7.500 1.700.5 2.400 0M5 21c.5-3.500 3.500-5 7-5s6.500 1.500 7 5"/>',
  picatura: '<path d="M12 3.500c3.500 4 6 7 6 10.500a6 6 0 0 1-12 0C6 10.500 8.500 7.500 12 3.500Z"/>',
  burete: '<rect x="4" y="8" width="16" height="10" rx="2.500"/><path d="M8 8V6M12 8V5.500M16 8V6"/>',
  sticla: '<path d="M10 3h4v3.500l1.500 2.500V20a1 1 0 0 1-1 1h-5a1 1 0 0 1-1-1V9L10 6.500Z"/><path d="M8.500 13h7"/>',
  lab: '<circle cx="6.500" cy="10" r="1.800"/><circle cx="10.500" cy="6" r="1.800"/><circle cx="15.500" cy="6" r="1.800"/><circle cx="19" cy="10" r="1.800"/><path d="M12.500 11c-3 0-5.500 3.500-4 6 1 1.700 2.800 1 4 1s3 .7 4-1c1.500-2.500-1-6-4-6Z"/>',
  // interfata
  cauta: '<circle cx="11" cy="11" r="6.500"/><path d="m16 16 4 4"/>',
  inima: '<path d="M12 20.500s-7.500-4.600-7.500-10.200A4.300 4.300 0 0 1 12 7.500a4.300 4.300 0 0 1 7.500 2.800c0 5.600-7.500 10.200-7.500 10.200Z"/>',
  luna: '<path d="M20 14.500A8.500 8.500 0 0 1 9.500 4a8.500 8.500 0 1 0 10.500 10.500Z"/>',
  soare: '<circle cx="12" cy="12" r="4"/><path d="M12 2.500v2.500M12 19v2.500M2.500 12H5M19 12h2.500M5.300 5.300l1.800 1.800M16.900 16.900l1.800 1.800M5.300 18.700l1.800-1.800M16.900 7.100l1.800-1.800"/>',
  filtre: '<path d="M3.500 7h17M6.500 12h11M10 17h4"/><circle cx="9" cy="7" r="0"/><circle cx="8" cy="17.500" r="1.200"/>',
  sus: '<path d="m6 14.500 6-6 6 6"/>',
  reset: '<path d="M4 12a8 8 0 1 0 2.500-5.800M4 4v4.500h4.500"/>',
  extern: '<path d="M7 17 17 7M9 7h8v8"/>',
  "jos-pret": '<path d="M12 5v14M6 13l6 6 6-6"/>',
  bifa: '<path d="M12 3 4.500 6v5.500c0 4.400 3.200 8.200 7.500 9.500 4.300-1.300 7.500-5.100 7.500-9.500V6L12 3Z"/><path d="m8.700 12.200 2.300 2.300 4.400-4.600"/>',
  x: '<path d="m6 6 12 12M18 6 6 18"/>',
};
// Sprite: toate iconitele intr-un singur fisier (/ic.svg), tinut in cache de browser; paginile folosesc <use> (mult mai putin HTML).
// Umplerile (.f, rect, circle) au stil inline cu variabile CSS (--icf / --icr), ca sa poata fi reglate din stil.css si prin <use>.
const umpleri = (p) => p
  .replace(/<(\w+) class="f"/g, '<$1 style="fill:currentColor;fill-opacity:var(--icf,.26);stroke:none"')
  .replace(/<(rect|circle)(?![^>]*style=)/g, '<$1 style="fill:currentColor;fill-opacity:var(--icr,.14)"');
export const SPRITE = `<svg xmlns="http://www.w3.org/2000/svg">${Object.entries(I).map(([k, p]) => `<symbol id="${k}" viewBox="0 0 24 24">${umpleri(p)}</symbol>`).join("")}</svg>`;
let verSprite = "";
export const seteazaVersiuneSprite = (v) => { verSprite = v; };
const atr = 'viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false"';
export const icoana = (nume, cls = "ic") => `<svg class="${cls}" ${atr}><use href="/ic.svg?v=${verSprite}#${I[nume] ? nume : "cos"}"/></svg>`;
// varianta cu desenul in pagina (pentru ilustratii care incadreaza iconita in alt SVG)
export const icoanaInline = (nume, cls = "ic") => `<svg class="${cls}" ${atr}>${I[nume] ?? I.cos}</svg>`;
export const ICOANE = I;
