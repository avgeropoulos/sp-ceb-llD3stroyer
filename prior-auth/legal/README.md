# Your legal documents

The service shows three documents to clinics: **Terms of Service**, **Privacy Policy** and a
**Business Associate Agreement (BAA)**. Clinics accept the Terms and the BAA when they sign up, and
the app records who accepted them and when.

Until you publish your own, each page shows a placeholder and the operator console lists it as
"to do".

## Publishing them (no extra hosting needed)

1. Copy a starter from `templates/` into this folder:
   `cp legal/templates/baa.md legal/baa.md` (and the same for `terms.md` and `privacy.md`).
2. Open the copy and replace every blank written `{{LIKE THIS}}` with your own details. Read every
   line and change anything that does not match how you really run the service.
3. Restart the app. The page appears at `/legal/baa` (or `/legal/terms`, `/legal/privacy`).

A document is only published once **no `{{blank}}` is left in it**, so a half-finished draft can
never go live by accident.

If you would rather host a document elsewhere, set `TERMS_URL`, `PRIVACY_URL` or `BAA_URL` instead
and the page redirects there.

The files use a small subset of Markdown: `#` headings, paragraphs, `-` bullet lists, `1.` numbered
lists and `**bold**`. Anything else is shown as plain text.

## About the starters

They are starting drafts written in plain English, not legal advice.

- `templates/baa.md` is built around the list of things a business associate contract must contain
  under 45 CFR 164.504(e), 164.314(a) and 164.410. The US Department of Health and Human Services
  publishes its own free sample wording; compare the two before you publish:
  <https://www.hhs.gov/hipaa/for-professionals/covered-entities/sample-business-associate-agreement-provisions/index.html>
- `templates/terms.md` and `templates/privacy.md` are ordinary software-subscription documents.

Having a healthcare lawyer read all three is worth the money when you can afford it, and some larger
clinics will ask you to sign their own BAA instead of yours.

## If you serve clinics in Florida

Two blanks matter more there (see "Starting in Florida" in `HIPAA.md`):

- **Breach notice (BAA section 5):** Florida gives a vendor no more than 10 days to tell the clinic,
  so write 10 or fewer.
- **Where PHI is kept (BAA section 8, and the Privacy Policy):** Florida requires clinics' patient
  information, backups included, to stay in the continental United States, a US territory or Canada.
  Write where your server really is; the operator console shows what was detected at setup.
