const User = require('../models/User'); // User modelini import edin

const checkCommentRestriction = async (req, res, next) => {
  try {
    const userId = req.user.id;
    
    
    // Kullanıcıyı ve restriction bilgilerini getir
    const user = await User.findById(userId);
    
    if (!user) {
      return res.status(401).json({ message: 'Kullanıcı bulunamadı' });
    }
    
    // Yorum yasağı kontrolü - canComment false ise yasak var
    if (user.restrictions?.canComment === false) {
      // Kısıtlama süresi kontrolü - expiresAt kullan
      if (user.restrictions.expiresAt && new Date() > new Date(user.restrictions.expiresAt)) {
        // Süre dolmuş, kısıtlamayı kaldır
        user.restrictions.canComment = true;
        user.restrictions.expiresAt = null;
        user.restrictions.reason = null;
        user.restrictions.restrictedBy = null;
        user.restrictions.restrictedAt = null;
        await user.save();
      } else {
        return res.status(403).json({
          message: `Yorum yapma yasağınız bulunmaktadır. ${
            user.restrictions.reason ? `Sebep: ${user.restrictions.reason}` : ''
          }${
            user.restrictions.expiresAt ? 
            ` Yasak bitiş tarihi: ${new Date(user.restrictions.expiresAt).toLocaleDateString('tr-TR')}` : 
            ' (Süresiz yasak)'
          }`
        });
      }
    }

    next();
  } catch (error) {
    res.status(500).json({ message: 'Yorum kısıtlaması kontrol edilemedi' });
  }
};

const checkPostRestriction = async (req, res, next) => {
  try {
    const userId = req.user.id;
    
    
    // Kullanıcıyı ve restriction bilgilerini getir
    const user = await User.findById(userId);
    
    if (!user) {
      return res.status(401).json({ message: 'Kullanıcı bulunamadı' });
    }

    // Blog oluşturma yasağı kontrolü - canCreatePost false ise yasak var
    if (user.restrictions?.canCreatePost === false) {
      // Kısıtlama süresi kontrolü - expiresAt kullan
      if (user.restrictions.expiresAt && new Date() > new Date(user.restrictions.expiresAt)) {
        // Süre dolmuş, kısıtlamayı kaldır
        user.restrictions.canCreatePost = true;
        user.restrictions.expiresAt = null;
        user.restrictions.reason = null;
        user.restrictions.restrictedBy = null;
        user.restrictions.restrictedAt = null;
        await user.save();
      } else {
        return res.status(403).json({ 
          message: `Blog oluşturma yetkiniz bulunmamaktadır. ${
            user.restrictions.reason ? `Sebep: ${user.restrictions.reason}` : ''
          }${
            user.restrictions.expiresAt ? 
            ` Yasak bitiş tarihi: ${new Date(user.restrictions.expiresAt).toLocaleDateString('tr-TR')}` : 
            ' (Süresiz yasak)'
          }`,
          code: 'POST_RESTRICTED'
        });
      }
    }

    next();
  } catch (error) {
    res.status(500).json({ message: 'Kısıtlama kontrolü sırasında hata oluştu' });
  }
};

const checkUploadRestriction = async (req, res, next) => {
  try {
    const userId = req.user.id;
    
    
    // Kullanıcıyı ve restriction bilgilerini getir
    const user = await User.findById(userId);
    
    if (!user) {
      return res.status(401).json({ message: 'Kullanıcı bulunamadı' });
    }

    // Dosya yükleme yasağı kontrolü - canUploadFile false ise yasak var
    if (user.restrictions?.canUploadFile === false) {
      // Kısıtlama süresi kontrolü - expiresAt kullan
      if (user.restrictions.expiresAt && new Date() > new Date(user.restrictions.expiresAt)) {
        // Süre dolmuş, kısıtlamayı kaldır
        user.restrictions.canUploadFile = true;
        user.restrictions.expiresAt = null;
        user.restrictions.reason = null;
        user.restrictions.restrictedBy = null;
        user.restrictions.restrictedAt = null;
        await user.save();
      } else {
        return res.status(403).json({ 
          message: `Dosya yükleme yetkiniz bulunmamaktadır. ${
            user.restrictions.reason ? `Sebep: ${user.restrictions.reason}` : ''
          }${
            user.restrictions.expiresAt ? 
            ` Yasak bitiş tarihi: ${new Date(user.restrictions.expiresAt).toLocaleDateString('tr-TR')}` : 
            ' (Süresiz yasak)'
          }`,
          code: 'UPLOAD_RESTRICTED'
        });
      }
    }

    next();
  } catch (error) {
    res.status(500).json({ message: 'Kısıtlama kontrolü sırasında hata oluştu' });
  }
};

module.exports = {
  checkCommentRestriction,
  checkPostRestriction,
  checkUploadRestriction
};