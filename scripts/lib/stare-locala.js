// Date locale pentru programul Pretino (tab-urile Acasa si Magazine): starea ultimei citiri a fiecarui magazin
// si rezumatul ultimei actualizari. Se scriu doar in .pretino-local (nu se publica, nu intra in git).
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname } from "node:path";

const iduri = (lista, magazin) => new Set(lista.filter((o) => !magazin || o.magazin === magazin).map((o) => o.id));

// ok=true: citire reusita (rezultat = ofertele noi ale magazinului); ok=false: eroare (ofertele vechi raman)
export function stareMagazin(stare, id, { ok, eroare = null, precedente = [], rezultat = [], citite = null, la = new Date().toISOString() }) {
  const inainte = iduri(precedente, id), acum = iduri(rezultat, id);
  const anterior = stare[id] ?? {};
  stare[id] = ok
    ? { la, ok: true, oferte: acum.size, citite, adaugate: [...acum].filter((x) => !inainte.has(x)).length, disparute: [...inainte].filter((x) => !acum.has(x)).length, ultimaReusita: la }
    : { la, ok: false, eroare: String(eroare ?? "eroare necunoscuta").slice(0, 300), oferte: acum.size, ultimaReusita: anterior.ultimaReusita ?? null };
  return stare;
}

export function rezumatActualizare(precedente, rezultat, magazin = null, la = new Date().toISOString()) {
  const inainte = iduri(precedente), acum = iduri(rezultat);
  const peMagazin = {};
  for (const o of rezultat) peMagazin[o.magazin] = (peMagazin[o.magazin] ?? 0) + 1;
  return { la, magazin, total: acum.size, noi: [...acum].filter((x) => !inainte.has(x)).length, disparute: [...inainte].filter((x) => !acum.has(x)).length, peMagazin };
}

// PC Garage (sursa „campanii”): un produs care lipseste dintr-o singura citire (filtrul „Cu discount” se schimba des, iar o citire poate fi partiala)
// ramane pana la urmatoarea citire si dispare doar daca lipseste la DOUA citiri la rand. Un produs citit, dar fara reducere reala, dispare imediat.
// Se numara citirile (data „scan” a datelor citite), nu rularile actualizarii. Starea: .pretino-local/campanii-lipsa.json
export function pastreazaLaPrimaLipsa(pastrate, citite, bune, scan, fis = ".pretino-local/campanii-lipsa.json") {
  let lipsa = {};
  try { lipsa = JSON.parse(readFileSync(fis, "utf8")); } catch {}
  const vazute = new Set(citite.map((o) => o.id)), inCatalog = new Set(bune.map((o) => o.id));
  const nou = {}, pastreaza = [];
  for (const o of pastrate) {
    if (inCatalog.has(o.id) || vazute.has(o.id)) continue;
    const l = lipsa[o.id];
    const n = !l ? 1 : l.scan === scan ? l.n : l.n + 1;
    if (n < 2) { nou[o.id] = { scan, n }; pastreaza.push(o); }
  }
  try { mkdirSync(dirname(fis), { recursive: true }); writeFileSync(fis, JSON.stringify(nou) + "\n"); } catch {}
  return pastreaza;
}
