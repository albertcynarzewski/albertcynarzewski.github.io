// Generates every HTML page, sitemap.xml and robots.txt from scripts/content.mjs.
// Run from the repo root or anywhere:  node scripts/build.mjs
// The output is committed, so GitHub Pages serves it with no build step.

import { writeFileSync, mkdirSync, existsSync, readdirSync, readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { site, ui, projects, more, press, about, skills, certs } from "./content.mjs";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const LANGS = ["en", "pl"];
const CSS_VER = Date.now().toString(36);

const esc = (s) =>
  String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
const pick = (v, lang) => (v && typeof v === "object" && !Array.isArray(v) ? v[lang] : v);
const prefix = (lang) => (lang === "en" ? "" : "/pl");
const pageUrl = (lang, path) => `${prefix(lang)}${path}`;

function write(rel, html) {
  const file = join(ROOT, rel);
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, html);
}

const cv = {
  en: existsSync(join(ROOT, "assets/cv-en.pdf")) ? "/assets/cv-en.pdf" : null,
  pl: existsSync(join(ROOT, "assets/cv-pl.pdf"))
    ? "/assets/cv-pl.pdf"
    : existsSync(join(ROOT, "assets/cv-en.pdf")) ? "/assets/cv-en.pdf" : null,
};

// ---------- code samples ----------
// Put a full script in scripts/snippets/<project-slug>.<ext> (git-ignored, never published).
// Only the start of it is written into the page, longer scripts showing more (see snippet()).
const SNIP_DIR = join(ROOT, "scripts/snippets");
const LANG_NAMES = { lua: "Luau", luau: "Luau", cs: "C#", py: "Python", js: "JavaScript", ts: "TypeScript", gd: "GDScript" };
const KEYWORDS = {
  luau: "local function end if then else elseif for in do while repeat until return and or not nil true false break continue export type self",
  cs: "using namespace class struct interface public private protected internal static void int float double bool string var new return if else for foreach in while do switch case break continue true false null this base override virtual abstract readonly const async await get set enum yield",
  py: "def class return if elif else for in while import from as with try except finally raise lambda None True False and or not is pass break continue self yield async await",
  js: "const let var function return if else for of in while class new this import from export default async await true false null undefined try catch",
};
KEYWORDS.lua = KEYWORDS.luau; KEYWORDS.ts = KEYWORDS.js;

function highlight(code, ext) {
  const kw = new Set((KEYWORDS[ext] || "").split(" "));
  const lineComment = ext === "lua" || ext === "luau" ? "--" : ext === "py" ? "#" : "//";
  const re = new RegExp(
    `(${lineComment.replace(/[/]/g, "\\/")}.*$)|("(?:\\\\.|[^"\\\\])*"|'(?:\\\\.|[^'\\\\])*')|(\\b\\d+(?:\\.\\d+)?\\b)|(\\b[A-Za-z_]\\w*\\b)`,
    "gm"
  );
  let out = "", last = 0, m;
  while ((m = re.exec(code))) {
    out += esc(code.slice(last, m.index));
    const [tok, com, str, num, word] = m;
    if (com) out += `<span class="c-com">${esc(tok)}</span>`;
    else if (str) out += `<span class="c-str">${esc(tok)}</span>`;
    else if (num) out += `<span class="c-num">${esc(tok)}</span>`;
    else if (kw.has(word)) out += `<span class="c-kw">${esc(tok)}</span>`;
    else if (code[re.lastIndex] === "(") out += `<span class="c-fn">${esc(tok)}</span>`;
    else out += esc(tok);
    last = re.lastIndex;
  }
  return out + esc(code.slice(last));
}

