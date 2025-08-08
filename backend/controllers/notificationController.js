const Notification = require('../models/Notification');
const User = require('../models/User');
const socketManager = require('../socket/socketManager');

// Bildirim oluşturma fonksiyonu
exports.createNotification = async (notificationData) => {
  try {
    const { recipient, sender, type, title, message, url, ...otherData } = notificationData;
    

    // Kendi kendine bildirim göndermeyi engelle
    if (recipient.toString() === sender.toString()) {
      return null;
    }

    const notification = new Notification({
      recipient,
      sender,
      type,
      title,
      message,
      url,
      ...otherData
    });

    await notification.save();
    
    // Populate ile sender bilgilerini getir
    const populatedNotification = await Notification.findById(notification._id)
      .populate('sender', 'name profileImage');

    // Socket.IO ile gerçek zamanlı bildirim gönder
    socketManager.sendNotificationToUser(recipient, populatedNotification);

    return populatedNotification;
  } catch (error) {
    return null;
  }
};

// Bildirimleri getir
exports.getNotifications = async (req, res) => {
  try {
    const userId = req.user.id;
    const limit = parseInt(req.query.limit) || 15;
    const skip = parseInt(req.query.skip) || 0;

    const notifications = await Notification.find({ 
      recipient: userId 
    })
    .sort({ createdAt: -1 })
    .limit(limit)
    .skip(skip)
    .populate('sender', 'name profileImage')
    .populate('blogId', 'title category')
    .lean();

    const unreadCount = await Notification.countDocuments({
      recipient: userId,
      read: false
    });

    res.json({
      notifications,
      unreadCount,
      total: await Notification.countDocuments({ recipient: userId })
    });
  } catch (error) {
    res.status(500).json({ 
      message: 'Bildirimler yüklenirken hata oluştu',
      error: error.message 
    });
  }
};

// Bildirimi okundu olarak işaretle
exports.markAsRead = async (req, res) => {
  try {
    const { notificationId } = req.params;
    const userId = req.user.id;

    const notification = await Notification.findOneAndUpdate(
      { _id: notificationId, recipient: userId },
      { read: true, readAt: new Date() },
      { new: true }
    );

    if (!notification) {
      return res.status(404).json({ message: 'Bildirim bulunamadı' });
    }

    res.json({ message: 'Bildirim okundu işaretlendi', notification });
  } catch (error) {
    res.status(500).json({ 
      message: 'Bildirim işaretlenirken hata oluştu',
      error: error.message 
    });
  }
};

// Tüm bildirimleri okundu olarak işaretle
exports.markAllAsRead = async (req, res) => {
  try {
    const userId = req.user.id;

    const result = await Notification.updateMany(
      { recipient: userId, read: false },
      { read: true, readAt: new Date() }
    );

    res.json({ 
      message: 'Tüm bildirimler okundu işaretlendi',
      modifiedCount: result.modifiedCount 
    });
  } catch (error) {
    res.status(500).json({ 
      message: 'Bildirimler işaretlenirken hata oluştu',
      error: error.message 
    });
  }
};

// Tek bildirimi sil
exports.deleteNotification = async (req, res) => {
  try {
    const { notificationId } = req.params;
    const userId = req.user.id;

    const notification = await Notification.findOneAndDelete({
      _id: notificationId,
      recipient: userId
    });

    if (!notification) {
      return res.status(404).json({ message: 'Bildirim bulunamadı' });
    }

    res.json({ 
      message: 'Bildirim başarıyla silindi',
      deletedNotification: notification 
    });
  } catch (error) {
    res.status(500).json({ 
      message: 'Bildirim silinirken hata oluştu',
      error: error.message 
    });
  }
};

// Tüm bildirimleri sil
exports.deleteAllNotifications = async (req, res) => {
  try {
    const userId = req.user._id;
      
    // Kullanıcının tüm bildirimlerini sil
    const result = await Notification.deleteMany({ recipient: userId });
    
    
    res.json({ 
      message: 'Tüm bildirimler silindi',
      deletedCount: result.deletedCount
    });
  } catch (error) {
    res.status(500).json({ message: 'Bildirimler silinirken hata oluştu' });
  }
};

// Okunmamış bildirim sayısını getir
exports.getUnreadCount = async (req, res) => {
  try {
    const userId = req.user.id;

    const unreadCount = await Notification.countDocuments({
      recipient: userId,
      read: false
    });

    res.json({ unreadCount });
  } catch (error) {
    res.status(500).json({ 
      message: 'Okunmamış bildirim sayısı alınırken hata oluştu',
      error: error.message 
    });
  }
};
