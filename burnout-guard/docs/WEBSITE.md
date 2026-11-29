# The Burnout Guard website

A small free website, hosted on GitHub Pages, with the pages both app stores ask
for:

| Page | Address once live |
| --- | --- |
| Home | https://avgeropoulos.github.io/sp-ceb-llD3stroyer/ |
| Privacy Policy | .../privacy.html (the app's Privacy link points here) |
| Terms of Use | .../terms.html (the app's Terms link points here) |
| Support | .../support.html (use as the store "Support URL") |
| Research | .../research.html (every finding in the app, with sources) |

## Before it goes public, fill in

- `content/site.json`: `legalName` (your company or your own name) and
  `governingLaw` (your state). These appear in the Terms and Privacy Policy.
- `content/links.json`: `supportEmail` and `teamsEmail`.
- `content/founder.json`: the founder's real name and story.

The build lists anything still left as a placeholder.

## Turning it on (once)

1. In GitHub, open the repository's Settings > Pages. Under "Build and
   deployment", set Source to **GitHub Actions**. It's free for public
   repositories.
2. Merge this branch into master. The "Burnout Guard (website and content)"
   workflow builds and publishes the site. It runs again whenever
   `site/`, `content/` or the research changes on master.
3. Optional, for app content updates: add the `CONTENT_SIGNING_KEY` secret (see
   CONTENT-UPDATES.md). Without it, the website is still published.

## Editing

- The page text is in `site/*.html`.
- Values such as names, emails and prices placeholders come from `content/`.
- The research page is generated from `evidence/evidence.json`.
- To preview locally, run `python3 tools/build_site.py /tmp/site` and open
  `/tmp/site/index.html` in a browser.

The Privacy Policy and Terms were drafted to match exactly what the apps do.
Have a lawyer review them before launch, especially the liability and
governing-law sections.
