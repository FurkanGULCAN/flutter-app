const jwt = require('jsonwebtoken');
const User = require('../models/User');

const auth = async (req, res, next) => {
  try {
    const token = req.header('Authorization')?.replace('Bearer ', '');
    
    if (!token) {
      return res.status(401).json({ message: 'Erişim reddedildi, token bulunamadı' });
    }

    const decoded = jwt.verify(token, process.env.JWT_SECRET);
    const user = await User.findById(decoded.userId);
    
    if (!user) {
      return res.status(401).json({ message: 'Geçersiz token' });
    }

    // Kullanıcının aktif olup olmadığını kontrol et
    if (user.isActive === false) {
      return res.status(403).json({ 
        message: 'Hesabınız pasif durumda. Lütfen yönetici ile iletişime geçin.',
        code: 'ACCOUNT_INACTIVE'
      });
    }

    // Giriş yasağı kontrolü
    if (user.restrictions?.cannotLogin) {
      // Kısıtlama süresi kontrolü
      if (user.restrictions.restrictionEndDate && new Date() > new Date(user.restrictions.restrictionEndDate)) {
        // Süre dolmuş, kısıtlamayı kaldır
        user.restrictions.cannotLogin = false;
        await user.save();
      } else {
        return res.status(403).json({ 
          message: 'Hesabınıza giriş kısıtlaması uygulanmış. Sebep: ' + (user.restrictions.reason || 'Belirtilmemiş'),
          code: 'LOGIN_RESTRICTED'
        });
      }
    }

    req.user = user;
    next();
  } catch (error) {
    res.status(401).json({ message: 'Geçersiz token' });
  }
};

module.exports = auth;

