// Fills Firestore with dummy data: products, 20 customers (+1 new account),
// 2 riders, 1 admin, offers, today's routes and 7 days of delivery history.
//
// Emulator:  set FIRESTORE_EMULATOR_HOST=localhost:8080 and GCLOUD_PROJECT=demo-worli
// Real project: set GOOGLE_APPLICATION_CREDENTIALS to a service account key file
//               and GCLOUD_PROJECT=worli-dairy-173f5
//
// All names, phone numbers and addresses are made up.

import { initializeApp } from 'firebase-admin/app';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';

initializeApp({ projectId: process.env.GCLOUD_PROJECT || 'demo-worli' });
const db = getFirestore();

// ---------- IST day helpers (same idea as lib/core/ist_time.dart) ----------
const IST_MS = 5.5 * 60 * 60 * 1000;
const istToday = () => new Date(Date.now() + IST_MS);
const dayId = (d) => d.toISOString().slice(0, 10);
const addDays = (d, n) => new Date(d.getTime() + n * 86400000);
const today = istToday();
const todayId = dayId(today);
const tomorrowId = dayId(addDays(today, 1));
// Moment (as a real instant) at hh:mm IST on a day id.
const at = (id, h, m) => Timestamp.fromMillis(Date.parse(`${id}T00:00:00Z`) + (h * 60 + m) * 60000 - IST_MS);

// ---------- products ----------
const milkCopy = {
  description: 'Pure A2 milk from indigenous Indian cows, bottled the same morning it is milked. Naturally rich and creamy, it is delivered non-pasteurised and minimally processed so it keeps its fresh farm taste. Boil it before use, for tea, coffee, curd or a glass at bedtime.',
  tags: ['Single Origin', 'Non Pasteurised', 'No Additives & Preservatives'],
  nutrition: 'Energy: 62 kcal\nProtein: 3.2 g\nFat: 3.8 g\nCarbohydrates: 4.7 g\nCalcium: 120 mg',
  deliveryInfo: 'Delivered in a glass bottle between 5 and 7 AM. Keep empty bottles ready for the rider to collect. Please refrigerate and boil the milk once it arrives.',
};
const products = [
  { id: 'milk500', name: 'Desi A2 Milk', unit: '500 ml', price: 60, category: 'milk', active: true, ...milkCopy },
  { id: 'milk1l', name: 'Desi A2 Milk', unit: '1 L', price: 115, category: 'milk', active: true, ...milkCopy },
  {
    id: 'curd', name: 'A2 Curd', unit: '400 g', price: 70, category: 'curd', active: true,
    description: 'Thick, mildly tangy curd set at home-style temperatures from fresh A2 milk. Nothing is added except a live culture, so it tastes the way curd used to. Good with meals, in raita or as a base for lassi.',
    tags: ['Single Origin', 'Live Culture', 'No Additives & Preservatives'],
    nutrition: 'Energy: 60 kcal\nProtein: 3.5 g\nFat: 3.3 g\nCarbohydrates: 4.5 g\nCalcium: 120 mg',
    deliveryInfo: 'Delivered in a sealed glass jar between 5 and 7 AM. Keep empty jars ready for the rider. Store in the fridge and finish within 3 days.',
  },
  {
    id: 'paneer', name: 'A2 Buffalo Paneer', unit: '200 g', price: 150, category: 'paneer', active: true,
    description: 'Soft, fresh paneer made in small batches from buffalo milk. It is pressed lightly so it stays moist and crumbles or cubes cleanly. Ready for bhurji, curries, tikka or a quick sandwich.',
    tags: ['Small Batch', 'Made Fresh', 'No Preservatives'],
    nutrition: 'Energy: 265 kcal\nProtein: 18 g\nFat: 20 g\nCarbohydrates: 3 g\nCalcium: 200 mg',
    deliveryInfo: 'Delivered chilled in a sealed pack between 5 and 7 AM. Keep it in the fridge and use within 3 days of delivery.',
  },
  {
    id: 'ghee', name: 'A2 Bilona Ghee', unit: '400 ml', price: 840, category: 'ghee', active: true,
    description: 'Golden ghee made the traditional bilona way: curd is set, churned into butter and slowly heated. The result is a grainy texture and a warm, nutty aroma. Use it for tadka, rotis, sweets or a spoonful on rice.',
    tags: ['Bilona Method', 'Single Origin', 'No Additives & Preservatives'],
    nutrition: 'Energy: 900 kcal\nFat: 100 g\nSaturated fat: 62 g\nProtein: 0 g\nCarbohydrates: 0 g',
    deliveryInfo: 'Delivered in a glass jar between 5 and 7 AM along with your milk. Keep the jar closed and away from direct sunlight. It stays good for months at room temperature.',
  },
  {
    id: 'butter', name: 'A2 White Butter', unit: '200 g', price: 150, category: 'butter', active: true,
    description: 'Fresh white butter churned from cultured A2 cream. It is unsalted and unprocessed, with a soft, creamy taste. Spread it on parathas, melt it over vegetables or use it to make ghee at home.',
    tags: ['Unsalted', 'Hand Churned', 'No Additives & Preservatives'],
    nutrition: 'Energy: 720 kcal\nFat: 80 g\nSaturated fat: 50 g\nProtein: 0.8 g\nCarbohydrates: 0.5 g',
    deliveryInfo: 'Delivered chilled between 5 and 7 AM. Keep it in the fridge and use within 15 days of delivery.',
  },
  {
    id: 'lassi', name: 'Mango Lassi', unit: '200 ml', price: 45, category: 'milk', active: false,
    description: 'A chilled lassi made from fresh curd and ripe mango pulp. Lightly sweetened and smooth, it is made in small batches. A cool drink for warm afternoons.',
    tags: ['Made Fresh', 'No Preservatives'],
    nutrition: 'Energy: 85 kcal\nProtein: 2.8 g\nFat: 2.5 g\nCarbohydrates: 12 g\nSugar: 10 g',
    deliveryInfo: 'Delivered chilled in a glass bottle between 5 and 7 AM. Keep empty bottles ready for the rider. Drink within 2 days.',
  },
];
const price = Object.fromEntries(products.map((p) => [p.id, p]));

