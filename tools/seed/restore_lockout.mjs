// Puts the rider lockout back to 7:00 AM IST after testing.
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
initializeApp({ credential: applicationDefault(), projectId: 'worli-dairy-173f5' });
await getFirestore().doc('config/settings').update({ lockoutHour: 7, lockoutMinute: 0 });
console.log('lockout restored to 07:00');
