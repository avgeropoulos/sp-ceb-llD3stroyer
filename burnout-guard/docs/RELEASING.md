# Releasing to Google Play and the App Store

## Google Play

### Once
1. **Developer account.** Create a Google Play Console developer account
   ($25 one-time) and create the app with package name `com.burnoutguard.app`.
2. **Upload key secrets.** An upload key was created for you in this session.
   Its files are in a temporary folder, so save them now:
   - `/tmp/claude-0/-home-user-sp-ceb-llD3stroyer/668c9b4d-de2c-5d3b-acea-8bb42116761c/scratchpad/burnout-guard-upload.p12.base64.txt`
   - `/tmp/claude-0/-home-user-sp-ceb-llD3stroyer/668c9b4d-de2c-5d3b-acea-8bb42116761c/scratchpad/burnout-guard-upload-password.txt`

   In GitHub, go to Settings > Secrets and variables > Actions and add two
   repository secrets:
   - `ANDROID_UPLOAD_KEYSTORE_BASE64`: the whole text of the .base64.txt file
   - `ANDROID_UPLOAD_KEYSTORE_PASSWORD`: the text of the password file

   Keep a private copy too, for example in a password manager. With Google Play
   App Signing (the default), Google holds the real signing key, so a lost
   upload key can be reset through Play Console support.
3. **Store setup.** Set up the subscription, store listing and forms using
   `docs/STORE-LISTING.md` and `android/README.md`.

### Each release
1. In GitHub, go to Actions > "Burnout Guard (Android release for Google Play)"
   > Run workflow. Enter the version (for example 1.0) and run it.
2. When it finishes, download `BurnoutGuard-<version>-play-bundle` from the
   run's page and unzip it to get `app-release.aab`.
3. In Play Console, go to Testing > Internal testing (start there) > Create new
   release, upload the .aab, and roll it out. Promote it to Production when
   you're happy.

Test builds (from GitHub, with the self-update banner) and Play builds are
separate. They use different keys, so a phone can't switch from one to the
other without uninstalling. Export your check-ins first if you need them.

## Apple App Store

This needs a Mac with Xcode, an Apple Developer Program membership
($99 a year), and the app created in App Store Connect with the two
subscriptions from `README.md`.

1. Open `BurnoutGuard.xcodeproj`. Under Signing & Capabilities, choose your
   team and keep the bundle ID `com.burnoutguard.app` (or change it to match
   App Store Connect).
2. Product > Archive, then Distribute App > App Store Connect > Upload.
3. In App Store Connect, add the build to TestFlight to try it on your iPhone
   (TestFlight keeps it up to date for you), then submit for review using
   `docs/STORE-LISTING.md`.
