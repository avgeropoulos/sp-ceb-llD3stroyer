# The simplest, cheapest way to run this under HIPAA

This is a plain-language guide for the person who owns the business. It is not legal advice, and no
software makes a company "HIPAA compliant" by itself: compliance is what you do, written down. What
the software can do is make the list of things you have to do short and nearly free. Sources are at
the end.

## The idea in one paragraph

You cannot make HIPAA go away, but you can make it small. Keep patient identifiers out of the system
by design. Send the AI nothing your customers' staff typed. Keep the one database you do have on a
host that signs a HIPAA agreement for free. Accept a Business Associate Agreement (BAA) with each
clinic at sign-up. Then do the short list of paperwork HIPAA asks of every vendor, using the free
government tools.

## Who needs an agreement with whom

| Between | Agreement? | Cost | Why |
|---|---|---|---|
| Each clinic and you | **Yes**, a BAA | Free: it is part of sign-up, and the app records who accepted it and when | Clinic staff type information about patients into your system. Identifiers are removed, but staff can slip, automatic removal can miss an unusual name, and each request carries dates. Treat what you store as protected health information (PHI). |
| You and your hosting company | **Yes**, a BAA | Free at Amazon Web Services and Google Cloud; you accept it online | HHS says a cloud provider that stores PHI is a business associate even if the data is encrypted and it has no key. There is no way around this one, so use a host that makes it free. |
| You and the AI provider | **Not needed** in the default setup | – | The AI is given billing codes and menu choices only (see below). Nothing anyone typed is sent to it. |
| You and your email provider | Not needed | – | Emails carry sign-in links, reference numbers, insurer names and "days waiting". No clinical text and no patient details. |
| You and Stripe | Not needed | – | Stripe sees the clinic's name and the admin's email, to bill your subscription. |
| You and Presidio (optional) | None | Free | It is open-source software running on your own server. Nothing leaves it. |

## What the AI is given

The default is `AI_INPUT=codes`:

- **Sent:** the CPT/HCPCS code, ICD-10 codes, the insurer and plan type picked from a list, whether
  the request is standard or expedited, and for an appeal the denial reason picked from a list.
- **Never sent:** the clinical justification, the service description, an insurer name someone
  typed, or any note. Each value is rebuilt from scratch and checked against a code format or a
  fixed list before it leaves, so free text cannot ride along.
- The AI writes the framework of the letter with a marked gap. The clinic's own summary is put into
  that gap **on your server**, after the AI has finished.

This is why the product does not depend on an agreement with the AI provider. The trade-off is that
the AI cannot write around the patient's facts; it supplies the structure, the wording for that
service and diagnosis, and the checklist of documents payers usually want.

If you later want the AI to see the (de-identified) summary too, see "Richer AI letters" below.

## What the software already does for you

- No field exists for a patient name, date of birth or member ID. Names, dates, phone numbers, IDs,
  addresses and emails typed by mistake are detected and removed before anything is saved, and staff
  confirm on every request that it contains no identifiers.
- Patient details are added to a letter in the staff member's own browser at print time. They are
  never sent to your server.
- Free, automatic HTTPS (the included Caddy setup gets and renews the certificate).
- Encrypted daily backups, with a restore command.
- Personal accounts, salted password hashes, two-factor sign-in (required for operators, and a
  clinic can require it for everyone), automatic sign-out, and each clinic's data kept separate.
- An activity log for every clinic, and a full data export at any time.
- **Operator console › HIPAA readiness**: a checklist that shows what the server can verify about
  itself, lets you record the things only a person can confirm (with date and name), and prints the
  whole list for your records.

## Your to-do list

Most of this is one afternoon. Tick each item off in **Operator console › HIPAA readiness**.

