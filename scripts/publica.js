// PUBLICARE LIVE Pretino – pornită DOAR manual (butonul „PUBLICĂ LIVE” din program). Nu rulează la push.
// Cere --live explicit; refuză build demo, ramuri diferite de main, modificări necomise sau main nepus pe GitHub.
import { execSync, spawnSync } from "node:child_process";
import { readFileSync, writeFileSync, existsSync, mkdirSync, readdirSync } from "node:fs";
import { createHash } from "node:crypto";
import { CF_PAGES_PROJECT, LIMITA_CLOUDFLARE, SITE_URL } from "../src/config.js";
import { incarcaSecrete, caleSecrete } from "./lib/secrete.js";

const sh = (c) => execSync(c, { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] }).trim();
const stop = (m) => { console.error("OPRIT: " + m); process.exit(1); };
if (!process.argv.includes("--live")) stop("lipsește --live (publicarea se pornește doar manual din program).");

if (sh("git rev-parse --abbrev-ref HEAD") !== "main") stop("nu ești pe ramura main.");
// Catalogul generat de „Actualizează oferte” (data/oferte.json, istoric-preturi.json) e urmarit de git: daca e SINGURA modificare, se comite aici
// (pornirea manuala a publicarii = aprobarea ta) si se urca pe main, ca publicarea sa ruleze pe cod curat.
const CATALOG = ["data/oferte.json", "data/istoric-preturi.json", "data/actualizat.json", "data/magazine.json", "data/produse-arhiva.json"]; // magazine.json: pornire/oprire magazin din program
const modificate = sh("git status --porcelain --untracked-files=no").split("\n").map((l) => l.trim()).filter(Boolean);
if (modificate.length && modificate.every((l) => /^(M|A|\?\?)\s/.test(l) && CATALOG.includes(l.slice(2).trim()))) {
  sh(`git add ${CATALOG.join(" ")}`);
  sh(`git commit -m "Catalog oferte ${new Date().toISOString().slice(0, 16).replace("T", " ")} UTC"`);
  sh("git push origin HEAD:refs/heads/main");
  console.log("Catalogul actualizat a fost comis si urcat pe main.");
}
if (sh("git status --porcelain --untracked-files=no")) stop("există modificări necomise: " + sh("git status --porcelain --untracked-files=no").split("\n").slice(0, 5).join("; "));
sh("git fetch origin main");
if (sh("git rev-parse HEAD") !== sh("git rev-parse origin/main")) stop("main local diferă de origin/main (fă push/pull întâi).");

const secrete = incarcaSecrete();
if (!secrete.CLOUDFLARE_API_TOKEN || !secrete.CLOUDFLARE_ACCOUNT_ID) stop(`lipsesc CLOUDFLARE_API_TOKEN / CLOUDFLARE_ACCOUNT_ID din ${caleSecrete()}`);

const env = { ...process.env, ...secrete };
const rulez = (cmd, args) => { const r = spawnSync(cmd, args, { stdio: "inherit", env, shell: true }); if (r.status !== 0) stop(`${cmd} ${args.join(" ")} a eșuat.`); };

const ts = new Date().toISOString().replace(/[-:T]/g, "").slice(0, 12);
try { sh(`git push origin HEAD:refs/heads/backup/${ts.slice(0, 8)}-${ts.slice(8, 12)}`); console.log("Backup urcat: backup/" + ts); } catch (e) { console.warn("Avertisment: backupul nu s-a putut urca."); }

rulez("bun", ["scripts/build.js"]);
if (JSON.parse(readFileSync("dist/version.json", "utf8")).demo) stop("build demo – nu se publică.");
// paginile legale trebuie completate (nume operator, email) in src/config.js inainte de publicare
{ const necompletat = ["despre", "contact", "confidentialitate", "cookies", "termeni"].filter((p) => readFileSync(`dist/${p}/index.html`, "utf8").includes("[COMPLETEAZĂ")); if (necompletat.length) stop(`paginile legale au câmpuri necompletate (${necompletat.join(", ")}). Completează OPERATOR în src/config.js (nume, email).`); }
{ const n = readdirSync("dist", { recursive: true, withFileTypes: true }).filter((e) => e.isFile()).length;
  console.log(`Fisiere de publicat: ${n} (limita Cloudflare: ${LIMITA_CLOUDFLARE})`);
  if (n > LIMITA_CLOUDFLARE) stop(`site-ul are ${n} fișiere, peste limita Cloudflare de ${LIMITA_CLOUDFLARE}.`); }
rulez("bunx", ["wrangler@latest", "pages", "deploy", "dist", `--project-name=${CF_PAGES_PROJECT}`, "--branch=main", "--commit-dirty=true"]);

// Panoul de control (panou.pretino.ro) se actualizeaza automat aici DOAR cand codul lui s-a schimbat de la ultima instalare
// (amprenta panou/src + schema + sablon in .pretino-local/panou-publicat.txt). O eroare la panou nu opreste publicarea site-ului.
const actualizeazaPanou = () => {
  try {
    const fis = ["panou/schema.sql", "panou/wrangler.sablon.jsonc", "panou/package.json", ...readdirSync("panou/src").sort().map((f) => "panou/src/" + f)];
    const amp = createHash("sha256").update(fis.map((f) => f + "\n" + readFileSync(f, "utf8")).join("\n")).digest("hex");
    const fisAmp = ".pretino-local/panou-publicat.txt";
    if (existsSync(fisAmp) && readFileSync(fisAmp, "utf8").trim() === amp) return;
    console.log("\nPanoul de control s-a schimbat: il actualizez (panou.pretino.ro)…");
    const r = spawnSync("bun", ["scripts/panou-deploy.js", "--deploy"], { stdio: "inherit", env, shell: true });
    if (r.status === 0) { mkdirSync(".pretino-local", { recursive: true }); writeFileSync(fisAmp, amp); console.log("Panoul de control a fost actualizat."); }
    else console.warn("Avertisment: panoul de control NU s-a putut actualiza (site-ul e publicat). Reincearca: bun scripts/panou-deploy.js --deploy");
  } catch (e) { console.warn("Avertisment: verificarea panoului a esuat: " + e.message); }
};

const sha = sh("git rev-parse HEAD");
for (let i = 0; i < 12; i++) {
  for (const base of [SITE_URL, `https://${CF_PAGES_PROJECT}.pages.dev`]) {
    try {
      const j = await (await fetch(`${base}/version.json?x=${Date.now()}`, { signal: AbortSignal.timeout(10000) })).json();
      if (j.sha === sha) { console.log(`Verificat online pe ${base}: ${sha.slice(0, 7)}`); actualizeazaPanou(); process.exit(0); }
    } catch {}
  }
  await new Promise((r) => setTimeout(r, 5000));
}
actualizeazaPanou();
stop("publicat, dar versiunea nouă nu s-a văzut încă online (verifică în Cloudflare).");
