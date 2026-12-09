# Manual test checklist

Web: https://worli-dairy-173f5.web.app (or the APK). OTP for everyone: `123456`.
On the login screen the "Demo accounts" chips sign in with one tap.

| Role | Phone |
|---|---|
| Consumer, active | 9000000001 (Aarav Mehta) |
| Consumer, new | 9000000099 |
| Rider | 9100000001 (Ravi Kumar), 9100000002 (Suresh Patil) |
| Admin | 9200000001 |

**Before testing the rider:** the lockout is 7:00 AM IST, so outside 5-7 AM open stops show "Not delivered: missed delivery window". Sign in as admin, **Settings**, set the lockout to 11:59 PM, press **Save settings**. Set it back to 7:00 AM afterwards.

## Consumer (9000000001)

- [ ] OTP sign-in works; wrong OTP is refused
- [ ] Home: wallet balance, "covers about N days", today's status, tomorrow card, streak, bottles due, offers
- [ ] Shop: catalogue with unit and price; open a product page (photos, nutrition, delivery info)
- [ ] Subscribe wizard: frequency (every day, weekdays, weekends, every N days, custom days), bottles, plan length, start date, delivery location, review, confirm
- [ ] Delivery location: Account > Delivery address opens a map. Drag the map and the street address updates; search "Kamala Mills" jumps there; the target button uses the phone's GPS; a spot outside 25 km (search "Pune Railway Station") shows "Outside our delivery area" and Confirm stays off; Confirm saves the address and pin, and the profile row and wizard show the map
- [ ] A customer whose profile has an address but no pin cannot pass the wizard's location step until they pin it
- [ ] Add once: one-time add-on for tomorrow (for example 1 curd)
- [ ] Orders calendar: each day shows delivered, skipped or not delivered; tap a day for details
- [ ] Skip tomorrow before 8 PM: stop leaves the plan, message is clear
- [ ] After 8 PM IST: skip, quantity change and add-on say "applies from the day after tomorrow" (change the cutoff in admin Settings to test now)
- [ ] Pause for a date range (vacation)
- [ ] Change quantity; cancel a plan
- [ ] Delivery instructions (Account): ring bell, leave at door, hang on gate
- [ ] Wallet: statement shows a line for each delivery, recharge, offer and reward
- [ ] Wallet: monthly statement
- [ ] Recharge with UPI (`success@razorpay`) and with a card (a card ending `0000` is declined)
- [ ] Recharge of ₹500 or more shows the saving **before** you pay; wallet shows the bonus line afterwards
- [ ] Low balance (under 2 days of milk) shows a warning
- [ ] Streak card: milestones 7, 30, 90; claim button gives wallet credit once only
- [ ] Complaint with a photo (spoilt, leaked, missed)
- [ ] Delivered notification card after the rider marks Delivered
- [ ] Account tab: name, phone, today's counts and the dairy times; Sign out asks first

## Consumer, new (9000000099)

- [ ] No subscription: empty state and a way to start
- [ ] Subscribe: "First 7 days at ₹1" offer is shown and applied once
- [ ] Offer cannot be used a second time

## Rider (9100000001)

- [ ] Sign in: same look as the consumer app, with Route, Map, Tomorrow and Account tabs; the navy card shows delivered of total, pending, not delivered and the time left before the lockout
- [ ] Route: the first open stop is marked "Next stop"; each stop has address, items, quantity and instructions
- [ ] Load summary: total units of each product to pick up
- [ ] Map tab: numbered pins match the Route tab, the line follows roads, the top shows stops, km and minutes; tap a pin or a name chip to choose a stop; Navigate opens Google Maps to that stop's exact coordinates; the Google Maps button opens the whole round; the fit button shows the whole route; a delivered stop turns into a green tick
- [ ] Navigate opens the stop in Maps; Call opens the phone app with the customer number
- [ ] Mark Delivered: GPS and time are saved as proof (photo is optional)
- [ ] Record bottles collected at a stop
- [ ] Mark Not delivered with a reason (customer unavailable, gate locked, address not found)
- [ ] Reorder stops
- [ ] Tomorrow tab shows the next day's route
- [ ] Done list shows the delivered and not-delivered counts
- [ ] After the lockout time: open stops move to one "missed (window closed)" list with no Delivered button and the customer is not charged; Add reason records the real reason
- [ ] Offline: turn on airplane mode, mark a stop, see "waiting to sync", turn it off, it syncs once and the customer is charged once
- [ ] Mark the same stop twice (two devices): charged only once
- [ ] Account tab: name, phone, today's counts and the dairy times; Sign out asks first

## Admin (9200000001)

- [ ] Home: delivered / pending / not-delivered counts per route, updating live as the rider works
- [ ] Tomorrow's demand: total per product, locked after the cutoff, Export CSV
- [ ] Products: add, edit price, mark active or inactive (inactive hides from the consumer shop)
- [ ] Customers: list with plan and wallet; manual credit and debit (reason is required); a customer page shows the pinned delivery location on a small map and its distance from the hub
- [ ] Riders: add a rider, move a customer to another route, see the route
- [ ] Offers: create, edit, schedule (start and end), switch off; usage count and total discount per offer
- [ ] Complaints: resolve, refund to wallet
- [ ] Reports: daily revenue and not-delivered rate
- [ ] Settings: change the 8 PM cutoff and the 7 AM lockout, press Save

## Cross-role flow (the screen-recording flow)

1. [ ] Consumer skips tomorrow
2. [ ] Rider's Tomorrow tab no longer shows that customer
3. [ ] Admin demand sheet total drops by that quantity
4. [ ] Consumer recharges ₹2,000 via UPI; saving shown first, bonus on the statement

## Time zone

- [ ] Change the phone or computer time zone: the cutoff, lockout and dates still follow IST
