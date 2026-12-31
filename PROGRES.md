# Pretino – progres (2026-11-02)

## Implementat și verificat (în mediul cloud, `bun scripts/test.js` → toate testele trec)
- Schelet independent: config proprie, date (categorii, magazine inactive, catalog gol, istoric, demo), generator static (home, categorii, magazine, sitemap, robots, 404, version.json), server preview pe portul 3100.
- Motor de actualizare (cadru cu adaptori per magazin, eroare izolată per magazin, istoric prețuri doar la schimbare).
- Publicare manuală `publica.js --live` (verificări main/curat/sincronizat, backup branch, wrangler, verificare online); workflow doar `workflow_dispatch`.
- Program Pretino (WPF) v1.0: preview, actualizare, teste, PUBLICĂ LIVE cu confirmare. **Sintaxa PowerShell nu a putut fi testată în cloud** – de verificat la prima rulare pe PC.
- Documentație: CLAUDE.md, README.md, acest fișier.

## Neverificat / lipsește
- Repo GitHub `glctv/pretino`: de creat (gol, privat) – fără el nu pot face push.
- Proiect Cloudflare Pages `pretino` + domeniul pretino.ro + token dedicat: de creat/atașat.
- Local pe PC: fără shell pe PC în această sesiune; fișierele sunt scrise în `E:\Claude\Pretino`. Nu s-au rulat git/bun/PowerShell pe PC.
- Adaptori magazine (eMAG, Altex, PC Garage…), conturi/feed-uri de afiliere, imagini produse.
- Copii de siguranță automate ale datelor (acum: ramuri `backup/*` la publicare).

## 2026-11-02 (seara) – program v1.5: surse de oferte
- Implementat și verificat cu fișiere de probă (`tests/fixtures`, fără rețea): adaptor Profitshare (feed CSV), adaptor 2Performant (feed CSV, Quicklink din cod afiliat + `unique` în `data/magazine.json`), filtrul „reducere reală” (≥5%, preț vechi > preț nou, în stoc, cu categorie), motorul pe surse cu izolarea erorilor și păstrarea ofertelor vechi.
- Magazine active: eMAG, ITGalaxy, Vexio, PCMadd, CITGrup, Dwyn, Techstar (Profitshare), evoMAG (2Performant). PC Garage: inactiv, fără adaptor (nu are feed; necesită citire din site, cu verificare anti-bot) – de făcut.
- LIPSEȘTE de la Laur: feed-urile și codurile PROPRII Pretino în `%LOCALAPPDATA%\Pretino\secrete.env` (`PRETINO_PROFITSHARE_FEEDS`, `PRETINO_TWOPERF_FEEDS`, `PRETINO_TWOPERF_AFF_CODE`) + `unique` evoMAG în `data/magazine.json`. Nu se refolosesc cele de la ConfigurațiePC.
- Neverificat pe date reale (formatul real al coloanelor din feed-uri poate cere ajustări).

## 2026-11-02 – feed-uri reale (v1.6–v1.12)
- Verificat pe date reale: Profitshare (ITGalaxy, Techstar, Vexio, Dwyn, PCMadd, CITGrup) și evoMAG (2Performant, link afiliat per produs din coloana `aff_code`) → 2001 oferte cu reducere reală. Categoriile sunt mapate după listele reale din feed-uri; produsele refurbished/second hand sunt excluse.
- eMAG: advertiserul NU oferă feed de produse (confirmat în Profitshare). PC Garage: nu e în Profitshare; are validare anti-bot Cloudflare.

## 2026-11-02 – program v1.13: modul „Campanii și oferte”
- Cod: `scripts/campanii.js` (orchestrator + CLI), `scripts/campanii/{emag,pcgarage,generic}.js`, `scripts/lib/{dom,http,istoric-campanii}.js`, teste în `scripts/test-campanii.js` (fișiere de probă în `tests/fixtures`, fetch simulat, fără rețea).
- Date locale (gitignored, nu se publică): `data/campanii-surse.json` (creat din `data/campanii-surse.default.json`), `data/campanii.json`, `data/produse-campanii.json`, `data/istoric-campanii.json`; progres `logs/campanii-progres.json`; raport `rapoarte/ultimul-raport-campanii.txt`; stare rulare `.pretino-local/campanii-rulare.json`; backup înainte de aplicare `.pretino-local/backup-campanii/` (ultimele 5).
- Interfață (program): selectare eMAG/PC Garage, lista surselor (adaugă/editează/activează/dezactivează/șterge URL), „Caută campanii”, „Actualizează campanii și oferte”, „Oprește” (salvează progresul), „Reia”, progres + contoare, lista campaniilor cu detalii și deschiderea paginii oficiale, raport final. Rulează în fundal.
- eMAG: structura cardurilor verificată în Chrome (nov. 2026): `.card-item` cu `data-offer-id/-product-id/-name/-url`, preț `.product-new-price`, preț afișat tăiat `<s>` în `.rrp-lp30d-content` (eticheta exactă neverificată – NU e tratat ca „cel mai mic preț din 30 zile”), reducere `.badge-discount`, paginare `/pN/c`. Vânzătorul (eMAG vs Marketplace) nu apare pe cardurile din liste → „Necunoscut”.
- PC Garage: validarea anti-bot (Cloudflare Turnstile, `/validare-acces/`) NU se completează și NU se ocolește → sursa e raportată „blocată”; structura paginilor neanalizată (doar date structurate JSON-LD/microdata); reîncercare sau introducere manuală.
- NEVERIFICAT: citirea HTTP simplă de pe PC pe emag.ro (eMAG poate bloca cererile fără browser → apare „blocat”; fără browser automat implementat); sintaxa PowerShell a noului panel (netestată în cloud); sursele descoperite automat.
- Nu publică nimic pe site; aprobarea de publicare și eligibilitatea pentru afiliere sunt câmpuri separate (implicit „fals”/„necunoscut”).

## 2026-11-02 – program v1.14: verificare anti-bot completata de Laur
- Când eMAG/PC Garage cer verificare anti-bot, modulul Campanii trece pe un browser vizibil (Chrome sau Edge, profil dedicat Pretino în `.pretino-local\browser-profil`, port local 127.0.0.1), programul sună și afișează un mesaj, Laur completează verificarea în fereastra de browser, iar citirea continuă singură. Programul NU rezolvă și NU ocolește verificarea. Dacă nu e completată în 10 minute → sursa e „blocată” (date păstrate, campanie „neverificată”). Opțiune CLI: `--browser auto|da|nu` (implicit `auto` = doar la blocare).
- Verificat: teste cu browser simulat + test manual cu Chromium real în cloud (pagină de validare care se deblochează după câteva secunde). NEVERIFICAT: Chrome/Edge de pe PC și verificarea reală Cloudflare Turnstile de la PC Garage; sintaxa PowerShell a mesajului de notificare.

## 2026-11-02 – program v1.15: cititor PC Garage
- Verificat în Chrome (nov. 2026) pe `/extra-reduceri-*/` și `/notebook-laptop/`: carduri `.product_box` (două variante: listă de campanie `bf_*` și listă de categorie), preț vechi `.bfp_old`/`.aq_prod_p_old`/`.pbe-price-old`, paginare `/paginaN/`. Prima rulare pe PC: 11 pagini de campanii descoperite prin browserul vizibil.
- Pagini citite fără listă de produse (home, regulamente) sunt raportate ca „informative”, nu ca eroare; pagina goală/neînțeleasă rămâne eroare. Entități HTML decodate în titluri; titlul paginii are prioritate pentru sursele descoperite.

## 2026-11-02 – program v1.16
- eMAG răspunde la cereri HTTP simple cu 511 (verificare anti-bot) → acum e tratat ca blocare și modulul trece pe browserul vizibil (ca la PC Garage), în loc de eroare simplă.

## 2026-11-02 – program v1.17: PC Garage – prețuri vechi, reduceri, pagini „desigilate”
- Verificat în Chrome: pe paginile „desigilate” titlul e în `.bf_ptitle a` (înainte nu se recunoșteau), cu preț vechi `.bfp_old` și reducere în RON `.bf_pdiscount`; pe `/extra-reduceri-*/` reducerea e „X% reducere în cos” (`.bf_bonus_text`, păstrată exact, fără preț vechi); paginile de categorie (ex. `/notebook-laptop/`) nu afișează preț vechi, doar etichete (ex. „Cumpără acum la preț de Black Friday”), salvate în `etichete`. Câmp nou `conditie: "desigilat"`.