// `parts`: optional project.codeParts, e.g. [[187, 241], [334, 372]] (1-based, inclusive line numbers),
// to show the most interesting sections instead of the top. Together they must fit the same line budget.
function snippet(slug, parts) {
  if (!existsSync(SNIP_DIR)) return null;
  const file = readdirSync(SNIP_DIR).find((f) => f.startsWith(slug + "."));
  if (!file) return null;
  const ext = file.split(".").pop().toLowerCase();
  const lines = readFileSync(join(SNIP_DIR, file), "utf8").replace(/\r/g, "").replace(/\t/g, "    ").split("\n");
  while (lines.length && !lines[lines.length - 1].trim()) lines.pop();
  // Longer scripts show more, but never most of the file: 73 lines -> 44, 113 -> 63, 400 -> 100.
  const n = lines.length;
  const count = Math.max(Math.min(6, n), Math.min(Math.ceil(n * 0.6), Math.round(20 + 4 * Math.sqrt(n))));
  const base = { file, lang: LANG_NAMES[ext] || ext, total: n };
  if (!parts) return { ...base, shown: count, html: highlight(lines.slice(0, count).join("\n"), ext) };

  const shown = parts.reduce((sum, [a, b]) => sum + b - a + 1, 0);
  for (const [a, b] of parts) if (a < 1 || b > n || a > b) throw new Error(`codeParts ${a}-${b} out of range in ${file} (${n} lines)`);
  if (shown > count) throw new Error(`codeParts show ${shown} lines of ${file}, the limit for ${n} lines is ${count}`);
  const gap = ext === "py" ? "# …" : ext === "lua" || ext === "luau" ? "-- …" : "// …";
  const code = parts.map(([a, b]) => lines.slice(a - 1, b).join("\n")).join(`\n\n${gap}\n\n`);
  return { ...base, shown, ranges: parts.map(([a, b]) => `${a}–${b}`).join(", "), html: highlight(code, ext) };
}

// ---------- small pieces ----------

