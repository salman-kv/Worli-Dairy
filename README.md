# Worli Dairy

A daily milk subscription app with three roles: **Consumer**, **Rider** and **Admin**. It is one Flutter app (Android APK and web) on one shared Firebase backend. All data is dummy. Payments are a mock of Razorpay test mode (see "What I cut").

## Logins (OTP for everyone: `123456`)

| Role | Account state | Phone |
|---|---|---|
| Consumer | Active subscription, wallet ₹1,850, running 7-day streak, 7 days of history | `9000000001` |
| Consumer | New account, no subscription | `9000000099` |
| Rider | Has a route for today (10 customers) | `9100000001` |
| Rider | Second route | `9100000002` |
| Admin | Full access | `9200000001` |

On the login screen, the "Demo accounts" chips sign you in with one tap. Any other valid 10-digit number creates a new consumer account.

**Links:** Web app (all three roles, admin panel included): https://worli-dairy-173f5.web.app · APK: _to add_ · Screen recording: _to add_

> **Testing tip.** The rider lockout is 7:00 AM IST, so at other times the rider's open stops show "Not delivered: missed delivery window". That is the required behaviour. To test marking Delivered, sign in as admin, open **Settings** and move the lockout time later (for example 11:59 PM). It is enforced by the server rules, not by the app.

## How it works

```
lib/
  core/          Pure rules (no Flutter, no Firebase): IST time, cutoff, lockout,
                 schedule, wallet, offers, streaks. Unit tested.
  models/        Plain data classes (Product, Subscription, Delivery...).
  repositories/  All Firestore reads and writes. The "model" layer.
  features/
    auth/ consumer/ rider/ admin/
      cubit/     Controller: holds state, talks to repositories.
      view/      Screens (widgets). They only show state and send actions.
firestore.rules  Security rules. They act as the server (see below).
tools/seed/      Script that loads dummy data.
```

**MVC with BLoC.** Model = `models/` + `repositories/`. View = widgets in `view/`. Controller = a Cubit or Bloc in `cubit/` (from `flutter_bloc`). Sign-in uses a Bloc with events; the other screens use Cubits to keep the code short.

**One source of truth.** A day's deliveries are never stored as a list. They are *computed* from subscriptions, skips, pauses and add-ons by `ScheduleRules` and `StopBuilder`. The consumer calendar, the rider's route and the admin demand sheet all call the same code on the same Firestore data. So when a customer skips tomorrow, the stop leaves the route and the demand total drops straight away.

**Wallet.** A balance field plus an append-only `ledger`. Every change is a Firestore batch that writes a ledger line with a *stable id* and moves the balance. A delivery's charge id is `charge_<day>_<phone>`, a recharge's is `recharge_<paymentId>`, a milestone reward's is `reward_<phone>_<days>`. Ledger lines cannot be updated, and a second create with the same id is refused, so marking a stop twice, syncing an offline action twice, or repeating a callback can never charge or credit twice.

**Offline (rider).** Firestore keeps a local copy and queues writes. Each action is one batch with stable ids, so syncing it again changes nothing. The route shows "waiting to sync" until the server confirms.

**Time.** Everything uses IST (UTC+5:30) through `IstTime`, whatever the phone's time zone. Days are text like `2026-12-09`.

### Free Firebase plan: what is enforced where

The free plan has no server code (Cloud Functions need a paid plan), so `firestore.rules` is the server.

| Requirement | How it is done |
|---|---|
| 7 AM lockout not beatable by changing the phone clock | Rule uses `request.time`, the server clock, against the admin-set lockout. |
| Late offline sync (6:55 on phone, synced 7:20) | Accepted only under the conditions in answer 3 below. |
| No double charge | One delivery doc per stop, id `<day>_<phone>`, never updatable. Ledger is append-only with stable ids. |
| Rider may charge only what was delivered | Ledger charge must match the delivery written in the same batch. |
| No changes after the 8 PM cutoff | Rules refuse add-ons and skips for tomorrow after the cutoff. The app also says so before you try. |
| Offers, streaks, prices | **Calculated in the app** with the same tested functions the rules' limits match. Rules cap amounts and ids (for example a reward id and amount must match its milestone, and a customer can add only one offer use at a time, never past the offer's per-customer limit) but cannot re-calculate. A real production version would move this to Cloud Functions. |
| Razorpay | **Mocked.** See below. |

## What I cut