## 2026-11-02 – program v1.18: browser vizibil mai robust
- Raportat: la eMAG (HTTP 511) fereastra de browser se deschidea goală. Fereastra se maximizează și e adusă în față; în browser, conținutul real (pagină mare, fără marcaje de verificare) are prioritate față de statusul 511; după ~16 s de pagină goală se încarcă o dată pagina principală a magazinului; jurnalul afișează la fiecare ~10 s starea paginii (URL, status, lungime, titlu). NEREZOLVAT dacă eMAG afișează ceva ce trebuie făcut manual – de verificat pe PC.

## 2026-11-02 – program v1.19: pornirea browserului (fereastra goală `about:blank`)
- Cauză probabilă: o instanță Chrome rămasă din rularea anterioară (același profil Pretino) „fuzionează” cu cea nouă, care nu mai pornește cu depanare → fereastră goală și „browserul nu a pornit”. Acum: înainte de pornire se închid instanțele rămase pe profilul `.pretino-local\\browser-profil` și se șterg fișierele de blocare; port de depanare ales automat (fișierul `DevToolsActivePort`); se încearcă pe rând Chrome apoi Edge; la eșec, mesajul spune motivul (cod de ieșire / nu răspunde). La final browserul și procesele lui se închid.

## 2026-11-02 – program v1.20: eMAG prin browser
- Prima rulare eMAG reușită prin browserul vizibil: 8 campanii, 899 produse (din /resigilate; limita de 15 pagini/sursă a rămas „neverificat”). Paginile /nav/deals, /genius-deals, /guide/black-friday, /genius, /lps/* au apărut fără listă de produse (conținut încărcat cu JavaScript după încărcarea paginii) → acum browserul derulează pagina și așteaptă stabilizarea conținutului înainte de citire.

## v1.21
- Paginile eMAG fara lista de produse: se salveaza un esantion (rapoarte/esantioane-pagini/) pentru diagnostic; dupa derulare tot nu apar produse.

## v1.22
- Resigilate/desigilate/refurbished excluse complet (eMAG + PC Garage): surse scoase, produse si campanii vechi curatate la urmatoarea actualizare.

## v1.23
- eMAG: 13 surse implicite IT sortate dupa reducere (/categorie/sort-discountdesc/c, max 6 pagini fiecare, verificate in Chrome); surse implicite noi se adauga o singura data in configul existent. Paginile de prezentare (nav/deals, genius etc.) sunt doar informative.

## v1.24 – eMAG si PC Garage in catalog
- Sursa noua scripts/surse/campanii.js: citeste data/produse-campanii.json (modulul Campanii) si le duce in catalogul Pretino la „Actualizeaza oferte”. Doar produse cu pret de referinta afisat > pret (min 5%, max 60%), in stoc (PC Garage: stoc necunoscut acceptat daca nu e marcat epuizat), verificate in ultimele 3 zile, fara resigilate.
- Oferta are referintaMagazin=true: cardul spune „reducere afisata de magazin” (nu istoricul Pretino, nu „cel mai mic pret din 30 zile”). Link-uri oficiale, fara afiliere pentru eMAG/PC Garage pana exista un mecanism configurat.
- magazine.json: emag si pcgarage -> sursa „campanii”, active.

## v1.25
- Limita de reducere afisata pentru eMAG/PC Garage coborata la 60% (preturi de referinta nesigure, ex. mouse 192 RON cu referinta 1230 RON).

## v1.26 – categorii eMAG non-IT
- +33 surse eMAG (electrocasnice, casa si gradina, sport, copii, auto, moda, supermarket), sortate dupa reducere, max 4 pagini; fiecare sursa are categoriePretino, copiata pe campanie si folosita la catalog.
- Afiliere eMAG: contul Profitshare are doar website-ul „Configuratie PC"; pretino.ro trebuie adaugat de Laur ca website (si aprobat la programul eMAG), apoi „Genereaza script link automat" (app.profitshare.ro/automate-links) -> fragmentul se pune in site. De facut dupa ce exista.

## v1.27
- Validare website pretino.ro la Profitshare: tag meta profitshareid in antetul tuturor paginilor (scripts/build.js). Dupa PUBLICA LIVE: „valideaza website” in Profitshare; apoi script link automat pentru eMAG.

## v1.28
- Catalog real (3867 oferte) comis pe main; testul de independenta nu mai scaneaza catalogul generat dupa codul de afiliat (apare legitim in linkurile evoMAG), dar verifica ca nu contine nimic ConfiguratiePC.

## v1.29
- PUBLICA LIVE: daca singurele modificari necomise sunt catalogul generat (data/oferte.json, istoric-preturi.json), le comite si le urca pe main inainte de publicare.

## v1.30 – pagini legale
- Pagini noi: /despre/, /contact/, /confidentialitate/, /cookies/, /termeni/ (scripts/lib/legal.js, sablon RO), legate din subsolul tuturor paginilor.
- Operatorul se completeaza in src/config.js (OPERATOR: nume, email, cui optional). PUBLICA LIVE se opreste cat timp raman marcaje „[COMPLETEAZĂ”.
- De facut: cand se adauga scriptul Profitshare (dupa aprobare), verificat daca seteaza cookie-uri la incarcare -> bannerul de consimtamant + actualizat /cookies/.

- Email contact: contact@pretino.ro (Cloudflare Email Routing -> Gmail), pus in src/config.js. Mai lipseste OPERATOR.nume. Etapa 2 (trimitere din contact@) neinceputa.

## v1.31
- OPERATOR completat (Laur Cristian, contact@pretino.ro): paginile legale nu mai au marcaje, publicarea nu mai e blocata.

## v1.32 – panou de control (email + stare site)
- panou/: Worker Cloudflare propriu (primire contact@ -> D1 + copie Gmail, trimitere Resend, stare site, Cloudflare Access verificat in Worker). scripts/panou-deploy.js (pornit manual de Laur). Build emite dist/status.json. Teste: scripts/test-panou.js; Worker verificat local cu D1 simulat (postal-mime nu s-a putut instala in cloud, folosit stub).
- De facut de Laur: pasii din panou/README.md (Resend, deploy, Access, regula Email Routing -> Worker). Neverificat pe Cloudflare real: postal-mime ^2.4, deploy cu domeniu custom, Access.

## v1.33 – panou cu parola
- Panoul se deschide cu parola (PANOU_KEY, secret Cloudflare setat de Laur cu `--parola`), fara Zero Trust. Limitare incercari per IP, Cc/Bcc, retentie 6 luni, Reincarca/Iesi. Cloudflare Access ramane optional. Teste actualizate.

## v1.34
- panou-deploy: optiunea --login (ignora tokenul din secrete.env, foloseste wrangler login).

## v1.35 – eMAG scos
- Scos eMAG din catalog (1851 oferte), surse de campanii, magazine.json, cod de citire, program si teste. Raman PC Garage si retelele (Profitshare/2Performant). Local pe PC: data/campanii-surse.json, campanii.json si produse-campanii.json se curata singure la urmatoarea rulare a campaniilor.

## v1.36 – script Profitshare linkuri automate
- Scriptul Profitshare (linkuri automate, pretino.ro aprobat) pus in <head> pe toate paginile (nu in preview DEMO). Textele de confidentialitate/cookies il mentioneaza. Neverificat: ce cookie-uri seteaza efectiv; daca e nevoie de banner de consimtamant se adauga separat.

## v1.37
- Script Profitshare regenerat cu eMAG exclus din lista de advertiseri (v=1793640493).

## v1.38 – logo + cautare
- Logo nou (B „P care scade”, bicolor teal + portocaliu/chihlimbar), favicon/iconite/manifest, ghid in docs/logo/GHID-LOGO.md.
- Casuta de cautare in header (logo stanga), sugestii si pagina /cauta/ (noindex), index client-side dist/cauta-index.json (~600 KB, incarcat la focus). Testata local in browser. Neverificat: aspect pe telefoane reale.

## v1.39 – pagina mai larga
- Latimea maxima a continutului 1100 -> 1720 px, padding lateral fluid (12-32 px): pe monitoare mari apar 6 coloane de oferte.

## v1.40 – poze produse
- Pozele din feed-uri (campul imagine, 2016/2016 oferte) afisate pe carduri si in rezultatele cautarii: hotlink de pe serverele magazinelor, incarcare lenesa, fallback = fara poza daca nu se incarca. Neverificat: daca CDN-urile magazinelor permit hotlink (in sandbox nu am acces la ele; layout testat cu poze de proba). Confidentialitate actualizata.

## v1.41 – cache
- stil.css si cauta.js au ?v=<hash> in URL: dupa publicare, browserele nu mai folosesc stilul vechi din cache (se vedea pagina ingusta / poze scapate din card dupa v1.40).

## v1.42 – doar oferte cu preț redus
- Site-ul afișează doar oferte cu preț vechi > preț nou (filtru în build). Fără etichete PRP. Include cache-busting (v1.41).

## v1.43 – cupon PC Garage
- Cupon GVYDBDQ9 (1%) pe cardurile PC Garage (site + cautare), buton Copiaza, mentiune in subsol. Cuponul e cod de cont (nu secret), scos din lista interzisa din test.js.

## v1.44 – categorii PC Garage
- Descoperire automata a categoriilor din meniul PC Garage (ul.top_menu, ~290), separat de limita campaniilor (max 400). Listele de categorie au pret vechi taiat (verificat in Chrome pe /notebook-laptop/: 9 din 20 cu pret vechi). Nu s-a rulat inca pe PC.

## v1.45 – fix descoperire categorii
- In HTML-ul brut meniul PC Garage e ul id="top_menu" (clasa se adauga din JS); selectorul foloseste acum [id=top_menu] (parserul propriu nu suporta #id). Verificat in Chrome: HTML brut are top_menu, linkuri absolute.

## v1.46 – doar produse cu discount din categorii PC Garage
- Categoriile din meniu se citesc prin filtrul /<cat>/filtre/discount/ (verificat in Chrome: toate cardurile au pret vechi), max 30 pagini/categorie. Pretul vechi (.pbe-price-old) e in .pb-extra, frate al .product_box in .product_box_container: parseListare citeste acum containerul. Nu s-a rulat inca pe PC. De verificat: paginarea /pagina2/ pe filtre/discount si categoriile fara discount (pot da 404/gol).

## v1.47 – fix profil browser
- Edge nu putea crea .pretino-local\browser-profil (cale relativa); acum calea e absoluta (resolve) in lib/browser.js.

## v1.48 – ritm browser PC Garage
- In modul browser: pauza minima 3 s intre pagini (daca nu e fortata din test), flaguri contra incetinirii filelor in fundal. Profil propriu .pretino-local/browser-profil (nu se foloseste nimic din alt proiect). Cloudflare: verificarea nu se ocoleste; programul asteapta rezolvarea manuala.

## v1.49 – buton verificare manuala
- Buton „Deschide Chrome pentru verificare” (scripts/deschide-browser.js): Chrome normal, fara depanare automata, cu profilul Pretino; treci verificarea Cloudflare, inchizi fereastra, apoi rulezi campaniile. Nu garanteaza ca Cloudflare accepta; de verificat pe PC.

## v1.50 – atasare la Chrome verificat manual
- Butonul „Deschide Chrome pentru verificare” porneste Chrome cu port local fix 9333; campaniile se ataseaza la el (daca e deschis) in loc sa porneasca alt browser. Utilizatorul NU inchide fereastra. Fara fereastra deschisa, comportamentul vechi. Nu garanteaza ca Cloudflare accepta; de verificat pe PC.

## v1.51 – limita 10 pagini
- Categoriile PC Garage (filtrul Cu discount): maximum 10 pagini pe categorie (era 30).

## v1.52 – design nou (referinta Pretino.ro, tema inchisa + luminoasa)
- Site regenerat dupa designul de referinta: antet cu logo/cautare/favorite/tema, categorii cu iconite, subcategorii, filtre (Magazine, Pret, Reducere, Reseteaza), sortare, grila de 4 produse, carduri cu reducere/economie/„Vezi oferta”.
- Clasificare noua pe titlu (`scripts/lib/clasificare.js`), iconite proprii (`scripts/lib/iconite.js`), stil `src/stil.css`, font Montserrat local (OFL).
- Doar date reale (oferte cu pret redus); linkurile de afiliere pastrate (`sponsored nofollow noopener`). Responsive: telefon 2 produse/rand, filtre in panou; fara scroll orizontal 390–1920 px.
- STATUS: local, asteptam OK de la Laur inainte de main. Neverificat: imagini produse (in cloud nu exista), tema luminoasa pe toate paginile.

## v1.53 – numarul live PC Garage
- Cu numarul live cunoscut, limita de 10 pagini nu se mai aplica: se citesc exact N produse (plasa de siguranta 100 pagini); fara numar ramane limita de 10.
- Doar produsele cu insigna DISCOUNT (.pbe-type); categoriile se citesc mereu pe /<cat>/filtre/discount/ (surse nefiltrate din config se rescriu); numarul live doar pe adresa filtrata; pagina fara DISCOUNT opreste paginarea.
- Corectie paginare: adresele reale sunt /<cat>/paginaN/filtre/discount/ (inainte se oprea dupa pagina 2). Test adaugat.
- Doar categoriile PC Garage (meniu + „Cu discount”): linkurile de campanie nu se mai descopera, iar sursele de campanie descoperite anterior se scot la incarcare. Black Friday ca sursa fixa: renuntat.
- La listele de categorie PC Garage se citeste numarul afisat de magazin (`.products-count`, ex. „18 produse”). Se iau exact atatea produse de sus in jos; cand totalul e atins nu se mai deschide pagina urmatoare (nici pagina goala de la final). Limita de 10 pagini ramane. Test adaugat.

## v1.55 – evoMAG: doar reduceri reale (max 45%)
- `data/magazine.json`: evomag are `reducereMaxProcent: 45`; la generarea site-ului (`build.js`) ofertele evoMAG cu reducere mai mare nu se afiseaza (catalogul ramane neschimbat). evoMAG: 563 → 486 oferte. Verificare prin istoric de pret: de adaugat dupa ~30 de zile de date.
- STATUS: local, asteptam OK de la Laur inainte de main.

## v1.56 – data actualizarii pe site
- `Actualizeaza oferte` scrie `data/actualizat.json`; site-ul arata sub titlu „Preturi actualizate: <data, ora>” + avertisment ca pretul final se verifica la magazin, pe toate paginile cu lista de oferte. Fara fisier (prima data) se arata doar ziua din istoric. `publica.js` comite si `actualizat.json` odata cu catalogul.
- STATUS: local, asteptam OK de la Laur inainte de main (impreuna cu v1.55).

## v1.57 – SEO (10 etape)
- Pagini proprii pentru subcategorii (`/categorie/<cat>/<sub>/`, ≥15 oferte), paginare HTML reala (`/pagina-N/`, 48/pagina, canonical propriu, linkuri `<a>`), 404 peste limita; JS nu mai re-randeaza lista la incarcare (cauta-index.json se cere doar la interactiune); „Arata mai multe” continua exact dupa pagina curenta; `?sub=` vechi redirectat in browser spre ruta noua.
- Titluri/descrieri/H1/intro dupa intentie (`src/seo.js`), homepage: „Oferte si reduceri online din Romania | Pretino”. Breadcrumb cu linkuri, magazine legate din carduri + subsol, material „Cum interpretam reducerile”.
- Data verificarii per sursa (`data/actualizat.json`), politica date vechi (7 zile), duplicate certe, marcaj resigilat/refurbished, cupon cu precizarea ca pretul afisat nu il include.
- JSON-LD: WebSite + Organization (acasa), BreadcrumbList (pagini cu ierarhie). Fara Product/Offer.
- `public/_headers` (noindex pe *.pages.dev, cache fonturi/css/js/index). Teste: `scripts/test-seo.js`. Strategie si verificari pentru contul tau: `docs/seo.md`.
- STATUS: pe ramura `seo-v1`, asteptam OK de la Laur inainte de main.

## v1.58 – Statistici in panou (panou.pretino.ro)
- Tab nou „Statistici”: vizite, vizitatori, pagini, timp mediu / vizita si / pagina, pe zile, top pagini, surse de trafic, click-uri spre magazine (pe magazin), dispozitive, vizitatori activi acum. Perioade: azi / 7 / 30 / 90 zile.
- Masurare proprie, anonima: `public/cauta.js` trimite la `/_s/c` (rute Worker pe pretino.ro si www.pretino.ro) pagina, domeniul sursei, secundele cu pagina vizibila si magazinul la click. Fara cookie-uri, fara stocare in browser, fara IP; vizitator = cod zilnic ireversibil. Excluse: roboti, Do Not Track/GPC, previzualizare/DEMO, dispozitive cu `?fara-statistici=1`.
- `panou/src/stat.js`, `panou/schema.sql` (tabele `vizite`, `clickuri`), `panou/wrangler.sablon.jsonc` (rute), pagini legale (confidentialitate, cookies) actualizate. Teste cu SQLite real in `scripts/test-panou.js`.
- DE FACUT de Laur dupa OK + main: `bun scripts/panou-deploy.js --deploy` (creeaza tabelele si rutele), apoi PUBLICA LIVE. Pana la ambele, statisticile raman goale. Vizitele tale: deschide o data pretino.ro/?fara-statistici=1 pe fiecare dispozitiv.
- STATUS: pe ramura `statistici-panou`, asteptam OK de la Laur inainte de main.

## v1.59 – accesibilitate
- Select-ul „Sortează” are nume accesibil (aria-label; eticheta e ascunsa pe telefon). Chip-urile de subcategorie sunt linkuri: aria-pressed scos (nepermis pe <a>), ramane aria-current. Raportat de PageSpeed (Accesibilitate 86–91).
- STATUS: pe ramura `accesibilitate-v1`, asteptam OK de la Laur inainte de main.

## v1.60 – verificare Bing Webmaster
- `public/BingSiteAuth.xml` copiat in radacina site-ului (Bing Webmaster Tools). STATUS: pe ramura `bing-verificare`, asteptam OK de la Laur.

## v1.61 – tab „SEO si motoare de cautare” in program
- Tab nou (langa „Campanii si oferte”): „Fa tot”, „Verifica site-ul live” (sitemap, robots, 200 pe toate paginile din sitemap, noindex, canonical, 404 real, fisiere de verificare Bing/IndexNow), „Trimite paginile noi la Bing (IndexNow)” (doar pagini noi/modificate, hash local in `.pretino-local/seo-hash.json`), „Masoara viteza” (PageSpeed Insights mobil, optional `PAGESPEED_API_KEY` in secrete.env). Butoane care deschid Search Console (Sitemaps, Inspectare URL, Performanta), Rich Results Test, Bing Webmaster, PageSpeed.
- Backend: `scripts/seo-motoare.js`, config `data/seo-motoare.json`, cheie IndexNow publica `public/<cheie>.txt`. Teste: `scripts/test-seo-motoare.js`.
- Google: fara trimitere automata (ar cere OAuth Search Console; ping-ul de sitemap a fost desfiintat). Neverificat: aspectul tab-ului in WPF (nu se poate rula in cloud), trimiterea reala IndexNow (dupa PUBLICA LIVE).
- STATUS: pe ramura `tab-seo`, asteptam OK de la Laur inainte de main.

## v1.62 – interfata program noua
- Culori cu sens (legenda in program): verde = citeste/verifica, albastru = local, portocaliu = atentie/opreste, rosu = public pe site sau sterge, gri = deschide pagina. Bara de stare isi schimba culoarea (verde gata, albastru ruleaza, portocaliu te asteapta, rosu eroare).
- Programul are 3 taburi: „1. Site” (pasi numerotati: actualizeaza oferte, previzualizare, teste, PUBLICA LIVE, cu explicatie langa fiecare), „2. Campanii PC Garage”, „3. SEO Google si Bing”. Jurnal comun jos. Logica butoanelor neschimbata (aceleasi nume de control).
- Plasa de siguranta: daca interfata nu se incarca, se face git pull si se arata mesajul de eroare.
- Neverificat: aspectul in WPF real (nu se poate rula in cloud); XAML validat ca XML si toate numele de control verificate.
- STATUS: pe ramura `gui-nou`.

## v1.63 – IndexNow: verificare cheie + PageSpeed cu reincercari
- Raportat de Laur (captura): fisierul cheie IndexNow dadea 404 pe site-ul publicat inainte de v1.61, iar trimiterea se marca totusi reusita. Acum nu se trimite nimic (si starea nu se salveaza) cat timp cheia nu se deschide pe site; starea veche se ignora, deci paginile se retrimit dupa publicare.
- PageSpeed: la limita Google (429) reincearca de 3 ori la 30 s; accepta `PAGESPEED_API_KEY` din secrete.env.
- STATUS: pe ramura `seo-indexnow-fix`.

## v1.64 – buton Opreste in tab-ul SEO
- Buton portocaliu „Opreste” (activ doar cat ruleaza o actiune) opreste procesul pornit din program; bara de stare arata „Oprit de tine.”. Doar program, fara schimbari pe site.
- STATUS: pe ramura `seo-oprire`.

## Continut SEO + filtru (ramura `seo-continut`, fara schimbari de program)
- Ghiduri originale (`/ghiduri/`, 5 ghiduri: reducere reala, laptop, monitor, mouse/tastatura gaming, resigilate/refurbished) cu Article + BreadcrumbList; „oferte relevante” luate live din catalog. Text in `scripts/lib/continut.js`.
- Top economii (`/top-oferte/<cat>/[<sub>/]`): ordonat dupa economia in lei (alt criteriu decat lista implicita, dupa procent), min. 8 oferte (subcategorii: 15), max. 24 afisate, statistici calculate.
- Branduri (`/brand/<marca>/`, `/branduri/`): marci recunoscute dupa titlu (primele 4 cuvinte, fara accesorii), doar cu minimum 15 oferte; filtre complete ca la categorii (mod „brand” in cauta.js, camp `b` in cauta-index.json).
- Text alternativ pe imaginile produselor (titlul produsului), in HTML si in cauta.js.
- Plus: filtru „Doar produse noi” (ascunde resigilate/refurbished), parametru `?nou=1`.
- Legaturi interne: blocul „Descopera” pe homepage si categorii, subsol (Ghiduri, Top economii, Branduri). Teste noi in `scripts/test-seo.js` (sectiunea 10). Verificat in Chrome (desktop 1366 si telefon 390): fara scroll orizontal, fara erori JS.
- Neverificat: imaginile produselor (hotlink, nu se incarca in cloud), titluri/descrieri pe Google (Search Console).
- STATUS: pe ramura `seo-continut`, asteptam OK de la Laur inainte de main.

## Butoane „Descopera” (ramura `butoane-descopera`, doar site)
- Legaturile din blocul „Descopera” (home/categorii) si din randul de legaturi al topurilor/ghidurilor sunt acum butoane pill in stilul site-ului (tema inchisa + luminoasa), cu hover, focus vizibil si buton principal cu sageata (Toate ghidurile / Toate brandurile / Vezi toate ofertele). Verificat desktop 1366 si telefon 390.
- STATUS: asteptam OK de la Laur inainte de main.

## Culori de accent (ramura `butoane-descopera`, impreuna cu butoanele pill; doar site)
- Culoare de accent pe categorie (`--c`, doua tonuri: tema inchisa/luminoasa): iconitele din meniu colorate, categoria activa evidentiata, linie sub meniu, chip-ul activ, butoanele principale si breadcrumb in culoarea categoriei (`data-cat` pe body si pe linkurile din meniu).
- Insigna de reducere pe trepte: sub 30% galben, 30-49% portocaliu, 50%+ rosu (in HTML si in cauta.js).
- „Economisesti” in auriu cald (ambele teme). Butoanele „Vezi oferta” raman teal.
- Butoanele pill trec pe mai multe randuri daca textul e lung (fara scroll orizontal 390 px).
- STATUS: asteptam OK de la Laur inainte de main.

## Ghiduri bogate (branch ghiduri-bogate, doar site, fara schimbare de versiune program)
- Ghidurile au: ilustratie in hero, „Pe scurt” (verdict), casete Sfat/Atentie, tabele comparative accesibile, cuprins (sticky pe desktop), timp de citit, oferte reale din catalog in text si la final, calculator „reducere reala” (ghidul despre reduceri), checklist bifabil (salvat local), FAQ cu schema FAQPage, ghiduri similare ca carduri colorate pe categorie.
- Continut in `scripts/lib/continut.js` (`GHID_EXTRA`), randare in `scripts/build.js`, interactivitate `public/ghid.js`, stiluri in `src/stil.css`; teste in `scripts/test-seo.js`.

## UX total (branch ux-total, doar site, fara schimbare de versiune program)
Facut: linie de actualizare compacta (detalii la cerere); „Descopera” pliabil pe mobil; indicii de derulare + categoria activa vizibila; relevanta la cautare (inceput de cuvant primul) si sugestii in aceeasi ordine; stari goale utile (favorite, cautare cu „incearca: …”, filtre); tinte tactile >= 32-40px; etichete de sortare scurte; filtre active (stergere cu un click) + contor pe „Filtre” + „Vezi N oferte” in panou; specificatii literale din titlu pe cardurile electronice; magazin ca insigna; buton „Vezi la <magazin>”; comparare pana la 3 favorite; alerta de pret locala (pret la salvare + semnal verde pe inima la scaderi, fara server); „Inapoi sus”; tema respecta setarea sistemului; 404 cu categorii.
Nefacut (intentionat): istoric/grafic de pret (datele din data/istoric-preturi.json nu sunt fiabile: acelasi an-luna-zi, cheile amestecate); „valabil pana…” (nu exista data in catalog).

## Grafica (branch grafica, doar site)
Open Graph + Twitter Card cu imagine proprie `public/og.png` (sursa: `docs/og-sursa.html`); fundal cu lumina de accent in culoarea categoriei; tipografie (balance, tabular-nums); carduri cu hover, poza cu fundal curat, insigne cu gradient, butoane cu umbra; hero cu statistici reale pe prima pagina (oferte, magazine, cea mai mare reducere); ilustratie hero redesenata (carduri suprapuse + insigna %) in culoarea categoriei; poza lipsa tintita pe categorie; subsol cu marca si linie de accent; selectie, focus si scrollbar in tema.

## Scene ilustrate pe categorii si subcategorii (branch grafica-scene, doar site)
`scripts/lib/ilustratii.js`: 8 scene de categorie (laptop+telefon+chip, frigider+masina de spalat, casa+copac, rochie+geanta+pantof, masina, gantera+mingi, ursulet+cuburi, cos de cumparaturi) si 39 de scene de subcategorie compuse din ~55 de obiecte desenate de noi (laptop, router, imprimanta, aspirator, bicicleta, cort etc.). Culoare = accentul categoriei (--c), tema inchisa/deschisa. Apar doar pe paginile care exista (subcategoriile cu destule oferte). Fara imagini externe.

## Upgrade grafic (ramura upgrade-grafic)
- Ilustratii proprii (8 categorii + 39 subcategorii): gradiente cu 3 opriri, umbra proiectata (filtru), umbre de contact; aceeasi compozitie si culori.
- Poze produs: aceeasi rama; object-position centrat, fundal alb topit in rama (multiply); fara zoom la hover.
- Miscare: tranzitii 120-200 ms, hover card max 2px, feedback la apasare, panouri cu aparitie scurta, prefers-reduced-motion respectat.
- Preconnect catre CDN-urile pozelor din pagina. Fara schimbari de layout (verificat cu capturi inainte/dupa).

## Poze PC Garage (ramura imagini-pcgarage)
- Cardurile PC Garage cer varianta mare (fara /thumbnails/), cu revenire automata la miniatura daca nu exista (server `poza()` + client `card()`).
- Neverificat din cloud: daca adresele mari exista pe CDN (de verificat in preview).

## Audit SEO 2026-11-05 – stare (v1.66)
- Făcut: (1) clasificare corectată (reguli pe „cap” de titlu, subcategorii smartwatch / mașini de spălat / piese trotinete, supermarket); (2) pagini pe tip de produs din `TIPURI` (clasificare.js), publicate la ≥15 oferte (MIN_TIP_PAGINA): mouse, tastaturi, căști, monitoare, televizoare, SSD, aspiratoare; plăci video, procesoare, RAM, friteuze și espressoare apar automat când ajung la 15 oferte; (3) /magazine/, acces compact în prima pagină, linkuri ghid↔categorie, categorii/branduri pe paginile de magazin, secțiune „Cod de reducere PC Garage” (fără promisiuni); (4) ghiduri noi: SSD, aspirator; (5) titlul Componente PC enumeră doar tipurile publicate; (6) teste de regresie în scripts/test-clasificare.js, rulate din test.js.
- Nefăcut / de verificat de Laur: imaginile ITGalaxy (cauza nu poate fi reprodusă din cloud: shell-ul nu poate accesa magazinele; imaginile au deja referrerpolicy=no-referrer, fetchpriority și fallback onerror); validarea destinațiilor linkurilor de afiliere; Black Friday (fără sursă oficială confirmată); Lighthouse/CrUX; Search Console; autor/responsabil editorial pe ghiduri (decizie Laur).
- Trotinete complete: 0 în catalog (toate sunt piese); pagina „trotinete-electrice” apare doar cu inventar.

## 2026-11-12 – ramura bf-continut (neintegrata în main)
- Pagină nouă /black-friday/ (date reale din catalog, FAQ cu schema, sfaturi), link în subsol și în „Descoperă” pe prima pagină, în sitemap.
- Text de prezentare generat din catalog pe prima pagină și pe paginile de categorie (sub listă).
- Verificat: build OK (163 pagini). 4 teste eșuează și pe main fără aceste modificări (ghiduri/campanii) – de investigat separat.
- Urmează: preview local, OK de la Laur, apoi main și PUBLICĂ LIVE.

## 2026-11-12 – ramura grafica-v2 (program v1.68), neintegrata în main
- Prima pagină: banner Black Friday cu numărătoare inversă, carusel „Ofertele zilei” (economie mare în lei, preț ≥150, max 2/magazin), rânduri orizontale (Cele mai mari reduceri, Prețuri scăzute la ultima actualizare, Laptopuri, Componente PC). Doar pe pagina 1.
- Carduri: poză mai mare (4:3), banderolă reducere, bară de reducere, grafic mic al prețului din istoric (≥2 zile), insignă „Preț minim urmărit” (devine „Minim 30 de zile” când istoricul are ≥30 zile). Aceeași formă și în cauta.js (filtre/căutare).
- Program: buton „5. Imagini pentru partajare” → scripts/imagini-partajare.js (PNG 1080x1350 + texte.txt în rapoarte/partajare/<zi>/).
- Teste: aceleași 4 eșecuri vechi ca pe main (ghiduri/campanii); testul de paginare numără acum doar lista paginată, nu vitrina.

## 2026-11-12 – Pretino v3 „premium” (pe main, la cererea lui Laur, fără preview separat)
- Pagini de produs /produs/<titlu>-<cod>/ pentru fiecare ofertă (1283): poză mare, preț, economie, preț minim urmărit, grafic istoric preț, același cod de model la alte magazine, oferte similare, text unic, butoane de partajare (WhatsApp/Telegram/Facebook/copiere), bară fixă „Vezi oferta” pe mobil, og:image = poza produsului. În sitemap. Fără schema Product (regula proiectului).
- Carduri simplificate: titlul și poza duc la pagina produsului, butonul rămâne linkul de afiliere; insigna „Preț minim urmărit” pe poză; un singur accent (roșu doar la reducere, verde la economie).
- Design: antet sticlă mată care se compactează la derulare, umbre moi, schelet animat la încărcarea pozelor, zoom la hover, apariție la derulare (CSS, respectă prefers-reduced-motion), poze pe fundal alb uniform cu umbră.
- Teste: aceleași 4 eșecuri vechi; testul „topuri” citește noua etichetă econ-txt.

## 2026-11-12 – Navigare v2 (pe main)
- Mega-meniu la categorii (desktop, hover): subcategorii cu nr. oferte, căutări populare, top 3 reduceri; fragment unic dist/mega-meniu.txt încărcat la prima trecere.
- Pagina categoriei: plăci vizuale pentru subcategorii (poză, nr. oferte, reducere maximă).
- Pagini /oferte/<slug>/ pentru căutări populare (preț maxim, marcă, reducere ≥30%, specificații din titlu: inch, Hz, RTX, SSD TB, wireless etc.), minim 10 oferte; hub /oferte/; în sitemap, subsol, mega-meniu și caseta de căutare („Căutări populare”).
- Liste: filtre rapide (Sub X lei, -30%, -50%, Doar noi), schema ItemList, FAQ (cu schema) + „Căutări populare și categorii înrudite” pe categorii/subcategorii.
- Telefon: categorii ca bule (stories), filtrele ca panou de jos.

## 2026-11-12 – Pagini permanente + sezon + zilnic (pe main)
- Paginile de produs nu mai dau 404: ofertele încheiate (data/produse-arhiva.json, scris de actualizare.js, 60 de zile; indexabile 30 de zile, fără sitemap) și cele ascunse temporar (magazin oprit / date vechi) au pagină „Ofertă încheiată / Momentan indisponibil” cu ultimul preț, istoric, același model la alte magazine, oferte similare. Hub noindex /oferte-incheiate/. publica.js comite și produse-arhiva.json.
- Sezon: /cadouri/ (Crăciun sub 100/200/500 lei, pentru gameri, pentru copii) și /cyber-monday/ (30 nov 2026), din catalogul real, cu FAQ.
- Zilnic: /preturi-scazute-azi/ (scăderi la ultima actualizare + produse noi la reducere).
- Legături: subsol, „Descoperă” (Campanii), rândul de pe prima pagină.

## 2026-11-15 – program v1.72: magazine noi 2Performant (în așteptarea aprobării)
- Aplicat (2Performant, contul lui Laur) la gsmnet.ro, libris.ro, noriel.ro, answear.ro, otter.ro. Aprobare în 30–90 zile. Fără farmacii / medicamente (decizie Laur, motive legale).
- `data/magazine.json`: cele 5 magazine adăugate **oprite** (`activ: false`, sursa `2performant`, plafon reducere 60% / 70% la modă). Apar în program cu buton de actualizare propriu (dezactivat până le pornești). Nimic nou pe site până atunci.
- Reguli per magazin: `faraBrandInSeo` (GSMnet, Libris): pagina magazinului noindex, fără sitemap/liste, fără numele magazinului în titlul și descrierea meta ale paginilor de produs; nu apar în ghidul „Cum interpretăm reducerile”. Restricții din programele lor: fără cuvinte-cheie de brand; gsmnet comisionează doar cupoane dedicate; noriel/answear fără Google/Facebook Ads (answear și TikTok); libris nu permite activarea simultană în mai multe platforme.
- Teste noi în `scripts/test.js` (+ `tests/fixtures/2performant-noi.csv`); verificat build cu gsmnet activ într-o copie temporară (pagină noindex, titluri fără brand). Site-ul generat actual: identic cu înainte.
- 4 teste eșuau deja înainte (seo ghid x2, campanii x2) – nelegate de această modificare, de verificat separat.
- DE FĂCUT după aprobare: în 2Performant luat `unique` per campanie (în `data/magazine.json` → afiliere.unique, dacă feed-ul nu dă link) și feed-ul CSV al fiecărui magazin → `PRETINO_TWOPERF_FEEDS` în `%LOCALAPPDATA%\Pretino\secrete.env`; verificat adaptorul pe date reale (coloane, categorii); apoi „Pornește” magazinul din program, preview, OK → main → PUBLICĂ LIVE.

## v1.73 (2026-11-16) – GSMnet + Otter active
- Aprobate la 2Performant: gsmnet.ro, otter.ro → `activ:true`. Libris, Noriel, Answear rămân oprite (în așteptare).
- Adaptor 2Performant: feed propriu per magazin (`PRETINO_TWOPERF_FEED_<ID>` în secrete.env); magazin cu feed propriu nesetat e sărit și raportat, nu blochează restul. `categorieImplicita` (gsmnet=electronice, otter=moda) când categoria din feed nu se potrivește; resigilat/refurbished exclus.
- De făcut pe PC: în `%LOCALAPPDATA%\Pretino\secrete.env` adaugă `PRETINO_TWOPERF_FEED_GSMNET` și `PRETINO_TWOPERF_FEED_OTTER`; apoi butoanele de actualizare GSMnet/Otter; verifică `rapoarte/categorii-2performant.txt` și `esantion-2performant.txt`.
- Teste: 4 eșecuri vechi (seo ghid x2, campanii x2), fără legătură.

## v1.74 (2026-11-19) – corectări de informații pe site
- Black Friday: în România campania principală = 6 noiembrie (eMAG); internațional = 27 noiembrie; Cyber Monday = 30 noiembrie (constante `BF_RO`, `BF_DATA`, `CM_DATA` în `src/seo.js`). Bannerul de pe prima pagină nu mai are numărătoare „începe în X zile”, ci afișează datele. Pagina /black-friday/ (intro, FAQ) explică diferența.
- „Prețuri scăzute azi”: scos „Revino zilnic” (catalogul se actualizează manual, nu zilnic automat).
- Verificate fără modificări: ghidul „Cum interpretăm reducerile”, paginile legale, cadouri, Cyber Monday.
- Teste: 5 eșuate, toate cauzate de datele locale mai vechi de 3 zile (PC Garage/campanii) și vechile 4; neschimbate de această modificare. Se rezolvă după „Actualizează campanii și oferte”.

## v1.77 (2026-12-01) – poze PC Garage reparate
- PC Garage nu mai servește poza la calea fără subfolder (scoaterea lui /thumbnails/ dădea poze albe). Acum: /normal/ (300px) pe carduri, carusel, plăci, mega-meniu, căutare; /full/ (800px) pe pagina produsului și og:image; revenire la miniatură și în „Ofertele zilei” și pe paginile de produs încheiate.
- Verificat: 30/30 produse PC Garage au /normal/ și /full/; celelalte magazine nu au avut probleme. Teste: aceleași 5 eșecuri vechi.

## v1.78 (2026-12-01) – conversie: cupon la click, click-uri pe oferte, poze ușoare, „Preț verificat”, fără banner Black Friday
- Black Friday încheiat: bannerul de pe prima pagină scos (cod + CSS + numărătoare din cauta.js). `BF_PROMO` (până la 1 dec 2026) controlează linkurile BF/Cyber Monday din „Descoperă”, subsol și textul primei pagini; paginile /black-friday/ și /cyber-monday/ rămân (Cyber Monday legată din /preturi-scazute-azi/).
- Cupon la click pe „Vezi oferta” (magazine cu `cupon` în data/magazine.json, azi PC Garage): codul se copiază; prima dată în sesiune apare fereastra „Cod de reducere la PC Garage” cu „Continuă la PC Garage”, apoi doar un mesaj scurt. Cupoanele vin în `<meta name="pretino-cupoane">`. Elementele cu ofertă au `data-m` / `data-id` / `data-c` (card, slide, pagina produsului, bara de jos, rânduri de comparație).
- Click-uri pe oferte: site-ul trimite la /_s/c și codul ofertei, categoria și titlul. Panou: tabel nou `clickuri_oferte` (schema.sql), secțiuni „Ofertele cu cele mai multe click-uri”, „Click-uri pe categorii”, „Paginile care aduc click-uri”. Public `GET pretino.ro/_s/p` = top 40 oferte apăsate în 14 zile (doar coduri + număr persoane, cache 30 min) → rând „Cele mai populare oferte” pe prima pagină + șansă mai mare în vitrină.
- Panoul se actualizează automat la PUBLICĂ LIVE când s-a schimbat codul lui (amprentă în .pretino-local/panou-publicat.txt; eroare la panou = doar avertisment).
- Poze ușoare (verificate pe produse reale, revenire la original la eroare): Otter prin CDN-ul lor `cdn-cgi/image/width=400` (~300 KB → ~11 KB; 900 pe pagina produsului), GSMnet 400x400, Techstar /p/m/, PC Garage /normal/ (/full/ pe produs). Fallback `data-t` adăugat și la plăci, mega-meniu, slide-urile din cauta.js.
- Încredere: pe fiecare card „Preț verificat azi/ieri, HH:MM” (ora ultimei verificări reușite a magazinului, `VERIF` din data/actualizat.json; `T` în cauta-index.json și vitrina.json), lângă „Cel mai mic preț din 30 de zile” existent.
- Corectat: titlul paginilor de produs cu cod (#XXXXXX) putea avea 76 de caractere (limita 75).
- Teste: test nou pentru click-uri pe oferte și /_s/p; aceleași 5 eșecuri vechi (cupon index, seo ghid x2, campanii x2).

## v1.79 (2026-12-02) – design nou în stilul eMAG (desktop + telefon)
- Aprobat de Laur pe machetă (canvas „Pretino – redesign în stil eMAG”). Pus direct pe main la cererea lui.
- Antet: bară de sus cu cuponul PC Garage, rândul logo + căutare + favorite + temă, bară colorată de navigare (Ofertele zilei, Cele mai mari reduceri, Prețuri scăzute azi, Cadouri, Magazine, Ghiduri, „Cum verificăm reducerile”), apoi categoriile cu pictograme premium (plăci cu degradeu în culoarea categoriei). Antetul rămâne lipit sus; pe telefon bara colorată se ascunde la derulare.
- Prima pagină: meniu de categorii în stânga (cu numărul de oferte) + banner mare „Ofertele zilei”; banda „de ce Pretino” (număr real de oferte, reduceri reale, istoric de preț, prețuri verificate). Statistica veche din hero (oferte / magazine / cea mai mare reducere) a fost scoasă: numărul de magazine nu se mai afișează.
- Carduri: poză pătrată, preț mare roșu cu zecimalele sus (`leiSup`, și în cauta.js), preț vechi deasupra, o singură etichetă colorată („Economisești …”), restul informațiilor în gri; în rândurile orizontale de pe prima pagină buton pătrat cu săgeată (`.btn-sq`), în liste butonul lat „Vezi la …”; schelet animat cât se încarcă poza.
- Subsol pe coloane: marcă + contact, Categorii, Magazine, Pretino (pagini legale și ghiduri), apoi textul legal.
- Verificat: build real (9.846 oferte), capturi desktop 1440 și telefon 390, temă închisă și deschisă, prima pagină și categorie; testele de grafică actualizate; aceleași 5 eșecuri vechi (cupon index, seo ghid x2, campanii x2).

## v1.80 (2026-12-03) – mai multe clicuri: sugestii cu poză și preț, bara „Vezi oferta” pe telefon, „Cele mai accesate azi”
- Căutare: sugestiile din antet arată poza mică, titlul pe 2 rânduri, magazinul, reducerea și prețul (zecimale sus, preț vechi tăiat). Lista se derulează pe telefon.
- Pagina produsului (telefon și tabletă, sub 960px): bara de jos are acum poza, titlul, prețul roșu, reducerea și butonul „Vezi oferta”. Apare doar după ce butonul principal iese din ecran (IntersectionObserver, clasele `bara-js`/`bara-on` pe body); fără JS rămâne vizibilă ca înainte.
- Prima pagină: rândul de populare a urcat imediat sub banda „de ce Pretino” și se numește „Cele mai accesate azi” (click-urile reale de azi, câmpul nou `a` din /_s/p). Dacă azi sunt sub 4 oferte, arată „Cele mai accesate în ultimele 14 zile”. Fiecare card are locul (#1, #2…).
- Panou (worker): /_s/p întoarce și `a` = ofertele apăsate azi (ziua din România). Panoul se republică automat la PUBLICĂ LIVE (cod schimbat).
- Verificat: build real, capturi desktop 1440 și telefon 390 (temă închisă și deschisă) pentru sugestii, „Cele mai accesate azi” (cu date simulate pentru /_s/p) și bara de jos; aceleași 5 eșecuri vechi la teste.

## v1.82 (2026-12-06) – ramura `meniu-premium`, așteaptă OK
- Bara verde de navigare (varianta C): pastile de oferte cu cifre live din catalog (nr. oferte, reducerea maximă, nr. ieftiniri azi, zile până la Crăciun recalculate în browser), separator, Magazine/Ghiduri discrete în dreapta. Iconițe noi: flacara, procent, scadere, cadou, magazin, carte.
- Animații premium: undă la click + iconiță care sare (categorii și bara verde); indicator colorat care alunecă sub categorii; mega-meniul se deschide din categoria aleasă (săgeată, linie și strălucire în culoarea categoriei, conținut în cascadă), trecere lină între categorii, închidere animată. Respectă prefers-reduced-motion.
- Verificat: build complet + capturi desktop (lumină/întuneric, mega-meniu) și telefon.

## v1.83 (2026-12-06) – reparații după verificarea v1.82 live (ramura `reparatii-meniu`, așteaptă OK)
- `/preturi-scazute-azi/` se generează mereu (înainte lipsea când nu existau ieftiniri, iar pe site rămânea pagina veche fără bara nouă); dacă nu sunt scăderi, arată cele mai mari reduceri acum.
- Strălucirea iconițelor din categorii și din bara verde nu mai e tăiată (unda de click e acum într-un strat separat); unda e mai vizibilă.
- Bara verde încape pe ecrane 1100–1480 px (text „Cum verificăm reducerile” → doar iconiță), fără să mai iasă din ecran.

## v1.84 (2026-12-06) – animații premium, rundă completă (ramura `animatii-premium`, așteaptă OK)
1. Categoria activă: doar linia care alunecă + nume colorat (fără chenar dublat) pe ecrane cu mouse.
2. Mega-meniul se așază sub categoria aleasă (în limitele antetului), săgeata exact pe mijloc; se mută lin între categorii.
3. Deschidere opacă din primul cadru (doar desfacere + conținut în cascadă).
4. Trecere lină între pagini (View Transitions, Chrome/Edge): antetul rămâne, conținutul se estompează și urcă.
5. Cifrele din bara verde numără de la 0 la prima vizită din sesiune; insigna de Crăciun pulsează discret.
6. Carduri: apar pe rând când intră în ecran; zoom + lumină care trece peste poză la hover.
7. Schelet cu strălucire până se încarcă pozele (carduri, oferta zilei, mega-meniu, pagina produsului).
8. Favorite: inima bate și împrăștie scântei, numărul din antet sare.
9. Telefon/tabletă: atingerea unei categorii deschide un panou de jos cu subcategoriile (închidere: fundal, ×, Escape, tragere în jos).
+ Eliminată pagina „Oferte încheiate recent” și paginile ofertelor încheiate/ascunse: adresele vechi trimit imediat la ofertele actuale din categorie (/oferte-incheiate/ → prima pagină).

## 2026-12-07 – v1.85: pagini-hub premium (varianta B aleasă de Laur)
- /cadouri/, /top-oferte/, /magazine/, /branduri/, /oferte/ (Căutări populare): în loc de liste de linkuri → pastile „sari la” + rânduri orizontale (carusel) cu mini-carduri de produse (poză, -%, preț nou/vechi, magazin), „Vezi toate →” și card final cu numărul de oferte.
- Produse variate pe rând (max 2/subcategorie, 4/magazin), fără repetări pe aceeași pagină. Cod: `raft()`, `mini()`, `alegeRaft()`, `cuprins()` în scripts/build.js; stiluri `.raft*`, `.mini*` la finalul src/stil.css.
- Ghidurile (fără produse) au rămas listă de text.
- Teste: 9 eșecuri existente și înainte (pagini de redirect pentru oferte încheiate în /produs/), nu de la această modificare.

## 2026-12-07 – v1.86: antete de securitate
- `public/_headers`, bloc `/*`: HSTS (1 an, fără subdomenii), X-Frame-Options SAMEORIGIN + CSP doar `frame-ancestors 'self'`, Permissions-Policy (fără cameră/microfon/locație/plată/USB).
- CSP completă pe site: amânată intenționat (câștig mic pe site static, se strică ușor la magazine/poze noi).

## 2026-12-08 – program v1.87: îmbunătățiri pe fiecare tab
- **Acasă:** PUBLICĂ LIVE rulează pe pași vizibili (Teste → Prețuri → Publicare → Bing → Backup), fiecare cu bifă/eroare/avertisment; testele care pică întreabă „Publici totuși?”; Bing și backupul sunt opționale. Card „Ce s-a schimbat la ultima actualizare” (+noi / −expirate / total / pe magazin, din `.pretino-local/ultima-actualizare.json`). Card backup Google Drive (ultimul zip, vechime, „Backup acum”, folder) și card panou.pretino.ro. Previzualizarea nu mai blochează fereastra; „date DEMO” e debifat implicit.
- **Magazine:** pe fiecare card data ultimei citiri, OK/eroare (cu motiv și data ultimei citiri reușite), +noi / −dispărute / citite (din `.pretino-local/stare-magazine.json`, scris de `actualizare.js` prin `scripts/lib/stare-locala.js`), linkuri spre magazin și rețeaua de afiliere; Oprește/Pornește rulează în fundal.
- **Campanii PC Garage:** nu mai pot rula în paralel cu nicio altă sarcină (și invers) – catalogul nu mai poate fi scris de două procese; jurnal separat; lista „toate/pcgarage” scoasă; bară de progres (surse gata din total, `surseGata` în `logs/campanii-progres.json`) + 4 contoare; listele cu etichete colorate; comenzile scurte (adaugă/șterge/comută sursa, browser) în fundal.
- **SEO:** istoric local `.pretino-local/seo-istoric.json` (verificări, trimiteri Bing, scoruri viteză), scoruri pe mobil cu diferența față de măsurătoarea anterioară, „ultima trimitere la Bing”, buton „Arată paginile noi netrimise” (`seo-motoare.js --noi`).
- **Jurnal:** colorat (roșu erori, verde OK), „Doar erori”, „Folder jurnale”; la eroare, mesaj pe înțeles în bara de stare.
- **General:** `git pull` de la pornire rulează în fundal (oprit după 30 s; butoanele așteaptă până termină); notificare Windows când o sarcină se termină cu fereastra minimizată/în spate; buton „Oprește” în bara de stare.
- Verificat în cloud: XAML parsat ca XML, toate numele/resursele din cod există în XAML, paranteze/acolade echilibrate, fișier doar ASCII, `actualizare.js` rulat pe o copie (scrie starea locală), teste noi în `test.js`. NEVERIFICAT: rularea reală a WPF pe Windows (nu există PowerShell în cloud).
- Teste reparate (2026-12-08, după v1.87): cele 9 teste vechi care eșuau erau depășite, nu erori de site – paginile de redirect ale ofertelor încheiate sunt excluse din verificările de pagină (și verificate separat: noindex, fără sitemap), cuponul PC Garage e verificat pe pagina principală personalizată, ofertele din ghiduri țin cont de blocul din interior (1–3 carduri), testele de campanii folosesc o dată fixă (fișierul de probă expira pe 10 noiembrie). `bun scripts/test.js` → toate trec.
- v1.88 (2026-12-08): pe Windows testele SEO picau din cauza căilor cu `\` (`/dist\brand\amd\`) și apoi se opreau singure (TypeError) – `scripts/test-seo.js` normalizează acum căile. Programul spune clar când testele s-au oprit cu o eroare de cod și că restul nu au rulat.

## 2026-12-08 – v1.89: Google/Bing nu mai văd „tot site-ul schimbat” la fiecare actualizare (ramura `seo-stabil`, așteaptă OK)
- IndexNow (Bing): paginile se compară după amprentă (titlu, H1, descriere fără cifre, canonical, robots), nu după tot HTML-ul → prețurile și data nu mai fac paginile „modificate”; se trimit doar paginile noi sau cu titlu/conținut principal schimbat. Starea veche (v2) e preluată fără retrimitere (stare v3 în `.pretino-local/seo-hash.json`).
- PC Garage: o ofertă care lipsește dintr-o singură citire rămâne până la următoarea citire și dispare doar dacă lipsește la două citiri la rând (se numără citirile, nu rulările); ofertele citite fără reducere reală dispar imediat (`pastreazaLaPrimaLipsa` în `scripts/lib/stare-locala.js`, stare `.pretino-local/campanii-lipsa.json`).
- Pagina de produs nu mai afișează data actualizării prețurilor (rămâne pe paginile de listă); nota „Prețul se poate schimba…” rămâne.
- Verificat: `bun scripts/test.js` (teste noi pentru amprentă, migrare v2, păstrarea la prima lipsă), captură pagina de produs.

## v1.90 (2026-12-13) – iFragrance + Manukashop (2Performant)
- Laur a fost invitat de iFragrance pe 2Performant și a primit quicklink (unique campanie `792af72f7`). Adăugat în `data/magazine.json` (activ, feed propriu, reducere max 70%, `categorieFixa: moda`).
- Adaptor 2Performant: câmp nou `categorieFixa` – toate produsele magazinului într-o singură categorie (altfel „Apă de parfum” cădea la Casă și grădină din cauza regulii /apa/). Resigilat exclus în continuare. Test nou în `scripts/test.js`.
- Feed creat de Claude în 2Performant (2026-12-13): „Pretino iFragrance” (329 produse, 12 câmpuri ca Otter/GSMnet), pus în `%LOCALAPPDATA%\Pretino\secrete.env` ca `PRETINO_TWOPERF_FEED_IFRAGRANCE`. Rămâne: main → Actualizează programul → actualizare iFragrance → PUBLICĂ LIVE.
- Manukashop (manukashop.ro, miere de manuka): invitat și aprobat pe 2Performant 2026-12-13. Feed „Pretino Manukashop” (~30 produse) creat de Claude, pus în secrete.env ca `PRETINO_TWOPERF_FEED_MANUKASHOP`. `categorieFixa: supermarket`.

## v1.91 (2026-12-14) – viteză + ușurință pentru vizitatori (pe main)
Cerut de Laur: „fă-le pe toate și pune-le pe main” (viteză pe telefon, căutare tolerantă, prima pagină mai scurtă, încredere pe card, filtre pe telefon, animații discrete, motive să revină).
- **Viteză:** iconițele vin dintr-un singur fișier `/ic.svg` (sprite, `<use>`, cache 1 an; `scripts/lib/iconite.js`: `icoana()` = `<use>`, `icoanaInline()` pentru ilustrații; umplerile reglabile cu `--icf`/`--icr`). Font woff2 (+woff rezervă). Preconnect spre CDN-urile pozelor fără `crossorigin` (conexiunea era irosită). `content-visibility:auto` pe rânduri, subsol și cardurile 13+. Blur scos de pe inimă, de pe fundalul meniului (doar când e deschis) și de pe antet/bara de jos pe telefon; umbra pozelor scoasă pe telefon. Prima pagină: 439 KB → 192 KB (gzip 35 → 19 KB).
- **Căutare:** `cauta-index.json` mic (titluri, prețuri, categorii; 297 KB gzip, înainte 955 KB tot) + `cauta-detalii.json` (link, poză, pagină, istoric) cerut în paralel; sugestiile apar cu text imediat, pozele se completează. Corectare greșeli de scriere (distanță de editare față de cuvintele din catalog: „lapotp” → laptop, „frigidr” → frigider), mesaj „Rezultate pentru …”; când nu e nimic: căutări populare în sugestii și „Poate te interesează” (4 oferte bune) pe pagina de căutare. Verificarea scăderilor la favorite folosește doar indexul mic.
- **Prima pagină:** rândurile „Prețuri scăzute”, „Laptopuri”, „Componente PC” → bara „Explorează rapid” (cu numere); rânduri de 10 carduri; „Toate ofertele” are 24 în HTML (paginile 2+ continuă de la 24, câte 48; `prim` în `data-lista`, testul SEO actualizat).
- **Încredere / filtre:** deja existau (minim 30 zile, preț verificat, panou de jos cu „Vezi N oferte”). Adăugat cuponul PC Garage și în caruselul „Ofertele zilei”.
- **Animații:** poza din card „zboară” în pagina produsului (View Transitions, `view-transition-name: poza-produs`). Mesaj discret „X oferte salvate s-au ieftinit – Vezi” (o dată pe vizită).
- Verificat: `bun scripts/test.js` (toate), capturi desktop + telefon (Playwright; pozele magazinelor nu se încarcă în cloud – blocate de rețea, nu de site).
- Rămâne la Laur: Actualizează programul → PUBLICĂ LIVE. Backup Drive nerefăcut (fără shell pe PC în sesiune).

## 2026-12-14 – v1.93: fără pagini orfane pe paginile-hub
- Cauză: în `raft()` (paginile /oferte/, /magazine/, /branduri/, /top-oferte/, /cadouri/) un rând dispărea cu tot cu link când toate produsele lui apăruseră deja mai sus pe pagină → pagina listei rămânea orfană (ex. /oferte/laptopuri-reducere-30/, testul „nicio pagină orfană” pica la PUBLICĂ LIVE).
- Reparație: rândul refolosește produsele deja arătate; fără poze → link text. Verificat: toate cele 77 de pagini /oferte/… sunt legate din hub; `bun scripts/test.js` trece complet.

## 2026-12-20 – v1.94: Labelshop (2Performant)
- labelshop.ro l-a invitat pe Laur pe 2Performant (Active / Approved). Adăugat în `data/magazine.json`: activ, feed propriu, reducere max 70%, `categorieImplicita: electronice` (etichete, imprimante de etichete, cititoare coduri de bare → reguli existente la Electronice; ambalare/altele → implicit Electronice).
- Feed creat de Claude în 2Performant (Chrome-ul lui Laur): „Pretino Labelshop” (889 produse, 12 câmpuri ca Manukashop), pus în `%LOCALAPPDATA%\Pretino\secrete.env` ca `PRETINO_TWOPERF_FEED_LABELSHOP`.
- Teste noi în `scripts/test.js`; `bun scripts/test.js` trece complet.
- Rămâne la Laur: Actualizează programul → actualizare Labelshop (buton propriu) → PUBLICĂ LIVE. Neverificat pe date reale (feed-ul nu e accesibil din cloud): după actualizare, vezi `rapoarte/categorii-2performant.txt`.

## 2026-12-31 – v1.95: limita de 20.000 de fișiere Cloudflare Pages
- PUBLICĂ LIVE a picat: 20.130 pagini, din care 10.229 redirecturi pentru oferte încheiate/ascunse.
- `scripts/build.js`: redirecturile primesc doar locul rămas până la `MAX_FISIERE` (19.000, `src/config.js`); se păstrează cele mai recente, cele vechi răspund cu 404. Paginile cu conținut nu se taie. `publica.js` numără fișierele înainte de wrangler; test nou în `scripts/test.js`.
