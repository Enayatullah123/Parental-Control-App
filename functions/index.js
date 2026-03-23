const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

// Cloud Function to send FCM notifications
exports.sendFCMNotification = functions.firestore
  .document('fcm_notifications/{notificationId}')
  .onCreate(async (snap, context) => {
    const data = snap.data();

    // Check if already sent
    if (data.sent) {
      return null;
    }

    const message = {
      token: data.token,
      notification: {
        title: data.notification.title,
        body: data.notification.body,
      },
      data: data.data || {},
      android: {
        priority: 'high',
        notification: {
          sound: 'default',
          channelId: 'high_importance_channel',
        },
      },
    };

    try {
      // Send the notification
      const response = await admin.messaging().send(message);
      console.log('Successfully sent message:', response);

      // Mark as sent
      await snap.ref.update({
        sent: true,
        sentAt: admin.firestore.FieldValue.serverTimestamp(),
        response: response,
      });

      return response;
    } catch (error) {
      console.error('Error sending message:', error);

      // Mark as failed
      await snap.ref.update({
        sent: false,
        error: error.message,
        failedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      throw error;
    }
  });
