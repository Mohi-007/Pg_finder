const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

/**
 * Broadcasts a push notification to topic `all_users` whenever a new visible PG
 * is published in Firestore. Tapping the notification opens PgDetailScreen via `pgId`.
 */
exports.onPgCreated = functions.firestore
  .document("pgs/{pgId}")
  .onCreate(async (snap, context) => {
    const pg = snap.data();
    if (!pg || pg.isVisible === false) return null;

    const payload = {
      topic: "all_users",
      notification: {
        title: `New PG Listed: ${pg.name}`,
        body: `₹${pg.rentMin} - ₹${pg.rentMax}/mo • ${pg.address}`,
      },
      data: {
        pgId: context.params.pgId,
      },
    };

    return admin.messaging().send(payload);
  });
