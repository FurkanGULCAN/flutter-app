const express = require('express');
const router = express.Router();
const { 
  getNotifications, 
  markAsRead, 
  markAllAsRead,
  deleteNotification,
  deleteMultipleNotifications,
  deleteAllNotifications,
  getUnreadCount,
  getNotificationSettings,
  updateNotificationSettings
} = require('../controllers/notificationController');
const auth = require('../middleware/authMiddleware');

// Tüm route'lar authentication gerektirir
router.use(auth);

// Bildirim CRUD işlemleri
router.get('/', getNotifications);
router.get('/unread-count', getUnreadCount);
router.put('/:notificationId/read', markAsRead);
router.put('/mark-all-read', markAllAsRead);

// Silme işlemleri

router.delete('/delete-all', deleteAllNotifications);

router.delete('/:notificationId', deleteNotification);

module.exports = router;