// ---------- people ----------
const names = [
  'Aarav Mehta', 'Diya Shah', 'Kabir Nair', 'Ishita Rao', 'Vihaan Joshi', 'Ananya Iyer', 'Reyansh Kulkarni',
  'Myra Desai', 'Arjun Patil', 'Saanvi Menon', 'Advait Pillai', 'Kiara Sawant', 'Vivaan Gupta', 'Aditi Shetty',
  'Ayaan Bhatt', 'Navya Reddy', 'Rohan Chavan', 'Tara Kapoor', 'Dev Malhotra', 'Zoya Khan',
];
const buildings = ['Shiv Sagar Estate', 'Lotus Court', 'Sea Breeze Apts', 'Annie Besant Heights', 'Poonam Residency'];
// Where each seeded customer's door is (made up, but all on land around Worli, Lower
// Parel and Mahalaxmi). They follow route order, so each rider's round makes sense.
const doors = [
  [19.0112, 72.8210], [19.0128, 72.8222], [19.0150, 72.8212], [19.0172, 72.8198], [19.0190, 72.8195],
  [19.0140, 72.8250], [19.0118, 72.8240], [19.0100, 72.8252], [19.0085, 72.8230], [19.0100, 72.8156],
  [19.0050, 72.8309], [19.0041, 72.8275], [18.9977, 72.8314], [18.9870, 72.8285], [18.9825, 72.8242],
  [18.9987, 72.8126], [19.0105, 72.8199], [19.0096, 72.8208], [19.0264, 72.8342], [19.0420, 72.8381],
];
const instructionsList = [
  'Ring the bell once', 'Leave at the door', 'Hang the bag on the gate', 'Do not ring the bell, baby sleeping',
  'Call on arrival', 'Leave with the security guard',
];

const staff = [
  { phone: '9200000001', name: 'Dairy Admin', role: 'admin' },
  { phone: '9100000001', name: 'Ravi Kumar', role: 'rider' },
  { phone: '9100000002', name: 'Suresh Patil', role: 'rider' },
];

