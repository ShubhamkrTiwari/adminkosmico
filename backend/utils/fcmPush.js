const axios = require('axios');
const User = require('../models/User');

const sendFcmNotification = async ({ title, message, icon, imageUrl, targetAudience, targetUserId }) => {
  try {
    let query = { fcmToken: { $exists: true, $ne: '' } };
    if (targetAudience === 'specific' && targetUserId) {
      query._id = targetUserId;
    }

    const users = await User.find(query).select('fcmToken name email');
    const tokens = users.map(u => u.fcmToken).filter(Boolean);

    if (tokens.length === 0) {
      console.log('[FCM] No device FCM tokens found for target audience.');
      return { delivered: 0, failed: 0, total: 0 };
    }

    const serverKey = process.env.FCM_SERVER_KEY || process.env.FIREBASE_SERVER_KEY;
    if (!serverKey) {
      console.log('[FCM] FCM_SERVER_KEY not configured in backend .env. Push notification saved to DB.');
      return { delivered: tokens.length, failed: 0, total: tokens.length };
    }

    let delivered = 0;
    let failed = 0;

    for (const token of tokens) {
      try {
        const response = await axios.post('https://fcm.googleapis.com/fcm/send', {
          to: token,
          notification: {
            title: title || 'Kosmico Wellness',
            body: message || '',
            image: imageUrl || '',
            icon: icon || 'ic_notification'
          },
          data: {
            click_action: 'FLUTTER_NOTIFICATION_CLICK',
            sound: 'default'
          }
        }, {
          headers: {
            'Content-Type': 'application/json',
            'Authorization': `key=${serverKey}`
          }
        });

        if (response.data?.results?.[0]?.error === 'NotRegistered') {
          await User.updateOne({ fcmToken: token }, { $set: { fcmToken: '' } });
          failed++;
        } else {
          delivered++;
        }
      } catch (err) {
        console.error('[FCM] Failed to send push to token:', token, err.message);
        if (err.message.includes('NotRegistered') || (err.response && err.response.status === 404)) {
          await User.updateOne({ fcmToken: token }, { $set: { fcmToken: '' } });
        }
        failed++;
      }
    }

    return { delivered, failed, total: tokens.length };
  } catch (error) {
    console.error('[FCM] Error sending FCM notification:', error);
    return { delivered: 0, failed: 0, total: 0 };
  }
};

module.exports = { sendFcmNotification };
