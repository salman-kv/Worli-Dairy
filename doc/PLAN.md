# Worli Dairy app: build plan

## Research summary
- Worli Dairy sells A2 desi-cow milk in glass bottles, plus ghee, butter and paneer. It has an Odoo web shop and no consumer app that we could find.
- Site offers to mirror: ₹99 3-day trial, 10% off a 1-month plan, daily or alternate-day plans.
- Competitor app reviews (Provilac, Country Delight, Milkbasket) complain about orders "marked delivered" that were not. So proof of delivery and a clear wallet ledger are central.
- Glass bottles make empty-bottle return a core feature.

## Decisions
- Flutter, one app, three roles chosen at login. Admin lives inside the app.
- Firebase Spark (free): Auth, Firestore, Hosting. No Cloud Functions.
- Razorpay is mocked behind a `PaymentGateway` interface, so a real checkout can be swapped in.
- MVC with BLoC: Model = data classes and repositories, View = widgets, Controller = BLoC.
- Pure rules in `lib/core` (IST time, cutoff, lockout, wallet, offers) with unit tests.

## What Spark cannot do (to state in the README)
| Brief says | On Spark we do |
|---|---|
| Razorpay order and signature verified on server | Mocked checkout. Documented cut. |
| Rider lockout enforced on server | Firestore security rule compares `request.time` (server clock) with 7:00 IST, so changing the phone clock does nothing. |
| No double charge | Deterministic document ids plus Firestore transactions: one deduction per customer per day. |
| Offers and streaks computed on server | Computed in the app inside a transaction and checked by security rules where possible. Weaker than a real server. Documented. |
| Photo uploads | Cloud Storage needs a paid plan now, so photos are compressed and stored in Firestore. |

## Login
Mock OTP `123456`. The phone number becomes a Firebase email/password account, so the uid is stable and rules can read the user's role.

## Folder layout
```
lib/
  core/          IST time, order rules, wallet rules, offer rules, theme
  models/        Product, Subscription, Wallet entry, Stop, Offer...
  repositories/  All Firestore reads and writes
  features/
    auth/  consumer/  rider/  admin/
      bloc/ (controller)   view/ (screens)
```

## Build order
1. Core rules and tests (started: cutoff and lockout done).
2. Firebase setup, seed data (6 products, 20 customers, 2 riders, 7 days history).
3. Consumer: catalogue, subscription, skip/pause, wallet, calendar.
4. Rider: route, load summary, deliver / not delivered, offline queue.
5. Admin: products, demand sheet, delivery status, settings.
6. Offers and streaks.
7. Extras: bottles, complaints, CSV export.
8. README, business answers, APK, web hosting, screen recording.
