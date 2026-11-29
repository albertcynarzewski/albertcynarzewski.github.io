# albertcynarzewski.github.io

Game developer portfolio of Albert Cynarzewski. Plain HTML/CSS/JS on GitHub Pages, English + Polish.

## Edit content
1. Change text, links and projects in `scripts/content.mjs`.
2. Run `node scripts/build.mjs` (Node 18+). It regenerates every page, `sitemap.xml` and `robots.txt`.
3. Commit and push. GitHub Pages serves the files as they are.

## Adding assets
- **Screenshots / covers**: WebP in `assets/img/<project-slug>/`, then set `cover`, `gallery` or `highlights` in `content.mjs`.
- **Code sample**: put your script in `scripts/snippets/<project-slug>.lua` (or `.cs`, `.py`). That folder is git-ignored; only the first half (max 40 lines) is written into the page.
- **CV**: `assets/cv-en.pdf` and optionally `assets/cv-pl.pdf`. The Download CV button appears once the file exists.
- **Showreel**: set `site.hero.showreel` to the YouTube video ID.
