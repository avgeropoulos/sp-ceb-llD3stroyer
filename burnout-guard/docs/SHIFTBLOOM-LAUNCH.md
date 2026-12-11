# Shiftbloom: launch and growth plan

A working plan for selling Shiftbloom and getting it noticed. Anything that needs a
business decision is marked **Decide**. The store text is in STORE-LISTING.md, and the
in-app growth features are in SHIFTBLOOM-GROWTH.md.

## 1. Positioning

- **One line:** Burnout care for nurses, built around every shift.
- **Who it's for:** US hospital nurses (RN/LPN) on 12-hour shifts, nights, or rotating
  schedules. The secondary audience is nursing students in their last year and new grads,
  since early-career nurses report the most burnout.
- **Why it's different:** other apps do one of these things: scheduling (NurseGrid,
  Nursie), shift sleep (SleepShift, Timeshifter), or general calm (Headspace, Calm).
  Shiftbloom joins sleep, shifts, pay, licences and burnout care, with research a nurse
  can check, and everything stays on the phone.
- **The hook:** the free 2-minute burnout snapshot ("heavier than 96 of 100 US nurses")
  leads to a personal 12-week plan and then the paywall.

## 2. Store search (ASO)

- **App Store name:** "Shiftbloom: Nurse Burnout Care" (30 characters).
- **Subtitle:** "Calmer shifts, better sleep" (27 characters).
- **Keywords field** (100 characters, no spaces after commas, words not repeated from the
  name):
  `nurse,nursing,RN,night shift,12 hour,sleep,shift work,stress,self care,CE,license,overtime,NCLEX`
  - Keep "NCLEX" only if the app ever serves students. Otherwise swap it for "wellness".
  - Check the length in App Store Connect before saving.
- **Google Play:**
  - Title: "Shiftbloom: Nurse Burnout Care".
  - Short description: "Free burnout snapshot for nurses, a 12-week plan and sleep help for every
    shift." (80 characters)
  - The full description puts "nurse", "night shift", "burnout", "sleep" and
    "12-hour shifts" naturally in the first 3 lines.
- **Screenshots:** the captioned frames in store/shiftbloom/ (`python3
  tools/make_store_frames.py`). Put them in this order: snapshot, sleep, plan, grow,
  pick-up, licence, hard shift, research. The first 3 matter most, because most people
  never scroll further.
- **Feature graphic:** store/nurse-play-feature-graphic-1024x500.png.
- **Category:** Health & Fitness, with Medical as the secondary category if one is chosen.
  Don't pick Medical as the primary category: it invites medical-device questions.

## 3. Pricing and trial

- **Now:** $3.99 a month, $24.99 a year with a 14-day free trial, or Lifetime at $39.99
  paid once (was $6.99 and $59.99 with a 7-day trial). Console steps are in
  `docs/RELEASING.md`, and how to compare the plans is under "Pricing test" in
  `docs/STORE-LISTING.md`.
- **Decide: run a pricing test after the first ~200 trial starts.**
  - Option A is a 14-day trial. In RevenueCat's 2026 data, trials of 17 to 32 days
    converted best, so a longer trial is worth testing.
  - Option B is $79.99 a year with the same monthly price, so the yearly plan looks
    like a clearer saving.
  - Change one thing at a time. Use App Store Connect price tests or Play pricing
    experiments.
- **Decide: launch offer.** For example, 40% off the first year for the first month after
  launch, set up as an introductory offer in both stores, not in the app's code.
- **Free for everyone, always:** the snapshot, "After a hard shift", and the crisis line.
  Keeping these free builds trust and helps word of mouth.

## 4. Getting the first 1,000 nurses

Free channels first. Nurses trust other nurses.

1. **Nurse creators on TikTok and Instagram.** Offer 10 to 20 nurse creators
   (10k to 100k followers, ideally night-shift nurses) a free year through offer codes,
   with no script required.
   - Ask them to show the snapshot and the sleep plan for a real roster.
   - Tag every link with a campaign (App Store campaign links; Play UTM) so the store
     consoles show which ones worked.
2. **Reddit.** r/nursing, r/nightshift, r/newgradnurse and r/travelnursing.
   - Follow each subreddit's self-promotion rules.
   - Post something useful first: for example, the "46% of nurses have shift-related
     sleep problems" finding with the sleep-plan tips, and say plainly that you made the
     app.
3. **Facebook groups for nurses** (night-shift nurses, ICU, ER, travel nurses), with
   the same approach.
4. **Nursing schools and new-grad residency programmes.** Offer free codes to final-year
   students and new-grad cohorts. Early-career nurses carry the most burnout.
5. **Unions and professional groups** (state nurses associations, specialty
   organisations). Offer a member discount through offer codes, and a short talk:
   "Sleep around nights: what the research says".
6. **Product Hunt and indie press.** "Built with research you can check, no tracking" is
   a good story for privacy-minded tech press.
7. **The landing page** (site/nurse.html). Write one useful article a month, such as
   "How to sleep after a night shift" or "Is it burnout or just a bad week?", each
   ending with the free snapshot. These pages bring in search traffic over time.

## 5. In the app (SHIFTBLOOM-GROWTH.md)

- Review prompts appear only at happy moments: goal met, level up, or a milestone.
  They're never shown after a hard shift or on a low-mood day.
- A share card (the plant, level and streak, no health data) and "Invite a nurse friend".
- **Decide: a referral reward.** Apple and Google limit incentivised reviews, but they
  allow offer codes. A "give a friend a free month" programme needs codes handed out by
  hand at first.

## 6. Teams (business to business)

Hospitals spend on retention. The landing page and Settings already have "Bring
Shiftbloom to your team".

- **Offer:** $3 to $5 per nurse per month for a unit, with codes handed out by the wellbeing lead.
- **Privacy promise:** employers only ever see group summaries from nurses who opt in.
  That needs a small backend, which the app doesn't have yet. **Decide** before selling
  to teams.
- **First step:** a pilot with one unit, measuring sign-ups and the 30-day retention the
  store consoles show.

## 7. Measuring without tracking

The app has no analytics by design, so measure with what the stores give for free:
- **App Store Connect:**
  - impressions, product page views and conversion rate;
  - trial starts, trial-to-paid and retention;
  - campaign links.
- **Play Console:** store listing experiments (test screenshots and the short description),
  acquisition reports and subscription retention.
- **Reviews:** read every one, and answer every review under 4 stars within 2 days.

## 8. Before launch (checklist)

- [ ] Confirm "Shiftbloom" is free:
  - a USPTO trademark search (classes 9 and 44);
  - App Store and Play name availability;
  - the domain (shiftbloom.app or getshiftbloom.com).
- [ ] Register the domain and point the landing page at it, then update
  `content/nurse/links.json` `share`. The app picks this up through a content update.
- [ ] Fill in the placeholders: legal name, support email, teams email.
- [ ] Confirm the Copenhagen Burnout Inventory licence for commercial use.
- [ ] Add the repository secrets for signing, and turn on GitHub Pages.
- [ ] Create the products in both stores: monthly, yearly, Lifetime, the introductory
  trial and the launch offer.
- [ ] Prepare 50 offer codes for creators and 50 for nursing schools.
- [ ] Get 10 to 20 nurses through a TestFlight or Play internal test, and fix whatever
  confuses them.
