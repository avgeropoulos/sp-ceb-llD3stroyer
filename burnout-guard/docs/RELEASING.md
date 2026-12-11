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

## Shiftbloom pricing: Monthly $3.99, Yearly $24.99, Lifetime $39.99

This changes Shiftbloom only (package and bundle `com.burnoutguard.nurse`). Don't touch
Burnout Guard's products. The app never has prices in its code: it shows the store's
localized price and reads the trial length from the store offer, so everything below
happens in the consoles. Set up the new product before you release the app build that
sells it; until then that build hides the row it can't load.

### Rules about existing subscribers

- **Apple:** when you add the new price, App Store Connect asks whether to preserve
  current prices for existing subscribers. Choose "preserve" to keep them on the old
  price; otherwise they move to the new one at their next renewal. Moving them to a
  lower price needs no consent. A price increase needs their consent in most cases,
  and Apple sends the notice. Look at this choice on the screen rather than relying on
  a default.
- **Google:** changing a base plan's price only affects new purchases. Existing
  subscribers stay on their old price (a "legacy price cohort") until you move them in
  Play Console (Subscriptions > the base plan > Migrate prices). Moving them to a lower
  price takes effect at their next renewal with no opt-in; a higher price needs their
  opt-in or Google's notice period.
- Check both companies' current price-change rules before you move anyone, as they
  change from time to time.

### App Store Connect (iOS)

1. **Lifetime.** Your app > Monetization > In-App Purchases > "+". Type
   **Non-Consumable**, reference name "Lifetime", product ID
   `com.burnoutguard.nurse.lifetime` (it must match exactly). Set the price to $39.99
   (Apple fills in other countries; review them). Add the localization: display name
   "Shiftbloom Lifetime", description "Full access for life, one payment." Leave
   Family Sharing off. Add a review screenshot of the paywall with the Lifetime row.
2. **Monthly price.** Subscriptions > the Shiftbloom group > Monthly
   (`com.burnoutguard.nurse.monthly`) > Subscription Prices > "+" > set $3.99, choose a
   start date, and choose whether existing subscribers keep their price (see above).
3. **Yearly price.** Same for Yearly (`com.burnoutguard.nurse.yearly`): $24.99.
4. **Yearly free trial.** On Yearly > Introductory Offers, end the current 7-day free
   offer and create a new one: type Free, duration **2 weeks**, for new subscribers, all
   countries. Monthly can keep its 7-day free offer. The app shows whatever length the
   store returns, so there is nothing to change in the code.
5. **Submit together.** A first in-app purchase has to be submitted with an app version:
   on the version page, under In-App Purchases and Subscriptions, add Lifetime before
   you submit for review. Paste the review notes in `docs/STORE-LISTING.md`.
6. **Test** in TestFlight with a sandbox account: buy Lifetime, delete and reinstall,
   Restore Purchases; buy Lifetime while subscribed and check the "still renews"
   message. In Xcode, `Config/ProductsNurse.storekit` already has the new prices and
   Lifetime for local testing.

### Play Console (Android)

1. **Lifetime.** Shiftbloom > Monetize with Play > Products > In-app products
   (called One-time products in newer consoles) > Create product. Product ID `shiftbloom_lifetime` (it can't be changed or reused
   later), name "Shiftbloom Lifetime", description "Full access for life, one payment.",
   price $39.99 (use "Set price" and review the converted prices). Activate it. The app
   acknowledges the purchase and never consumes it, so it stays owned.
2. **Monthly price.** Products > Subscriptions > `burnout_guard_premium` > base plan
   `monthly` > Edit price > $3.99. Choose whether to move existing subscribers (see
   above).
3. **Yearly price.** Same for base plan `yearly`: $24.99.
4. **Yearly free trial.** On base plan `yearly` > Offers, deactivate the 7-day free trial
   offer and add a new one: eligibility "New customer acquisition", one free phase of
   **14 days** (P2W). Leave the monthly offer as it is.
5. **Test** with a license tester on the internal testing track: buy Lifetime, check
   it survives a reinstall and Restore purchases, and try a slow test card to see the
   "Your purchase is pending" message. Refund a test purchase in Order management and
   check that access goes away on the next check.
6. **Price experiment (optional).** Price experiments (under Monetize with Play) can test the
   Lifetime price on a share of users. Run one test at a time; see "Pricing test" in
   `docs/STORE-LISTING.md`.

### After the change

- The website (`site/nurse.html`) lists the US prices and the 14-day trial. If you set
  different prices or trial lengths in the consoles, change it to match and rebuild.
- Update the subscription text in the store descriptions from `docs/STORE-LISTING.md`.