1. **Pick a host that signs a BAA for free, and accept it before any clinic signs up.**
   - *Google Cloud:* in the console, open IAM & Admin, choose your project, and use "Review and
     Accept" for the BAA. Compute Engine (their virtual servers) is a covered product. Its free tier
     includes one very small server (e2-micro, in the Oregon, Iowa or South Carolina regions) with
     30 GB of disk; check the cost estimate the console shows you before relying on that.
   - *Amazon Web Services:* accept the BAA in AWS Artifact, then use EC2 (Amazon Lightsail is not on
     AWS's HIPAA-eligible list).
   - This app and the HTTPS proxy together used about 50 MB of memory in testing, so the smallest
     server is enough until you add the optional Presidio detector (about 750 MB more).
2. **Turn on disk encryption** for the server's disk and snapshots. It is a free setting.
3. **Get a domain name** and point it at the server. This is the one cost you cannot avoid
   (typically a few dollars a year).
4. **Start the service.** On the server, run `sudo bash scripts/server-setup.sh`. It installs what
   is needed, asks for your site address and support email, starts everything with HTTPS, and
   creates your own account. It shows a backup passphrase once: keep it in a password manager,
   because without it the backups cannot be opened, by anyone.
5. **Sign in** with the temporary password it shows, choose your own, and turn on two-factor
   sign-in under Account. New clinics cannot sign themselves up until you open sign-up.
6. **Publish your agreements.** Copy the three starters from `legal/templates/` into `legal/`, fill in
   the blanks, and read every line. The BAA starter is built around what the HIPAA rules say such a
   contract must contain; compare it with the free sample wording HHS publishes. A page is only
   published once no blank is left in it.
7. **Do a security risk assessment** with the free SRA Tool from HHS and keep the report. HIPAA
   requires a risk analysis, and it is the first thing a regulator asks for. Repeat it yearly.
8. **Write short policies and name a security officer** (it can be you): who may access what, how
   devices are protected, what happens when someone leaves, and how you would respond to a breach.
9. **Train everyone with access** using the free HHS material, and keep a dated note of who was
   trained.
10. **Keep a copy of the backups off the server** (turn on your host's automatic disk snapshots, which
    fall under the BAA you already accepted) and **restore one as a test**: `npm run restore`.

If patient information is ever exposed, you must tell the affected clinic without unreasonable delay
and no later than 60 days after you discover it. Your BAA will usually promise much sooner.

## What it costs

| Item | Cost |
|---|---|
| This software, HTTPS certificate, encrypted backups, Presidio | $0 |
| BAA with Google Cloud or AWS | $0 (you pay only for the server) |
| The server | $0 on Google Cloud's free tier if it stays within the allowance; otherwise the price of a small virtual server |
| Risk assessment tool and training material (HHS) | $0 |
| BAA with each clinic | $0 |
| Domain name | a few dollars a year |
| AI drafting | optional, pay per use; with it off, letters come from the built-in template |
| A healthcare lawyer reading your three documents | optional, and the best money you can spend here |

## What cannot be made free or automatic

- **The hosting BAA.** Encrypting the data yourself does not remove the need for it.
- **The paperwork** in steps 7 to 9. Nobody can do your risk assessment for you, but the free tool
  asks the questions one by one.
- **Claims.** There is no official HIPAA certification, so never advertise "HIPAA certified" or
  "HIPAA compliant". Say what the product does: no patient names stored, nothing typed is sent to the
  AI, BAA at sign-up.
- **Larger clinics** may ask you to sign their BAA instead of yours, or to fill in a security
  questionnaire. The "Always on in the software" list in the readiness checklist is written for that.
- State privacy laws can add requirements on top of HIPAA.

## Richer AI letters (optional, later)

- **Send the de-identified summary too:** set `AI_INPUT=deidentified`. In production this only takes
  effect with a second detector running beside the built-in rules. The free one is Presidio:
  set `COMPOSE_PROFILES=presidio` and `DEID_PROVIDER=presidio`. In a test against the real Presidio
  engine with invented names the built-in rules do not know, the rules alone removed 1 of 7 and rules
  plus Presidio removed 6 of 7. Better, not perfect, which is why codes-only is the default.
  Presidio sometimes takes a drug brand name for a person; a clinic can list such words under
  Account › Clinic settings so they are never removed.
- **Use an AI provider under a BAA.** Anthropic does offer a BAA for its API, but after reviewing the
  use case with its sales team rather than at the click of a button. Amazon Bedrock is on AWS's
  HIPAA-eligible list and would fall under the AWS BAA; check on AWS's own page that the specific
  model you want is covered before relying on it. Neither is needed for the default setup.

## What was and was not tested

Tested here, with invented data only: the automated test suite; the Docker setup end to end (the
app, HTTPS through Caddy using its local certificate, sign-in over HTTPS, the encrypted backup written
automatically, a restore, the wrong-passphrase refusal); and the Presidio detector against the real
Presidio engine, including refusing to save anything when Presidio is stopped.

Not tested here: a real domain with a Let's Encrypt certificate (it needs a public address), live AI
drafting (no API key in the test environment), live Stripe, real email delivery, and AWS Comprehend
Medical. The image was built with the proxy certificate of the test environment added; build it once
on your own server before relying on it.

## Sources

- HHS, de-identification guidance (Safe Harbor, free text and "actual knowledge"):
  <https://www.hhs.gov/hipaa/for-professionals/privacy/special-topics/de-identification/index.html>
- HHS, cloud providers that hold only encrypted data are still business associates:
  <https://www.hhs.gov/hipaa/for-professionals/faq/2076/if-a-csp-stores-only-encrypted-ephi-and-does-not-have-a-decryption-key-is-it-a-hipaa-business-associate/index.html>
- HHS, sample business associate agreement provisions:
  <https://www.hhs.gov/hipaa/for-professionals/covered-entities/sample-business-associate-agreement-provisions/index.html>
- HHS, electronic business associate contracts are acceptable:
  <https://www.hhs.gov/hipaa/for-professionals/faq/247/are-business-associate-contracts-in-electronic-form-acceptable/index.html>
- HHS/ONC, free Security Risk Assessment Tool:
  <https://www.healthit.gov/topic/privacy-security-and-hipaa/security-risk-assessment-tool>
- HHS, training material: <https://www.hhs.gov/hipaa/for-professionals/training>
- Google Cloud, HIPAA and accepting the BAA:
  <https://docs.cloud.google.com/docs/security/compliance/hipaa> and
  <https://support.google.com/cloud/answer/6329727>
- Google Cloud, free tier: <https://docs.cloud.google.com/free>
- AWS, HIPAA-eligible services and the BAA:
  <https://aws.amazon.com/compliance/hipaa-eligible-services-reference/> and
  <https://aws.amazon.com/compliance/hipaa-compliance/>
- Anthropic, BAAs for commercial customers:
  <https://privacy.claude.com/en/articles/8114513-business-associate-agreements-baa-for-commercial-customers>

The government and vendor pages above were read through web search summaries, not opened directly,
so check the current wording before you rely on a detail, especially prices and free-tier terms.