- **Real Razorpay checkout and server-side signature verification.** Needs a server to hold the key secret. Payments go through a `PaymentGateway` interface; `MockRazorpayGateway` mimics the test checkout (UPI and card, a card ending `0000` is declined). A real class can replace it without touching any other code.
- **Server-calculated offers and streaks** (no server on the free plan). Rules limit the damage; see above.
- **Push notifications.** The "delivered" notification is an in-app card.
- **Photo storage.** Cloud Storage needs a paid plan, so photos are compressed (about 600 px) and saved inside Firestore.
- **Referrals, levels and scratch cards, cash-on-delivery collection, rider leaderboard.**
- iOS build.

With one more week: move wallet, offers, streaks and the lockout into Cloud Functions, add real Razorpay with signature checks, push notifications through FCM, a rider leaderboard, and demand forecasting.

## Assumptions

- A customer can have several subscriptions; each is one product.
- A delivery is charged when the rider marks it Delivered. If the wallet cannot cover it, the milk is still delivered (it is already at the door), the balance goes negative, the customer is asked to recharge, and the streak resets.
- Empty glass bottles: every unit of milk delivered adds one bottle due; the rider records bottles collected.
- Quantity changes made after 8 PM apply from the day after tomorrow, and the app says so before saving.
- Vacation pause **freezes the streak**. It neither grows nor resets, because no delivery was due and nothing failed. Skipped days and days the dairy could not deliver behave the same. Only a failed payment resets the streak. This is fair to customers and cannot be gamed by pausing to dodge a reset, because pausing does not add to the streak either.
- Streak rewards: 7 days ₹20, 30 days ₹100, 90 days ₹300, paid as wallet credit, once each.
- New subscriptions use a six-step wizard: how often (every day, weekdays, weekends, every N days, custom days), bottles, plan length, start date, delivery location, review. Plan length gives a discount (1 month 10%, 3 months 15%, 6 months 20%) applied to the unit price; the plan ends on its own after the chosen days. A plan cancelled before its first delivery goes straight to Past.
- **Delivery location is picked on a map.** The customer moves the map under a fixed pin (or searches a place, or taps the GPS button), and the street address for that point is filled in and editable. The address text and the exact latitude and longitude are saved on the profile. Spots more than 25 km from the Worli hub are refused with a message. Customers from before this change have an address but no pin, so the wizard asks them to pin it before Next. Admin sees the pin on a small map in Customers and a pin icon in Riders.
- **The rider's Map tab** shows the round on a map: numbered pins that match the Route tab, the hub, the road route through the stops still to deliver with its distance and drive time, and a bottom card with Navigate and Call for the chosen stop. Navigate opens Google Maps with the customer's coordinates (turn by turn), and a button opens the whole round in Google Maps in one go. A stop without a pin falls back to searching the address text. The point the rider sees is exactly the point the customer chose.
- Each product has its own page (photos, description, nutrition, delivery info) with **Add once** and **Subscribe**.
- Screens show shimmer skeletons while data loads, and buttons show a small spinner while saving.

Not built: coupon codes, different bottle counts on different days, a "pay online now" choice when subscribing (payment is wallet-based), a Retry button on the consumer and admin error screens (the rider route has one), and extending a plan when the customer pauses.

### Map services

No API key or billing is needed. Tiles are OpenStreetMap (`flutter_map`), address search and reverse lookup use OpenStreetMap Nominatim, and road routes use the public OSRM demo server. All three have fair-use limits meant for demos, so the search waits for a pause in typing and routes are cached. If a service is unreachable the app keeps working: the map still opens, the address can be typed, and the route line becomes a straight dashed line. A production build would use a paid maps provider (Google Maps Platform or Mapbox) behind the same `GeoService`.

## Run it

```powershell
cd app
flutter pub get
flutter test                                  # unit tests
flutter run -d chrome
flutter build apk --release
flutter build web
```

The app talks to the Firebase project in `lib/firebase_options.dart` by default.

Backend setup (Firebase project, once):
1. Create a Firebase project, enable **Authentication → Email/Password** and **Firestore**.
2. `cd app` then `flutterfire configure --project=<your-project-id>`.
3. `firebase deploy --only firestore:rules,hosting`.
4. Load dummy data: download a service account key, then
   `cd tools/seed; npm install; $env:GOOGLE_APPLICATION_CREDENTIALS="<key.json>"; $env:GCLOUD_PROJECT="<project-id>"; node seed.mjs`

Seed data: 7 products (one inactive), 21 customers, 2 riders, 1 admin, 3 offers, routes for today and 7 days of delivery history with matching wallet ledgers.

## Tests

`flutter test` covers: order cutoff (including exactly 8:00 PM, IST vs UTC, custom cutoff), rider lockout, late offline actions, schedules (daily, alternate, weekdays, skip, pause, quantity change), wallet low-balance and payment failure, offer eligibility, limits and discounts, and streaks and milestones.

