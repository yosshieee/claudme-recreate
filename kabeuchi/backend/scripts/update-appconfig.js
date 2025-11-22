import admin from 'firebase-admin';
import { readFileSync } from 'fs';

const serviceAccount = JSON.parse(
  readFileSync(new URL('../kabeuchi-backend-firebase-key.json', import.meta.url))
);

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function updateAppConfig() {
  const docRef = db.collection('appConfig').doc('default');

  await docRef.set({
    freeTrialCount: 20,
    monthlyLimit: 100,
    subscriptionPrice: 500,
    subscriptionProductId: 'com.tomogaku.kabeuchi.premium.monthly',
    planVersion: 'v1',
    updatedAt: new Date().toISOString()
  });

  console.log('✅ appConfig updated successfully');
  const doc = await docRef.get();
  console.log('📋 Current config:', doc.data());
  process.exit(0);
}

updateAppConfig().catch(err => {
  console.error('❌ Error:', err);
  process.exit(1);
});
