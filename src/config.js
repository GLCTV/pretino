// Configurația proprie Pretino.ro. NU conține chei sau tokenuri (acestea stau în %LOCALAPPDATA%\Pretino\secrete.env).
export const SITE_URL = "https://pretino.ro";
export const SITE_NAME = "Pretino.ro";
export const SITE_TAGLINE = "Oferte actuale din magazinele din România";
// Limita Cloudflare Pages: 20.000 de fisiere pe publicare. Site-ul se opreste la MAX_FISIERE, cu REZERVA_FISIERE pentru fisierele care nu sunt pagini.
export const LIMITA_CLOUDFLARE = 20000, MAX_FISIERE = 19000, REZERVA_FISIERE = 200;
export const CF_PAGES_PROJECT = "pretino"; // proiectul Cloudflare Pages dedicat (nu cel al altui site)
export const GITHUB_REPO = "glctv/pretino";
export const PREVIEW_PORT = 3100;
// Date despre operatorul site-ului, afisate in paginile legale. COMPLETEAZA-LE inainte de publicare (publicarea LIVE se opreste cat timp raman marcaje „[COMPLETEAZĂ”).
export const OPERATOR = {
  nume: "Laur Cristian",    // numele operatorului; se schimba cand exista PFA / firma
  email: "contact@pretino.ro",   // adresa de contact publica (redirectionata prin Cloudflare Email Routing)
  cui: "",     // optional: CUI / CIF, daca ai firma sau PFA
};
