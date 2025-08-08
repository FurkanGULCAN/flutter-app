const Notification = require('../models/Notification');
const { sendUserNotification, sendCommentReplyNotification } = require('../utils/websocket');

class NotificationService {
  // Yorum yanıtı bildirimi oluştur
  async createCommentReplyNotification(data) {
    const { 
      recipient, 
      sender, 
      blog, 
      comment, 
      parentComment, 
      blogTitle, 
      senderName 
    } = data;

    try {
      // Kendi yorumuna yanıt veriyorsa bildirim gönderme
      if (recipient.toString() === sender.toString()) {
        return null;
      }

      // Bildirim mesajı oluştur
      const message = `${senderName}, "${blogTitle}" yazınızdaki yorumunuzu yanıtladı`;

      // Veritabanında bildirim kaydı oluştur
      const notification = new Notification({
        type: 'comment-reply',
        recipient,
        sender,
        blog,
        comment,
        parentComment,
        message,
        read: false
      });

      await notification.save();

      // Populate edilmiş bildirim al
      const populatedNotification = await Notification.findById(notification._id)
        .populate('sender', 'name profileImage')
        .populate('blog', 'title')
        .populate('comment', 'content')
        .populate('parentComment', 'content');

      // Real-time bildirim gönder
      const realtimeNotification = {
        _id: populatedNotification._id,
        type: populatedNotification.type,
        message: populatedNotification.message,
        sender: populatedNotification.sender,
        blog: populatedNotification.blog,
        comment: populatedNotification.comment,
        parentComment: populatedNotification.parentComment,
        read: populatedNotification.read,
        createdAt: populatedNotification.createdAt
      };

      sendCommentReplyNotification(recipient, realtimeNotification);

      return populatedNotification;
    } catch (error) {
      throw error;
    }
  }

  // Kullanıcının bildirimlerini getir
  async getUserNotifications(userId, page = 1, limit = 20) {
    try {
      const skip = (page - 1) * limit;
      
      const notifications = await Notification.find({ recipient: userId })
        .populate('sender', 'name profileImage')
        .populate('blog', 'title')
        .populate('comment', 'content')
        .populate('parentComment', 'content')
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit);

      const total = await Notification.countDocuments({ recipient: userId });
      const unreadCount = await Notification.countDocuments({ 
        recipient: userId, 
        read: false 
      });

      return {
        notifications,
        total,
        unreadCount,
        page,
        totalPages: Math.ceil(total / limit)
      };
    } catch (error) {
      throw error;
    }
  }

  // Bildirimi okundu olarak işaretle
  async markAsRead(notificationId, userId) {
    try {
      const notification = await Notification.findOneAndUpdate(
        { _id: notificationId, recipient: userId },
        { read: true },
        { new: true }
      );

      return notification;
    } catch (error) {
      throw error;
    }
  }

  // Tüm bildirimleri okundu olarak işaretle
  async markAllAsRead(userId) {
    try {
      await Notification.updateMany(
        { recipient: userId, read: false },
        { read: true }
      );

      return true;
    } catch (error) {
      throw error;
    }
  }

  // Okunmamış bildirim sayısını getir
  async getUnreadCount(userId) {
    try {
      const count = await Notification.countDocuments({ 
        recipient: userId, 
        read: false 
      });
      return count;
    } catch (error) {
      throw error;
    }
  }
}

module.exports = new NotificationService();