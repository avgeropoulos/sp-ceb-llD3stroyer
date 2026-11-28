# Updating the app without a store release

Research findings, articles, the founder's story, the Terms and Privacy links, the
team email and the "new version available" message all live in one content file.
Both apps carry a built-in copy, and check once a day for a newer one.

## What happens on the phone

- The app downloads `content.json` and its signature from `ContentConfig.url`
  (GitHub Pages for this repository by default). The request carries nothing
  about the user: no account, no device identifier, no check-in data.
- It uses the download only if the signature matches the public key built into
  the app, the version number is higher than what it has, and the file passes
  the same checks as the built-in copy. Otherwise it quietly keeps what it has.
- Settings > About shows the content version and has "Check for updates".
- App updates:
  - **Android** uses Google Play's own in-app update screen.
  - **iOS** can't update itself (Apple doesn't allow it), so when
    `content/app-version.json` says a newer version exists, Today shows a banner
    that opens the App Store.

## One-time setup (about 10 minutes)

1. **Save the signing key as a GitHub secret.**
   - The private key was created for you in this session at
     `/tmp/claude-0/-home-user-sp-ceb-llD3stroyer/668c9b4d-de2c-5d3b-acea-8bb42116761c/scratchpad/burnout-guard-content-signing-key.pem`.
     That folder is temporary, so copy the file's whole text now.
   - In GitHub, go to the repository's Settings > Secrets and variables > Actions >
     New repository secret. Name it `CONTENT_SIGNING_KEY` and paste the text.
   - Never commit this key or share it.
   - If it is lost, run `python3 tools/build_content.py --keygen new-key.pem`,
     put the printed public key into `ContentConfig` in both
     `Sources/BurnoutGuardCore/Content.swift` and
     `android/core/src/main/kotlin/com/burnoutguard/core/Content.kt`, and ship an
     app update. Phones keep the old key until they update.
2. **Turn on GitHub Pages:** Settings > Pages > Build and deployment > Source:
   GitHub Actions. On a private repository this needs a paid GitHub plan. If you
   host the file elsewhere instead, change `ContentConfig.url` in both apps.
3. **Fill in the store addresses** in `content/app-version.json`. The iOS App Store
   address is known once the app is created in App Store Connect.

## Publishing a change

1. Edit the files in `content/` (articles, founder, links, app versions) or
   `evidence/evidence.json` (research).
2. Run `python3 tools/build_content.py --bump`. This checks everything, raises
   the version, and updates the copies built into the apps.
3. Commit and merge to the default branch. The "Burnout Guard (publish content)"
   workflow signs the file and publishes it. Phones pick it up within a day, or
   right away with "Check for updates".

If the What if research inputs (`microbreaks-fatigue` and `breathwork-stress`
effect sizes) change, also update `LUNCH_D` and `BREATHING_D` in
`tools/reference_engines.py` and run it with `--write-golden`. The build tool
refuses to continue until they match.
