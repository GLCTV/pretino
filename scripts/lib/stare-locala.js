// Date locale pentru programul Pretino (tab-urile Acasa si Magazine): starea ultimei citiri a fiecarui magazin
// si rezumatul ultimei actualizari. Se scriu doar in .pretino-local (nu se publica, nu intra in git).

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