## Where I used AI

I used Claude (Claude Code) throughout: researching Worli Dairy and similar apps, designing the architecture, writing the rules, repositories, security rules and seed script, and drafting the three role UIs, which I reviewed and edited. I can explain and change any part of it.

## Business questions

**1. A customer taps "skip tomorrow" at 8:05 PM. What should the app do, and why?**
Not skip tomorrow. The dairy locked tomorrow's orders at 8:00 PM and has already planned procurement and packed routes, so changing it would break the demand sheet or leave milk unsold. The app says plainly: "Tomorrow's order closed at 8:00 PM", and offers one tap to skip the day after tomorrow instead. The same rule applies to quantity changes and pauses, which start from the first open day. The 8:00 PM check uses server time in IST, so the phone clock cannot bypass it. Customers still get a fair option, and the dairy gets a stable plan.

**2. A rider marks a stop Not delivered. What happens to the wallet, the unsold milk and the notifications?**
Wallet: nothing is charged. The stop gets a record with the reason, and no ledger line is written. Milk: the reason decides. If the customer was unavailable or the gate was locked, the units go back to the hub for the same-day shop or donation and are counted in the wastage report. If the dairy failed (missed window, address not found), it is the dairy's loss and the stop is flagged. Notifications: the customer sees "We couldn't deliver today: reason. You were not charged" and can raise a complaint. Admin sees it live. Their streak is not reset.

**3. A rider marks Delivered offline at 6:55 and the phone syncs at 7:20. How do you decide without trusting the phone's clock?**
The server accepts it only if all of these hold: the phone says it was before 7:00; it reached the server within a grace window (60 minutes, set by admin); the phone's time is not in the future compared with the server; and it is not earlier than the last time the server saw this rider online, which the app records with a heartbeat that only works online. So winding the clock back is caught, and an old action cannot be replayed hours later. Each delivery also carries GPS and a photo as evidence. Anything outside the window becomes "missed delivery window" and is not charged.

**4. Beyond adding up subscriptions, how would you estimate tomorrow's demand more accurately?**
Start from the subscription total, then adjust with history. New sign-ups: a trial offer converts at a known rate, so count trials ending tomorrow and apply that rate. Vacations: already subtracted, but add the usual late additions after the cutoff. Add-ons: last four same-weekday averages, by area. Festivals and weekends: apply an uplift for curd, paneer, ghee and sweets-related items from last year's same festival, and a dip when offices or schools are closed. Weather and day of week matter for lassi and curd. Track forecast error per product, and keep a small buffer only for items that do not spoil quickly (ghee, butter), not for milk.

**5. Milk spoils within hours. Which feature does most to reduce wastage?**
The 8:00 PM order cutoff together with the live demand sheet. Because skips, pauses and quantity changes close at one fixed time and flow straight into the packing sheet, the dairy procures and bottles almost exactly what will be delivered, so there is little surplus to throw away. Next is the pause and skip flow: customers can drop a day with two taps instead of refusing the bottle at the door, which would waste it. The rider's reasons for failed deliveries then show where the leaks are.

**6. Which single metric tops the admin home screen, and why?**
"Delivered today: X of Y stops (%)". It sits on top of everything the business cares about: revenue (only delivered stops are charged), wastage (an undelivered bottle is spoiled milk), and customer trust (a missed morning is the main reason people leave). It updates live as riders work, so the admin can act before 7 AM, for example by calling a late rider or sending a spare one. The not-delivered count is shown right beside it with the reasons.

**7. Which offer or mechanic keeps customers subscribed most, and how do you stop abuse?**
The delivery streak with milestone rewards (7, 30 and 90 days), because it rewards staying and a failed payment resets it, which nudges people to keep the wallet topped up. Pausing freezes it, so travel does not punish loyal customers. Abuse: rewards are one per customer per milestone through a stable ledger id, so they cannot be paid twice. The ₹1 trial is limited to new customers, one use per customer, and is tied to a phone number and a delivery address. Admin can also see usage per offer. A production version would add device checks and limit one trial per address.

**8. What did you cut, and what would you build next with one more week?**
Cut: real Razorpay with server verification, server-calculated offers and streaks (free plan has no server), push notifications, referrals, levels, scratch cards, cash collection, a rider leaderboard and iOS. Next week: move the wallet, offers, streaks and the lockout into Cloud Functions so nothing depends on the app; add real Razorpay test checkout with signature verification and webhooks; push notifications for delivered and not delivered; a rider leaderboard for finishing before 7 AM; and demand forecasting from the history already stored.
