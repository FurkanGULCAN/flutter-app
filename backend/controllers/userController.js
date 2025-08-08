const jwt = require("jsonwebtoken");
const User = require('../models/User');
const path = require('path');
const fs = require('fs');
const emailChangeCodes = {};
const sendMail = require('../utils/sendMail');

exports.sendEmailChangeCode = async (req, res) => {
  try {
    const { newEmail, name } = req.body;
    if (!newEmail) return res.status(400).json({ message: 'Yeni e-posta gerekli' });
    // 6 haneli kod üret
    const code = Math.floor(100000 + Math.random() * 900000).toString();
    // 10 dakika geçerli olacak şekilde kaydet
    emailChangeCodes[newEmail] = { code, expires: Date.now() + 10 * 60 * 1000, userId: req.user.id };

    // HTML şablonunu oku ve kodu/adı yerleştir
    const templatePath = path.join(__dirname, '../templates/email_verification.html');
    let html = fs.readFileSync(templatePath, 'utf8');
    html = html.replace('{{name}}', name || newEmail).replace('{{code}}', code);

    await sendMail({
      to: newEmail,
      subject: 'E-posta Değişikliği Doğrulama Kodunuz | İSPDER',
      html
    });
    res.json({ success: true, message: 'Doğrulama kodu gönderildi' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Kod gönderilemedi', error: err.message });
  }
};

// E-posta güncelleme ve kod doğrulama
exports.verifyEmailChangeCodeAndUpdate = async (req, res) => {
  try {
    const { newEmail, code } = req.body;
    if (!newEmail || !code) return res.status(400).json({ message: 'Yeni e-posta ve kod gerekli' });
    const entry = emailChangeCodes[newEmail];
    if (!entry) return res.status(400).json({ message: 'Kod bulunamadı veya süresi doldu' });
    if (Date.now() > entry.expires) {
      delete emailChangeCodes[newEmail];
      return res.status(400).json({ message: 'Kodun süresi doldu' });
    }
    if (entry.code !== code) return res.status(400).json({ message: 'Kod hatalı' });
    if (entry.userId !== req.user.id) return res.status(403).json({ message: 'Yetkisiz işlem' });

    // E-posta başka kullanıcıda var mı kontrolü
    const existing = await User.findOne({ email: newEmail });
    if (existing) return res.status(400).json({ message: 'Bu e-posta zaten kullanımda' });

    // Güncelle
    const updatedUser = await User.findByIdAndUpdate(
      req.user.id,
      { email: newEmail, emailVerified: true },
      { new: true }
    );
    delete emailChangeCodes[newEmail];
    // Yeni JWT oluştur (login ile aynı payload ve süre)
    const token = jwt.sign({ 
      userId: updatedUser._id, 
      role: updatedUser.role,
      isActive: updatedUser.isActive,
      approved: updatedUser.approved,
      email: updatedUser.email,
      name: updatedUser.name
    }, process.env.JWT_SECRET, { expiresIn: '24h' });
    res.json({
      token,
      user: {
        id: updatedUser._id,
        name: updatedUser.name,
        email: updatedUser.email,
        role: updatedUser.role,
        isActive: updatedUser.isActive,
        approved: updatedUser.approved,
        profileImage: updatedUser.profileImage || null
      }
    });
  } catch (err) {
    res.status(500).json({ success: false, message: 'E-posta güncellenemedi', error: err.message });
  }
};
exports.getAllUsers = async (req, res) => {
  try {
    const users = await User.find()
      .populate('restrictions.restrictedBy', 'name email')
      .populate('deactivatedBy', 'name email')
      .select('name email role isActive approved profileImage createdAt city profession phone identityNumber cvFile diplomaFiles')
      .sort({ createdAt: -1 });
    res.json(users);
  } catch (err) {
    res.status(500).json({ message: 'Kullanıcılar alınamadı' });
  }
};

exports.getPendingUsers = async (req, res) => {
  try {
    const users = await User.find({ approved: false, isActive: true })
      .select('name email role isActive approved profileImage createdAt city profession phone identityNumber cvFile diplomaFiles')
      .sort({ createdAt: -1 });
    res.json(users);
  } catch (err) {
    res.status(500).json({ message: 'Bekleyen kullanıcılar alınamadı' });
  }
};

exports.approveUser = async (req, res) => {
  try {
    const user = await User.findByIdAndUpdate(
      req.params.id, 
      { approved: true }, 
      { new: true }
    ).select('name email role isActive approved profileImage createdAt city profession phone');

    // Onay sonrası bilgilendirme maili gönder
    try {
      const templatePath = path.join(__dirname, '../templates/approval_ack.html');
      let html = fs.readFileSync(templatePath, 'utf8');
      html = html.replace('{{name}}', user.name);
      await require('../utils/sendMail')({
        to: user.email,
        subject: 'Başvurunuz Onaylandı | İSPDER',
        html
      });
    } catch (mailErr) {
      // Mail hatası loglanabilir, kullanıcıya hata gösterilmez
    }

    res.json(user);
  } catch (err) {
    res.status(500).json({ message: 'Onaylama başarısız' });
  }
};

exports.getProfile = async (req, res) => {
  try {

    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith("Bearer ")) {
      return res.status(401).json({ message: "Token gerekli" });
    }
    const token = authHeader.split(" ")[1];

    const decoded = jwt.verify(token, process.env.JWT_SECRET);

    const user = await User.findById(decoded.userId).select('-password');
    if (!user) {
      return res.status(404).json({ message: "Kullanıcı bulunamadı" });
    }
    // Kısıtlama süresi kontrolü
    await user.checkRestrictionExpiry();
    
    res.json(user);
  } catch (err) {
    res.status(500).json({ message: 'Profil alınamadı' });
  }
};

exports.updateUser = async (req, res) => {
  try {
    const { 
      name, 
      email, 
      phone, 
      city, 
      profession, 
      role,
      bio,
      website,
      linkedin,
      instagram,
      adminNotes,
      emailVerified,
      phoneVerified
    } = req.body;

    // Admin kontrolü - sadece adminler role değiştirebilir
    if (role && req.user.role !== 'admin') {
      return res.status(403).json({ message: 'Role değiştirmek için admin yetkisi gerekli' });
    }

    const updateData = {
      name, 
      email, 
      phone, 
      city, 
      profession, 
      bio,
      website,
      linkedin,
      instagram
    };

    // Admin ise ek alanları da güncelleyebilir
    if (req.user.role === 'admin') {
      if (role) updateData.role = role;
      if (adminNotes !== undefined) updateData.adminNotes = adminNotes;
      if (emailVerified !== undefined) updateData.emailVerified = emailVerified;
      if (phoneVerified !== undefined) updateData.phoneVerified = phoneVerified;
    }

    const updatedUser = await User.findByIdAndUpdate(
      req.params.id,
      updateData,
      { new: true }
    );

    if (!updatedUser) {
      return res.status(404).json({ message: "Kullanıcı bulunamadı" });
    }

    // Yeni JWT oluştur (login ile aynı payload ve süre)
    const token = jwt.sign({ 
      userId: updatedUser._id, 
      role: updatedUser.role,
      isActive: updatedUser.isActive,
      approved: updatedUser.approved,
      email: updatedUser.email,
      name: updatedUser.name
    }, process.env.JWT_SECRET, { expiresIn: '24h' });
    res.json({
      token,
      user: {
        id: updatedUser._id,
        name: updatedUser.name,
        email: updatedUser.email,
        role: updatedUser.role,
        isActive: updatedUser.isActive,
        approved: updatedUser.approved,
        profileImage: updatedUser.profileImage || null
      }
    });
  } catch (err) {
    res.status(500).json({ message: 'Kullanıcı güncellenemedi: ' + err.message });
  }
};

// Kullanıcıyı pasifleştir/aktifleştir
exports.toggleUserStatus = async (req, res) => {
  try {
    // Admin kontrolü
    if (req.user.role !== 'admin') {
      return res.status(403).json({ message: 'Bu işlem için admin yetkisi gerekli' });
    }

    const { id } = req.params;
    const { reason } = req.body;

    const user = await User.findById(id);
    if (!user) {
      return res.status(404).json({ message: 'Kullanıcı bulunamadı' });
    }

    // Kendi hesabını pasifleştiremesin
    if (user._id.toString() === req.user.id) {
      return res.status(400).json({ message: 'Kendi hesabınızı pasifleştiremezsiniz' });
    }

    const newStatus = !user.isActive;
    const updateData = {
      isActive: newStatus,
      deactivatedAt: newStatus ? null : new Date(),
      deactivatedBy: newStatus ? null : req.user.id
    };

    // Eğer pasifleştirme nedeni varsa admin notlarına ekle
    if (!newStatus && reason) {
      const noteText = `[${new Date().toLocaleDateString('tr-TR')}] Hesap pasifleştirildi. Sebep: ${reason}`;
      updateData.adminNotes = user.adminNotes ? 
        `${user.adminNotes}\n${noteText}` : noteText;
    }

    const updatedUser = await User.findByIdAndUpdate(id, updateData, { new: true })
      .populate('deactivatedBy', 'name email')
      .select('name email role isActive approved profileImage createdAt city profession phone');

    res.json({
      user: updatedUser,
      message: newStatus ? 'Kullanıcı aktifleştirildi' : 'Kullanıcı pasifleştirildi'
    });

  } catch (error) {
    res.status(500).json({ message: 'Kullanıcı durumu değiştirilemedi' });
  }
};

// Kullanıcıya kısıtlama uygula
exports.restrictUser = async (req, res) => {
  try {
    // Admin kontrolü
    if (req.user.role !== 'admin') {
      return res.status(403).json({ message: 'Bu işlem için admin yetkisi gerekli' });
    }

    const { id } = req.params;
    const { 
      canComment, 
      canCreatePost, 
      canUploadFile, 
      canSendMessage, 
      reason,
      expiresAt // ISO string veya null
    } = req.body;

    const user = await User.findById(id);
    if (!user) {
      return res.status(404).json({ message: 'Kullanıcı bulunamadı' });
    }

    // Kendi hesabına kısıtlama uygulayamasın
    if (user._id.toString() === req.user.id) {
      return res.status(400).json({ message: 'Kendi hesabınıza kısıtlama uygulayamazsınız' });
    }

    const restrictionData = {
      'restrictions.canComment': canComment,
      'restrictions.canCreatePost': canCreatePost,
      'restrictions.canUploadFile': canUploadFile,
      'restrictions.canSendMessage': canSendMessage,
      'restrictions.reason': reason,
      'restrictions.restrictedBy': req.user.id,
      'restrictions.restrictedAt': new Date(),
      'restrictions.expiresAt': expiresAt ? new Date(expiresAt) : null
    };

    const updatedUser = await User.findByIdAndUpdate(id, restrictionData, { new: true })
      .populate('restrictions.restrictedBy', 'name email')
      .select('name email role isActive approved profileImage createdAt city profession phone');

    // Admin notlarına kısıtlama bilgisini ekle
    const noteText = `[${new Date().toLocaleDateString('tr-TR')}] Kısıtlama uygulandı. Sebep: ${reason}. Bitiş: ${expiresAt ? new Date(expiresAt).toLocaleDateString('tr-TR') : 'Süresiz'}`;
    await User.findByIdAndUpdate(id, {
      adminNotes: user.adminNotes ? `${user.adminNotes}\n${noteText}` : noteText
    });

    res.json({
      user: updatedUser,
      message: 'Kullanıcıya kısıtlama uygulandı'
    });

  } catch (error) {
    res.status(500).json({ message: 'Kısıtlama uygulanamadı' });
  }
};

// Kullanıcı kısıtlamalarını kaldır
exports.removeRestrictions = async (req, res) => {
  try {
    // Admin kontrolü
    if (req.user.role !== 'admin') {
      return res.status(403).json({ message: 'Bu işlem için admin yetkisi gerekli' });
    }

    const { id } = req.params;
    const user = await User.findById(id);
    if (!user) {
      return res.status(404).json({ message: 'Kullanıcı bulunamadı' });
    }

    const restrictionData = {
      'restrictions.canComment': true,
      'restrictions.canCreatePost': true,
      'restrictions.canUploadFile': true,
      'restrictions.canSendMessage': true,
      'restrictions.reason': null,
      'restrictions.restrictedBy': null,
      'restrictions.restrictedAt': null,
      'restrictions.expiresAt': null
    };

    const updatedUser = await User.findByIdAndUpdate(id, restrictionData, { new: true })
      .select('name email role isActive approved profileImage createdAt city profession phone');

    // Admin notlarına kaldırma bilgisini ekle
    const noteText = `[${new Date().toLocaleDateString('tr-TR')}] Tüm kısıtlamalar kaldırıldı.`;
    await User.findByIdAndUpdate(id, {
      adminNotes: user.adminNotes ? `${user.adminNotes}\n${noteText}` : noteText
    });

    res.json({
      user: updatedUser,
      message: 'Kullanıcı kısıtlamaları kaldırıldı'
    });

  } catch (error) {
    res.status(500).json({ message: 'Kısıtlamalar kaldırılamadı' });
  }
};

// Kullanıcı istatistikleri
exports.getUserStats = async (req, res) => {
  try {
    if (req.user.role !== 'admin') {
      return res.status(403).json({ message: 'Bu işlem için admin yetkisi gerekli' });
    }

    const stats = await User.aggregate([
      {
        $group: {
          _id: null,
          totalUsers: { $sum: 1 },
          activeUsers: { $sum: { $cond: [{ $eq: ["$isActive", true] }, 1, 0] } },
          inactiveUsers: { $sum: { $cond: [{ $eq: ["$isActive", false] }, 1, 0] } },
          approvedUsers: { $sum: { $cond: [{ $eq: ["$approved", true] }, 1, 0] } },
          pendingUsers: { $sum: { $cond: [{ $eq: ["$approved", false] }, 1, 0] } },
          adminUsers: { $sum: { $cond: [{ $eq: ["$role", "admin"] }, 1, 0] } },
          restrictedUsers: { 
            $sum: { 
              $cond: [
                { 
                  $or: [
                    { $eq: ["$restrictions.canComment", false] },
                    { $eq: ["$restrictions.canCreatePost", false] },
                    { $eq: ["$restrictions.canUploadFile", false] },
                    { $eq: ["$restrictions.canSendMessage", false] }
                  ]
                }, 
                1, 
                0
              ] 
            } 
          },
          verifiedEmails: { $sum: { $cond: [{ $eq: ["$emailVerified", true] }, 1, 0] } },
          verifiedPhones: { $sum: { $cond: [{ $eq: ["$phoneVerified", true] }, 1, 0] } }
        }
      }
    ]);

    res.json(stats[0] || {});

  } catch (error) {
    res.status(500).json({ message: 'İstatistikler alınamadı' });
  }
};

exports.getCityCounts = async (req, res) => {
  try {

    
    if (req.user.role !== 'admin') {
      return res.status(403).json({ message: 'Bu işlem için admin yetkisi gerekli' });
    }

    const cityCounts = await User.aggregate([
      {
        $match: {
          city: { $exists: true, $ne: null, $ne: "" },
          isActive: true // Sadece aktif kullanıcıları say
        }
      },
      {
        $group: {
          _id: "$city",
          count: { $sum: 1 }
        }
      },
      {
        $project: {
          _id: 0,
          city: "$_id",
          count: 1
        }
      },
      {
        $sort: { count: -1 }
      }
    ]);

    const cityCountsObject = {};
    cityCounts.forEach(item => {
      cityCountsObject[item.city] = item.count;
    });

    res.json(cityCountsObject);

  } catch (error) {
    res.status(500).json({ message: 'Şehir bazlı kullanıcı sayısı alınırken hata oluştu' });
  }
};

exports.getCityStats = async (req, res) => {
  try {
    if (req.user.role !== 'admin') {
      return res.status(403).json({ message: 'Bu işlem için admin yetkisi gerekli' });
    }

    const cityStats = await User.aggregate([
      {
        $match: {
          city: { $exists: true, $ne: null, $ne: "" }
        }
      },
      {
        $group: {
          _id: "$city",
          totalUsers: { $sum: 1 },
          activeUsers: { $sum: { $cond: [{ $eq: ["$isActive", true] }, 1, 0] } },
          approvedUsers: { $sum: { $cond: [{ $eq: ["$approved", true] }, 1, 0] } },
          pendingUsers: { $sum: { $cond: [{ $eq: ["$approved", false] }, 1, 0] } },
          professions: { $addToSet: "$profession" }
        }
      },
      {
        $project: {
          _id: 0,
          city: "$_id",
          totalUsers: 1,
          activeUsers: 1,
          approvedUsers: 1,
          pendingUsers: 1,
          professionCount: { $size: "$professions" },
          professions: { $filter: { input: "$professions", cond: { $ne: ["$$this", null] } } }
        }
      },
      {
        $sort: { totalUsers: -1 }
      }
    ]);

    res.json(cityStats);

  } catch (error) {
    res.status(500).json({ message: 'Şehir istatistikleri alınırken hata oluştu' });
  }
};

// Profil resmi yükleme - YENİ FONKSİYON
exports.uploadProfileImage = async (req, res) => {
  try {
    const userId = req.user.id;
    
    if (!req.file) {
      return res.status(400).json({ message: 'Resim dosyası bulunamadı' });
    }

    // Eski profil resmini sil (varsa)
    const user = await User.findById(userId);
    if (user.profileImage) {
      const oldImagePath = path.join(__dirname, '../uploads/profiles', path.basename(user.profileImage));
      if (fs.existsSync(oldImagePath)) {
        fs.unlinkSync(oldImagePath);
      }
    }

    // Yeni profil resminin URL'sini oluştur
    const imageUrl = `/uploads/profiles/${req.file.filename}`;
    
    // Kullanıcının profil resmini güncelle
    await User.findByIdAndUpdate(userId, { 
      profileImage: imageUrl 
    });

    res.json({
      message: 'Profil resmi başarıyla yüklendi',
      profileImage: imageUrl
    });

  } catch (error) {
    
    // Hata durumunda yüklenen dosyayı sil
    if (req.file) {
      const filePath = path.join(__dirname, '../uploads/profiles', req.file.filename);
      if (fs.existsSync(filePath)) {
        fs.unlinkSync(filePath);
      }
    }
    
    res.status(500).json({ message: 'Profil resmi yüklenirken hata oluştu' });
  }
};

// Profil resmi kaldırma - YENİ FONKSİYON
exports.removeProfileImage = async (req, res) => {
  try {
    const userId = req.user.id;
    const user = await User.findById(userId);

    if (!user.profileImage) {
      return res.status(400).json({ message: 'Kaldırılacak profil resmi bulunamadı' });
    }

    // Dosyayı diskten sil
    const imagePath = path.join(__dirname, '../uploads/profiles', path.basename(user.profileImage));
    if (fs.existsSync(imagePath)) {
      fs.unlinkSync(imagePath);
    }

    // Veritabanından profil resmini kaldır
    await User.findByIdAndUpdate(userId, { 
      $unset: { profileImage: 1 }
    });

    res.json({ message: 'Profil resmi başarıyla kaldırıldı' });

  } catch (error) {
    res.status(500).json({ message: 'Profil resmi kaldırılırken hata oluştu' });
  }
};