const icon = {
  arrow: `<svg aria-hidden="true" viewBox="0 0 16 16" width="16" height="16"><path d="M3 8h9M8.5 4.5 12 8l-3.5 3.5" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
  out: `<svg aria-hidden="true" viewBox="0 0 16 16" width="14" height="14"><path d="M6 3H3.5A.5.5 0 0 0 3 3.5v9a.5.5 0 0 0 .5.5h9a.5.5 0 0 0 .5-.5V10M9 3h4v4M13 3 7.5 8.5" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
  play: `<svg aria-hidden="true" viewBox="0 0 68 48" width="68" height="48"><rect width="68" height="48" rx="12" fill="var(--play-bg)"/><path d="M27 15v18l16-9z" fill="var(--play-fg)"/></svg>`,
  back: `<svg aria-hidden="true" viewBox="0 0 16 16" width="16" height="16"><path d="M13 8H4M7.5 4.5 4 8l3.5 3.5" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
};

function ytThumb(id, alt, { eager = false } = {}) {
  return `<picture>
      <source type="image/webp" srcset="https://i.ytimg.com/vi_webp/${id}/hqdefault.webp">
      <img src="https://i.ytimg.com/vi/${id}/hqdefault.jpg" alt="${esc(alt)}" width="480" height="360" ${eager ? 'fetchpriority="high"' : 'loading="lazy"'} decoding="async">
    </picture>`;
}

// Click-to-load YouTube embed. Without JS it is a plain link to YouTube.
function liteYT(id, title, t, opts = {}) {
  return `<div class="yt" data-yt="${id}" data-title="${esc(title)}">
  <a class="yt-link" href="https://www.youtube.com/watch?v=${id}" aria-label="${esc(t.playVideo)}: ${esc(title)}">
    ${ytThumb(id, title, opts)}
    <span class="yt-play">${icon.play}</span>
  </a>
</div>`;
}

// Big images have "-640.webp" (and landscape ones "-960.webp") copies next to them; let small screens take those.
const sized = (src, w) => src.replace(/\.webp$/, `-${w}.webp`);
const small = (src) => sized(src, 640);
const hasSmall = (src) => existsSync(join(ROOT, small(src)));
const srcset = (src, w, sizes) => {
  const set = [640, 960].filter((x) => existsSync(join(ROOT, sized(src, x)))).map((x) => `${sized(src, x)} ${x}w`);
  return set.length ? ` srcset="${[...set, `${src} ${w}w`].join(", ")}" sizes="${sizes}"` : "";
};

function cover(p, lang, eager = false) {
  if (p.cover) return `<img src="${p.cover}"${srcset(p.cover, 1280, "(max-width: 860px) 100vw, 680px")} alt="${esc(p.title)}" ${eager ? 'fetchpriority="high"' : 'loading="lazy"'} decoding="async" width="1280" height="720">`;
  if (p.video) return ytThumb(p.video, `${p.title}: ${pick(p[lang].pitch, lang)}`);
  return "";
}

// Tags and platforms are plain text, not pills.
const plain = (list, cls = "tags", sep = ", ") => `<p class="${cls}">${list.map(esc).join(sep)}</p>`;
const metaLine = (p, t) => [p.team ? t.team : t.solo, p.dates].filter(Boolean).map(esc).join(", ");

function linkButtons(links, t, cls = "btn btn-ghost") {
  return links
    .map((l) => `<a class="${cls}" href="${esc(l.url)}" target="_blank" rel="noopener">${esc(t.linkKinds[l.kind] || l.kind)} ${icon.out}</a>`)
    .join("");
}

// ---------- layout ----------

function head(lang, { title, description, path, ogImage = "/assets/img/og.png", pigeon = false }) {
  const alt = lang === "en" ? "pl" : "en";
  return `<!doctype html>
<html lang="${ui[lang].htmlLang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${esc(title)}</title>
<meta name="description" content="${esc(description)}">
<link rel="canonical" href="${site.url}${pageUrl(lang, path)}">
<link rel="alternate" hreflang="en" href="${site.url}${pageUrl("en", path)}">
<link rel="alternate" hreflang="pl" href="${site.url}${pageUrl("pl", path)}">
<link rel="alternate" hreflang="x-default" href="${site.url}${pageUrl("en", path)}">
<meta property="og:type" content="website">
<meta property="og:title" content="${esc(title)}">
<meta property="og:description" content="${esc(description)}">
<meta property="og:url" content="${site.url}${pageUrl(lang, path)}">
<meta property="og:image" content="${site.url}${ogImage}">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:locale" content="${lang === "en" ? "en_US" : "pl_PL"}">
<meta property="og:locale:alternate" content="${alt === "en" ? "en_US" : "pl_PL"}">
<meta name="twitter:card" content="summary_large_image">
<meta name="theme-color" content="#16181d">
<link rel="icon" href="/assets/img/favicon.png" type="image/png">
<link rel="apple-touch-icon" href="/assets/img/apple-touch-icon.png">
<link rel="preload" href="/assets/fonts/bricolage-800-latin.woff2" as="font" type="font/woff2" crossorigin>
<link rel="preload" href="/assets/fonts/manrope-latin.woff2" as="font" type="font/woff2" crossorigin>
<link rel="preconnect" href="https://i.ytimg.com">
<link rel="stylesheet" href="/assets/css/site.css?v=${CSS_VER}">
<script src="/assets/js/site.js?v=${CSS_VER}" defer></script>${pigeon ? `\n<script src="/assets/js/pigeon.js?v=${CSS_VER}" defer></script>` : ""}
</head>`;
}

function header(lang, path, onHome) {
  const t = ui[lang];
  const alt = lang === "en" ? "pl" : "en";
  const home = pageUrl(lang, "/");
  const a = (id) => (onHome ? `#${id}` : `${home}#${id}`);
  return `<a class="skip" href="#main">${lang === "en" ? "Skip to content" : "Przejdź do treści"}</a>
<header class="site-header">
  <div class="wrap header-inner">
    <a class="brand" href="${home}"><img class="brand-mark" src="/assets/img/piegeon-logo.webp" alt="" width="34" height="34"><span class="brand-name">Albert Cynarzewski</span></a>
    <nav class="nav" aria-label="${lang === "en" ? "Main" : "Główna"}">
      <a href="${a("games")}">${t.nav.games}</a>
      <a href="${a("featured-in")}">${t.nav.featured}</a>
      <a href="${a("about")}">${t.nav.about}</a>
    </nav>
    <div class="header-actions">
      <a class="lang" href="${pageUrl(alt, path)}" hreflang="${alt}" lang="${alt}" aria-label="${t.langSwitch}, ${esc(t.langSwitchLabel)}">${t.langSwitch}</a>
      <a class="btn btn-accent btn-sm" href="${a("contact")}">${t.nav.contact}</a>
    </div>
  </div>
</header>`;
}

function footer(lang) {
  const t = ui[lang];
  return `<footer class="site-footer">
  <div class="wrap footer-inner">
    <p>© ${new Date().getFullYear()} Albert Cynarzewski</p>
    <p><a href="mailto:${site.email}">${site.email}</a></p>
    <p class="muted">${t.footer}</p>
  </div>
</footer>
</body>
</html>`;
}

// ---------- home ----------