// Plan for each customer: subscriptions and a target wallet balance.
// weekdays: 1 = Monday ... 7 = Sunday
const plans = names.map((_, i) => {
  const n = i + 1;
  const sub = [{ productId: n % 3 === 0 ? 'milk1l' : 'milk500', qty: 1 + (n % 2), frequency: 'daily', weekdays: [] }];
  if (n % 4 === 0) sub.push({ productId: 'curd', qty: 1, frequency: 'alternate', weekdays: [] });
  if (n % 5 === 0) sub.push({ productId: 'paneer', qty: 1, frequency: 'weekdays', weekdays: [6] });
  return { subs: sub, balance: 600 + ((n * 137) % 1400) };
});
// Showcase accounts and edge cases.
plans[0] = { // 9000000001: active sub, healthy wallet, running streak
  subs: [{ productId: 'milk500', qty: 1, frequency: 'daily', weekdays: [] },
         { productId: 'curd', qty: 1, frequency: 'alternate', weekdays: [] }],
  balance: 1850,
};
plans[4].balance = 90; // low balance warning
plans[11].balance = -60; // negative: a failed payment
plans[2].subs = [{ productId: 'milk500', qty: 1, frequency: 'alternate', weekdays: [] }]; // alternate days
plans[3].subs = [{ productId: 'milk1l', qty: 1, frequency: 'weekdays', weekdays: [1, 3, 5] }]; // Mon Wed Fri

// ---------- schedule logic (same as lib/core/schedule_rules.dart) ----------
function qtyOn(sub, id) {
  if (id < sub.startDay) return 0;
  if (sub.skippedDays?.includes(id)) return 0;
  if (sub.pauseFrom && id >= sub.pauseFrom && id <= sub.pauseTo) return 0;
  const d = new Date(`${id}T00:00:00Z`);
  const wd = d.getUTCDay() === 0 ? 7 : d.getUTCDay();
  if (sub.frequency === 'weekdays' && !sub.weekdays.includes(wd)) return 0;
  if (sub.frequency === 'alternate') {
    const diff = Math.round((d - new Date(`${sub.startDay}T00:00:00Z`)) / 86400000);
    if (diff % 2 !== 0) return 0;
  }
  return sub.qty;
}

async function commitInChunks(ops) {
  for (let i = 0; i < ops.length; i += 400) {
    const batch = db.batch();
    ops.slice(i, i + 400).forEach((op) => op(batch));
    await batch.commit();
  }
}

