# App Store submission — WASHIT and WASHIT Partner

Everything App Store Connect asks for, ready to paste. Bundle ids stay
`com.daddycarwash.customer` and `com.daddycarwash.washer` (D154).

## URLs (both apps)

| Field | Value |
|---|---|
| Support URL | https://www.washit.me/support |
| Marketing URL | https://www.washit.me |
| Privacy Policy URL | https://www.washit.me/privacy |
| Terms (EULA) | Standard Apple EULA, or https://www.washit.me/terms (customer) and https://www.washit.me/partner-terms (partner) |
| Account deletion (for Google Play too) | https://www.washit.me/delete-account |

Contact: dailycarwashcomp@gmail.com · Copyright: © 2026 WASHIT

## WASHIT (customer app)

- **Name:** WASHIT — if taken, `WASHIT: Car Wash at Home`
- **Subtitle (30):** Doorstep car wash in Mumbai
- **Category:** Lifestyle (secondary: Utilities) · **Age rating:** 4+ (no objectionable content)
- **Promotional text:** Book a car wash at your address in a minute. A trained washer comes to your car — you stay where you are.
- **Keywords (100):** car wash,car cleaning,doorstep,home,mumbai,foam wash,detailing,interior,ceramic,washer,car care
- **Description:**

  WASHIT brings the car wash to your car. No queues and no drive to a wash centre — book a slot, and a trained washer comes to where your car is parked anywhere in Greater Mumbai.

  • Pick a wash: from a quick foam wash to interior and full detailing, priced for your car before you book.
  • Choose your address and a time slot that suits you.
  • See who is coming, and follow them on the map as they head to you.
  • Start and finish codes mean a job is only done when you say it is.
  • Before-and-after photos of every wash.
  • Pay in cash when it is finished, and get an invoice in the app.
  • Free cancellation up to 2 hours before your slot.
  • Available in English and Hindi.

## WASHIT Partner (washer app)

- **Name:** WASHIT Partner
- **Subtitle (30):** Wash jobs for WASHIT washers
- **Category:** Business · **Age rating:** 4+
- **Keywords:** washer,car wash jobs,partner,mumbai,earn,washit
- **Description:**

  WASHIT Partner is the app for washers who work with WASHIT, the doorstep car wash service in Mumbai.

  • Apply in the app with your mobile number, the vehicle you travel on and the areas you want to work in.
  • Once WASHIT verifies and approves you, receive job offers near you and accept the ones you can do.
  • Get directions to each job, start and finish it with the customer's codes, and take before-and-after photos.
  • See your jobs and what you have earned.

## App Privacy (nutrition label)

No tracking, in either app — no analytics, advertising or crash-reporting SDKs. Everything below is
**linked to the user**, **not used for tracking**.

**WASHIT**

| Data type | Purpose |
|---|---|
| Contact Info → Name, Email Address, Phone Number | App Functionality |
| Location → Precise Location | App Functionality (placing the address pin, only while choosing it) |
| User Content → Photos or Videos | App Functionality (before/after photos of the customer's car) |
| User Content → Customer Support | App Functionality, Customer Support |
| Purchases → Purchase History | App Functionality |
| Identifiers → User ID | App Functionality |

**WASHIT Partner**

| Data type | Purpose |
|---|---|
| Contact Info → Name, Phone Number | App Functionality |
| Location → Precise Location | App Functionality (shared with the customer while on a job) |
| User Content → Photos or Videos | App Functionality (job photos) |
| Identifiers → User ID | App Functionality |
| Financial Info → Other Financial Info | App Functionality (earnings) |

## Export compliance

Both apps set `ITSAppUsesNonExemptEncryption = NO`: HTTPS only, no custom encryption.

## App Review notes

Paste into "Notes" and fill in the sign-in details. **Before submitting, create both demo
accounts** (below) and check they work on a phone.

> WASHIT is a doorstep car wash service in Mumbai, India. Customers book a wash at their address; a
> washer (using our separate WASHIT Partner app) travels to the car. This is a physical service
> paid in cash on completion, so no in-app purchase applies (guideline 3.1.3(e)).
>
> Sign-in is by mobile number and one-time code. Please use this demo account, which is set up as a
> Firebase test number, so no SMS is sent:
> Phone: +91 ________ · Code: ______
>
> The demo account already has a car and an address in Mumbai, inside our service area, so a
> booking can be made from anywhere: Home → Book → choose a wash → choose the saved car and address
> → pick any slot → pay in cash → Confirm.
>
> Account deletion: Account tab → Delete account.
> Location is used only while placing the address pin and is optional — the address can be typed.
>
> The apps are built and published for WASHIT by its developer, Omee Ganatra, with WASHIT's
> permission.

For **WASHIT Partner**:

> WASHIT Partner is for washers who work with WASHIT. New washers apply in the app and are approved
> by WASHIT before they receive jobs. This demo account is already approved:
> Phone: +91 ________ · Code: ______
>
> Job offers arrive when a customer books; the Jobs tab shows them. Account deletion: Account →
> Delete account.

### Making the demo accounts

1. Firebase console → DCWash → Authentication → Sign-in method → Phone → **Phone numbers for
   testing**: add two numbers with fixed codes (one for each app). Reuse the existing customer test
   number if it already has a car and an address in Mumbai.
2. Customer: sign in to WASHIT with the first number; add a car and a Mumbai address.
3. Washer: sign in to WASHIT Partner with the second number, give a name, and **Apply**.
4. Ops console → Washers → that washer → **Verify and approve**.

## Screenshots

App Store Connect requires 6.9-inch iPhone screenshots (1320 × 2868), which the iPhone 17 Pro Max
simulator produces. Five per app: home, choosing a wash, booking review, tracking, completed job
with photos; for the partner app: jobs, offer, job in progress, photos, earnings.