function home(lang) {
  const t = ui[lang];
  const heroHref = pageUrl(lang, "/projects/every-second-you-get-older/");

  const featured = projects
    .map((p) => {
      const c = p[lang];
      const href = pageUrl(lang, `/projects/${p.slug}/`);
      return `<li class="feat">
  <a class="feat-media" href="${href}" tabindex="-1" aria-hidden="true">${cover(p, lang)}${p.video ? `<span class="feat-play">${icon.play}</span>` : ""}</a>
  <div class="feat-text">
    <p class="feat-meta">${metaLine(p, t)}</p>
    <h3 class="feat-title">${esc(p.title)}</h3>
    <p class="feat-pitch">${esc(c.pitch)}</p>
    <p class="feat-stat">${esc(p.stat[lang])}</p>
    ${plain(p.platforms, "feat-stack", " / ")}
    <a class="btn btn-ghost" href="${href}">${t.viewProject}<span class="sr-only">: ${esc(p.title)}</span></a>
  </div>
</li>`;
    })
    .join("\n");

  const detailsBox = (x, lang) => `<details class="example-run">
      <summary>${esc(x.summary)}</summary>
      ${x.prompt ? `<p class="example-prompt"><span>${lang === "en" ? "Prompt" : "Polecenie"}</span> ${esc(x.prompt)}</p>` : ""}
      ${x.intro ? `<p>${esc(x.intro)}</p>` : ""}
      ${x.groups.map((g) => `<h4>${esc(g.h)}</h4><ul>${g.items.map(([n, d]) => `<li><strong>${esc(n)}</strong>: ${esc(d)}</li>`).join("")}</ul>`).join("\n      ")}
    </details>`;

  const moreCards = more
    .map(
      (m) => `<li class="more-item">
  <h3 class="more-title">${m.icon ? `<img src="${m.icon}" alt="" width="40" height="40" loading="lazy">` : ""}${esc(pick(m.title, lang))}</h3>
  <div class="more-body">
    <p>${esc(m[lang])}</p>
    ${plain(m.tags)}
    ${m.shots ? `<ul class="more-shots" role="list" style="--cols: ${m.shotCols ?? (m.shots.length > 5 ? 3 : m.shots.length)}${m.shotCols === 1 ? "; --colw: 1fr" : ""}${m.shotRatio ? `; --ratio: ${m.shotRatio}` : ""}">${m.shots
      .map((s) => `<li><a href="${s.src}"><img src="${s.w ? s.src : hasSmall(s.src) ? small(s.src) : s.src}"${s.w ? srcset(s.src, s.w, m.shotCols === 1 ? "(max-width: 860px) 100vw, 40rem" : "180px") : ""} alt="${esc(pick(s.alt, lang))}" width="${s.w || 240}" height="${s.h || 180}" loading="lazy" decoding="async"></a></li>`)
      .join("")}</ul>` : ""}
    ${m.details ? detailsBox(m.details[lang], lang) : ""}
  </div>
  <p class="more-links">${linkButtons(m.links, t, "text-link")}</p>
</li>`
    )
    .join("\n");

  // No thumbnails here: both videos are already on the page as the hero and in the game rows.
  const pressCards = press
    .map(
      (v) => `<li class="press">
  <p class="press-views"><strong>${esc(v.views[lang])}</strong> <span>${t.views}</span></p>
  <div class="press-body">
    <h3 class="press-title">${esc(v.creator)}</h3>
    <p class="muted">${esc(v.subs[lang])} ${t.subs}. ${lang === "pl" ? "„" : "“"}${esc(v.title)}”, ${t.playing} ${esc(v.game)}.</p>
  </div>
  <a class="text-link press-link" href="https://www.youtube.com/watch?v=${v.id}" target="_blank" rel="noopener">${t.watch}<span class="sr-only">: ${esc(v.creator)}, ${esc(v.title)}</span>${icon.out}</a>
</li>`
    )
    .join("\n");

  const skillGroups = skills
    .map((g) => `<div class="skill-group"><dt>${esc(g[lang])}</dt><dd>${pick(g.items, lang).map(esc).join(", ")}</dd></div>`)
    .join("\n");

  const certGroups = certs
    .map((g) => {
      const cert = (c) => {
        const name = esc(typeof c.name === "string" ? c.name : c.name[lang]);
        if (c.items) return `${name}: ${c.items.map(cert).join(", ")}`;
        return c.url ? `<a href="${esc(c.url)}" target="_blank" rel="noopener">${name}</a>` : name;
      };
      return `<div class="skill-group"><dt>${esc(g[lang])}</dt><dd><ul class="cert-list" role="list">${g.items.map((c) => `<li>${cert(c)}</li>`).join("")}</ul></dd></div>`;
    })
    .join("\n");
  const certBadges = certs
    .flatMap((g) => g.items.flatMap((c) => c.items || [c]).filter((c) => c.badge))
    .map((c) => `<li><a href="${esc(c.url)}" target="_blank" rel="noopener"><img src="${c.badge}" alt="${esc(typeof c.name === "string" ? c.name : c.name[lang])}" width="88" height="88" loading="lazy"></a></li>`)
    .join("");

  const contactLinks = [
    ["Studio", site.links.studio, "piegeon.de"],
    ...(site.links.itch ? [["itch.io", site.links.itch, site.links.itch.replace(/^https?:\/\//, "").replace(/\/$/, "")]] : []),
    ["LinkedIn", site.links.linkedin, "linkedin.com/in/albert-cynarzewski"],
    [lang === "en" ? "YouTube (trailers)" : "YouTube (zwiastuny)", site.links.youtube, "@Piegeon-Studios"],
    ...(site.links.playDev ? [["Google Play", site.links.playDev, "Piegeon"]] : []),
  ]
    .map(([k, href, label]) => `<li><span class="contact-k">${k}</span><a href="${href}" target="_blank" rel="noopener">${label}${icon.out}</a></li>`)
    .join("\n");

  const jsonld = {
    "@context": "https://schema.org",
    "@type": "Person",
    name: site.name,
    jobTitle: t.role,
    email: `mailto:${site.email}`,
    url: site.url,
    image: `${site.url}/assets/img/albert.webp`,
    address: { "@type": "PostalAddress", addressLocality: "Bydgoszcz", addressCountry: "PL" },
    sameAs: [site.links.studio, site.links.itch, site.links.linkedin, site.links.youtube].filter(Boolean),
  };

  return `${head(lang, { title: t.title, description: t.description, path: "/", pigeon: true })}
<body>
<script type="application/ld+json">${JSON.stringify(jsonld)}</script>
${header(lang, "/", true)}
<main id="main">
  <section class="hero">
    <div class="wrap">
      <div class="hero-top">
        <h1 class="hero-name"><span>Albert</span> <span class="sheen">Cynarzewski</span></h1>
        <div class="hero-text">
          <p class="hero-role">${t.role}</p>
          <p class="hero-pitch">${t.pitch}</p>
          <div class="hero-ctas">
            <a class="btn btn-accent" href="#games">${t.seeGames}</a>
            ${cv[lang] ? `<a class="btn btn-ghost" href="${cv[lang]}" download="Albert_Cynarzewski_CV_${lang.toUpperCase()}.pdf">${t.downloadCv}</a>` : ""}
            <a class="btn btn-ghost" href="#contact">${t.contact}</a>
          </div>
          <p class="hero-loc muted">${t.location}</p>
        </div>
      </div>
      <figure class="hero-video">
        <div class="window">
          <div class="screen-bar" aria-hidden="true">
            <span class="dots"><i></i><i></i><i></i></span>
            <span class="screen-title">Every Second You Get Older</span>
            <span class="hud-age">${t.hudAge} <b data-age>+0s</b></span>
          </div>
          <a class="hero-shot" href="${heroHref}"><img src="/assets/img/every-second-you-get-older/shot-1.webp"${srcset("/assets/img/every-second-you-get-older/shot-1.webp", 1280, "(max-width: 1240px) 100vw, 1180px")} alt="${esc(t.heroAlt)}" width="1280" height="720" fetchpriority="high" decoding="async"></a>
          <ul class="hud" role="list" aria-label="${lang === "en" ? "Highlights" : "Najważniejsze liczby"}">
            ${t.stats.map((s) => `<li><span class="hud-value">${esc(s.value)}</span> <span class="hud-label">${esc(s.label)}</span></li>`).join("\n            ")}
          </ul>
        </div>
        <figcaption class="muted">${esc(t.heroCaption)} <a class="text-link" href="${heroHref}">${t.viewProject}</a></figcaption>
      </figure>
    </div>
  </section>

  <section id="games" class="section">
    <div class="wrap">
      <div class="section-head"><h2>${t.featuredTitle}</h2><p class="muted">${t.featuredLead}</p></div>
      <ul class="featured" role="list">
${featured}
      </ul>
    </div>
  </section>

  <section id="more" class="section">
    <div class="wrap">
      <div class="section-head"><h2>${t.moreTitle}</h2><p class="muted">${t.moreLead}</p></div>
      <ul class="more" role="list">
${moreCards}
      </ul>
    </div>
  </section>

  <section id="featured-in" class="section">
    <div class="wrap">
      <div class="section-head"><h2>${t.pressTitle}</h2><p class="muted">${t.pressLead}</p></div>
      <ul class="press-list" role="list">
${pressCards}
      </ul>
    </div>
  </section>

  <section id="about" class="section">
    <div class="wrap about">
      <div class="about-text">
        <img class="about-photo" src="/assets/img/albert.webp" alt="${esc(site.name)}" width="480" height="600" loading="lazy" decoding="async">
        <h2>${t.aboutTitle}</h2>
        ${about[lang].map((p) => `<p>${esc(p)}</p>`).join("\n        ")}
      </div>
      <div class="about-skills">
        <h2>${t.skillsTitle}</h2>
        <dl>
        ${skillGroups}
        </dl>
        <h2>${t.certsTitle}</h2>
        <ul class="cert-badges" role="list">${certBadges}</ul>
        <dl>
        ${certGroups}
        </dl>
      </div>
    </div>
  </section>

  <section id="contact" class="section contact">
    <div class="wrap contact-inner">
      <div class="contact-main">
        <h2>${t.contactTitle}</h2>
        <p class="muted">${t.contactLead}</p>
        <div class="email-row">
          <a class="email" href="mailto:${site.email}">${site.email}</a>
          <button class="btn btn-ghost btn-sm copy" type="button" data-copy="${site.email}" data-done="${t.copied}">${t.copy}</button>
        </div>
      </div>
      <div class="contact-side">
        <ul class="contact-links" role="list">
${contactLinks}
          <li><span class="contact-k">${lang === "en" ? "Location" : "Lokalizacja"}</span><span>${t.location}</span></li>
        </ul>
      </div>
    </div>
  </section>
</main>
${footer(lang)}`;
}

// ---------- project page ----------

function projectPage(lang, p, i) {
  const t = ui[lang];
  const c = p[lang];
  const path = `/projects/${p.slug}/`;
  const prev = projects[(i - 1 + projects.length) % projects.length];
  const next = projects[(i + 1) % projects.length];

  const media = p.video
    ? `<div class="window">${liteYT(p.video, `${p.title}: ${c.pitch}`, t, { eager: true })}</div>`
    : `<div class="window"><div class="project-cover">${cover(p, lang, true)}</div></div>`;

  const gallery = p.gallery.length
    ? `<section class="block"><h2>${t.screenshots}</h2><ul class="gallery${p.gallery[0].h > p.gallery[0].w ? " gallery-tall" : ""}" role="list">${p.gallery
        .map((g) => `<li><a href="${g.src}"><img src="${g.src}"${srcset(g.src, g.w, "(max-width: 860px) 100vw, 1200px")} alt="${esc(pick(g.alt, lang))}" width="${g.w}" height="${g.h}" loading="lazy" decoding="async"></a></li>`)
        .join("")}</ul></section>`
    : "";

  const code = snippet(p.slug, p.codeParts);
  const codeNote = p.codeNote ? pick(p.codeNote, lang) : "";
  const codeBlock = code
    ? `<section class="block code-block"><h2>${t.codeTitle}</h2>${codeNote ? `<p>${esc(codeNote)}</p>` : ""}
      <figure class="code">
        <figcaption><span class="code-file">${esc(code.file)}</span><span class="muted">${esc(code.lang)} · ${code.ranges ? t.codeRange(code.ranges, code.total) : t.codeShown(code.shown, code.total)}</span></figcaption>
        <div class="code-scroll"><pre><code>${code.html}</code></pre></div>
        <div class="code-fade" aria-hidden="true"></div>
        <p class="code-more">${t.codeMore}</p>
      </figure></section>`
    : "";

  const highlights = p.highlights && p.highlights.length
    ? `<section class="block"><h2>${t.highlights}</h2><ul class="highlights" role="list">${p.highlights
        .map((h) => `<li><figure><img src="${h.src}" alt="${esc(pick(h.alt || h.caption, lang))}" loading="lazy" decoding="async">${h.caption ? `<figcaption class="muted">${esc(pick(h.caption, lang))}</figcaption>` : ""}</figure></li>`)
        .join("")}</ul></section>`
    : "";

  return `${head(lang, { title: `${p.title} | Albert Cynarzewski`, description: `${c.pitch} ${c.role}`.slice(0, 158), path })}
<body>
${header(lang, path, false)}
<main id="main" class="project">
  <div class="wrap">
    <a class="back" href="${pageUrl(lang, "/")}#games">${icon.back} ${t.backHome}</a>
    <header class="project-head">
      <p class="feat-meta">${metaLine(p, t)}</p>
      <h1>${esc(p.title)}</h1>
      <p class="project-pitch">${esc(c.pitch)}</p>
      ${plain(p.platforms, "feat-stack", " / ")}
    </header>
    <div class="project-media">${media}</div>
    <div class="project-grid">
      <div class="project-main">
        <section class="block"><h2>${t.myRole}</h2><p>${esc(c.role)}</p></section>
        <section class="block"><h2>${t.challenge}</h2><p>${esc(c.challenge)}</p></section>
        <section class="block"><h2>${t.built}</h2><ul class="bullets">${c.built.map((b) => `<li>${esc(b)}</li>`).join("")}</ul></section>
        ${p.reviews ? `<section class="block"><h2>${t.reviewsTitle}</h2><ul class="quotes" role="list">${p.reviews
          .map((q) => `<li><blockquote lang="en">“${esc(q)}”</blockquote></li>`)
          .join("")}</ul><p class="muted">${t.reviewsNote}</p></section>` : ""}
        ${codeBlock}
      </div>
      <aside class="project-side">
        <section class="block"><h2>${t.result}</h2><ul class="results" role="list">${c.result
          .map((r) => `<li><span class="result-value">${esc(r.value)}</span><span class="result-label">${esc(r.label)}</span></li>`)
          .join("")}</ul></section>
        ${p.links.length ? `<section class="block"><h2>${t.links}</h2><div class="link-row">${linkButtons(p.links, t)}</div></section>` : ""}
        <section class="block"><h2>${t.stack}</h2>${plain(p.stack)}</section>
      </aside>
    </div>
    ${highlights}
    ${gallery}
    <nav class="pager" aria-label="${lang === "en" ? "More projects" : "Inne projekty"}">
      <a href="${pageUrl(lang, `/projects/${prev.slug}/`)}">${icon.back} ${esc(prev.title)}</a>
      <a href="${pageUrl(lang, `/projects/${next.slug}/`)}">${esc(next.title)} ${icon.arrow}</a>
    </nav>
  </div>
</main>
${footer(lang)}`;
}

// ---------- 404 ----------

function notFound() {
  const t = ui.en;
  return `${head("en", { title: "Not found | Albert Cynarzewski", description: t.description, path: "/" }).replace(
    "<head>",
    '<head>\n<meta name="robots" content="noindex">'
  )}
<body>
${header("en", "/", false)}
<main id="main" class="project">
  <div class="wrap notfound">
    <h1>404</h1>
    <p>${t.notFound} / ${ui.pl.notFound}</p>
    <p><a class="btn btn-accent" href="/">${t.backHome}</a> <a class="btn btn-ghost" href="/pl/">${ui.pl.backHome}</a></p>
  </div>
</main>
${footer("en")}`;
}

// ---------- write everything ----------

const paths = ["/", ...projects.map((p) => `/projects/${p.slug}/`)];

for (const lang of LANGS) {
  write(`${prefix(lang).slice(1)}/index.html`.replace(/^\//, ""), home(lang));
  projects.forEach((p, i) => write(`${prefix(lang).slice(1)}/projects/${p.slug}/index.html`.replace(/^\//, ""), projectPage(lang, p, i)));
}
write("404.html", notFound());

const today = new Date().toISOString().slice(0, 10);
write(
  "sitemap.xml",
  `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">
${paths
  .flatMap((p) =>
    LANGS.map(
      (lang) => `  <url>
    <loc>${site.url}${pageUrl(lang, p)}</loc>
    <lastmod>${today}</lastmod>
    <xhtml:link rel="alternate" hreflang="en" href="${site.url}${pageUrl("en", p)}"/>
    <xhtml:link rel="alternate" hreflang="pl" href="${site.url}${pageUrl("pl", p)}"/>
  </url>`
    )
  )
  .join("\n")}
</urlset>
`
);
write("robots.txt", `User-agent: *\nAllow: /\n\nSitemap: ${site.url}/sitemap.xml\n`);
write(".nojekyll", "");

console.log(`Built ${paths.length * LANGS.length + 1} pages.`);