async function main() {
  console.log(`Seeding for IST today = ${todayId}`);
  // Start clean so leftovers from earlier testing (extra add-ons, skips, ledger lines) never remain.
  for (const c of ['subscriptions', 'addons', 'deliveries', 'ledger', 'offerUsage', 'complaints', 'riderStatus', 'offers', 'products']) {
    await db.recursiveDelete(db.collection(c));
  }
  const ops = [];
  const set = (ref, data) => ops.push((b) => b.set(ref, data));

  set(db.doc('config/settings'), {
    cutoffHour: 20, cutoffMinute: 0, lockoutHour: 7, lockoutMinute: 0, offlineGraceMinutes: 60,
  });
  products.forEach(({ id, ...p }) => set(db.doc(`products/${id}`), p));

  // Offers
  const offerBase = { startDay: dayId(addDays(today, -30)), endDay: dayId(addDays(today, 120)), active: true };
  set(db.doc('offers/trial7'), {
    ...offerBase, name: 'First 7 days at ₹1', type: 'trialPrice', trialDays: 7, trialDayPrice: 1,
    newCustomersOnly: true, perCustomerLimit: 1, minRecharge: 0, bonus: 0,
    description: 'New subscribers pay just ₹1 a day for their first 7 days of milk.',
  });
  set(db.doc('offers/bonus2000'), {
    ...offerBase, name: '₹100 bonus on ₹2,000', type: 'rechargeBonus', minRecharge: 2000, bonus: 100,
    newCustomersOnly: false, perCustomerLimit: 3, trialDays: 0, trialDayPrice: 0,
    description: 'Recharge your wallet with ₹2,000 or more and get ₹100 extra.',
  });
  set(db.doc('offers/bonus500'), {
    ...offerBase, name: '₹30 bonus on ₹500', type: 'rechargeBonus', minRecharge: 500, bonus: 30,
    newCustomersOnly: false, perCustomerLimit: 2, trialDays: 0, trialDayPrice: 0,
    description: 'Top up ₹500 or more and get ₹30 extra.',
  });

  // Staff
  staff.forEach((s) => set(db.doc(`users/${s.phone}`), {
    name: s.name, role: s.role, address: '', lat: null, lng: null, instructions: '', riderId: '', routeSeq: 0,
    balance: 0, bottlesDue: 0, joinedOn: todayId,
    trialOfferId: '', trialDayPrice: 0, trialFrom: '', trialTo: '',
  }));

  // The brand new account with no subscription
  set(db.doc('users/9000000099'), {
    name: 'New Customer', role: 'consumer', address: 'Flat 101, Lotus Court, Worli, Mumbai', lat: 19.0110, lng: 72.8185,
    instructions: '', riderId: '9100000001', routeSeq: 99, balance: 0, bottlesDue: 0, joinedOn: todayId,
    trialOfferId: '', trialDayPrice: 0, trialFrom: '', trialTo: '',
  });

  // Customers
  const startDay = dayId(addDays(today, -8)); // history starts 8 days ago
  for (let i = 0; i < names.length; i++) {
    const n = i + 1;
    const phone = `900000${String(n).padStart(4, '0')}`;
    const riderId = n <= 10 ? '9100000001' : '9100000002';
    const plan = plans[i];
    const subs = plan.subs.map((s, k) => ({ ...s, id: `${phone}_s${k}`, customerId: phone, startDay, skippedDays: [], pauseFrom: null, pauseTo: null, newQty: null, newQtyFrom: null, active: true }));

    // Edge cases: a customer on vacation, one who skipped tomorrow.
    if (n === 7) { subs[0].pauseFrom = todayId; subs[0].pauseTo = dayId(addDays(today, 5)); }
    if (n === 8) subs[0].skippedDays = [tomorrowId];

    // 7 days of history: today-7 ... today-1, then compute the wallet from it.
    let spent = 0;
    const history = [];
    for (let back = 7; back >= 1; back--) {
      const id = dayId(addDays(today, -back));
      const lines = [];
      subs.forEach((s) => {
        const q = qtyOn(s, id);
        if (q > 0) lines.push({ productId: s.productId, name: `${price[s.productId].name} ${price[s.productId].unit}`, qty: q, price: price[s.productId].price, category: price[s.productId].category });
      });
      if (!lines.length) continue;
      const amount = lines.reduce((t, l) => t + l.qty * l.price, 0);
      // One missed delivery for a few customers (gate locked), never for the showcase account.
      const missed = n !== 1 && n % 6 === 0 && back === 3;
      history.push({ id, lines, amount, missed });
      if (!missed) spent += amount;
    }

    set(db.doc(`users/${phone}`), {
      name: names[i], role: 'consumer', riderId, routeSeq: i % 10 + 1,
      address: `Flat ${100 + n * 7}, ${buildings[i % buildings.length]}, Worli, Mumbai`,
      lat: doors[i][0], lng: doors[i][1],
      instructions: instructionsList[i % instructionsList.length],
      balance: plan.balance, bottlesDue: n % 4, joinedOn: startDay,
      trialOfferId: '', trialDayPrice: 0, trialFrom: '', trialTo: '',
    });
    subs.forEach(({ id, ...s }) => set(db.doc(`subscriptions/${id}`), s));

    // Wallet: an opening recharge sized so the final balance equals the target.
    set(db.doc(`ledger/recharge_seed_${phone}`), {
      customerId: phone, type: 'recharge', amount: plan.balance + spent, note: 'Wallet recharge (UPI)', at: at(startDay, 10, 0),
    });
    for (const h of history) {
      const delId = `${h.id}_${phone}`;
      set(db.doc(`deliveries/${delId}`), {
        day: h.id, customerId: phone, riderId, status: h.missed ? 'notDelivered' : 'delivered',
        reason: h.missed ? 'Gate locked' : '', lines: h.lines, amount: h.missed ? 0 : h.amount, discount: 0,
        paymentFailed: false, bottlesCollected: 0, lat: 19.0176, lng: 72.8172, photo: null,
        clientAt: at(h.id, 6, 10 + (n % 30)), serverAt: at(h.id, 6, 11 + (n % 30)),
      });
      if (!h.missed) {
        set(db.doc(`ledger/charge_${delId}`), {
          customerId: phone, type: 'delivery', amount: -h.amount, note: `Delivery ${h.id}`, at: at(h.id, 6, 10 + (n % 30)),
        });
      }
    }
  }

  await commitInChunks(ops);
  console.log(`Done: ${products.length} products, ${names.length + 1} customers, 2 riders, 1 admin, 3 offers.`);
  console.log('Logins (OTP 123456): consumer 9000000001, new consumer 9000000099, riders 9100000001 / 9100000002, admin 9200000001');
}

main().catch((e) => { console.error(e); process.exit(1); });
