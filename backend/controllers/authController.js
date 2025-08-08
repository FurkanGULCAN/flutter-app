const User = require('../models/User');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const fs = require('fs');
const path = require('path');
const sendMail = require('../utils/sendMail');

// Geçici kodları hafızada tutmak için (production'da Redis önerilir)
const emailCodes = {};
// E-posta doğrulama kodu gönderme
exports.sendEmailVerification = async (req, res) => {
  try {
    const { email, name } = req.body;
    if (!email) return res.status(400).json({ message: 'E-posta gerekli' });

    // 6 haneli kod üret
    const code = Math.floor(100000 + Math.random() * 900000).toString();
    // 10 dakika geçerli olacak şekilde kaydet
    emailCodes[email] = { code, expires: Date.now() + 10 * 60 * 1000 };

    // HTML şablonunu oku ve kodu/adı yerleştir
    const templatePath = path.join(__dirname, '../templates/email_verification.html');
    let html = fs.readFileSync(templatePath, 'utf8');
    html = html.replace('{{name}}', name || email).replace('{{code}}', code);

    await sendMail({
      to: email,
      subject: 'E-posta Doğrulama Kodunuz | İSPDER',
      html
    });
    res.json({ success: true, message: 'Doğrulama kodu gönderildi' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Kod gönderilemedi', error: err.message });
  }
};

// E-posta doğrulama kodu kontrolü
exports.verifyEmailCode = async (req, res) => {
  try {
    const { email, code } = req.body;
    if (!email || !code) return res.status(400).json({ message: 'E-posta ve kod gerekli' });
    const entry = emailCodes[email];
    if (!entry) return res.status(400).json({ message: 'Kod bulunamadı veya süresi doldu' });
    if (Date.now() > entry.expires) {
      delete emailCodes[email];
      return res.status(400).json({ message: 'Kodun süresi doldu' });
    }
    if (entry.code !== code) return res.status(400).json({ message: 'Kod hatalı' });
    // Doğrulama başarılı, kodu sil
    delete emailCodes[email];
    res.json({ success: true, message: 'Doğrulama başarılı' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Doğrulama hatası', error: err.message });
  }
};

exports.register = async (req, res) => {
  try {
    const { name, email, phone, password, city, profession, emailCode, identityNumber } = req.body;
    const existing = await User.findOne({ email });
    if (existing) return res.status(400).json({ message: 'Email already exists' });

    // E-posta doğrulama kodu kontrolü
    const entry = emailCodes[email];
    if (!entry || entry.code !== emailCode || Date.now() > entry.expires) {
      return res.status(400).json({ message: 'E-posta doğrulama kodu geçersiz veya süresi doldu' });
    }
    delete emailCodes[email];

    // Dosya yollarını al
    let cvFilePath = null;
    let diplomaFiles = [];
    if (req.files && req.files.cvFile && req.files.cvFile[0]) {
      cvFilePath = `/uploads/users/files/${req.files.cvFile[0].filename}`;
    }
    if (req.files && req.files.diplomaFile && req.files.diplomaFile.length > 0) {
      diplomaFiles = req.files.diplomaFile.map(f => `/uploads/users/files/${f.filename}`);
    }

    const hashed = await bcrypt.hash(password, 10);
    const user = await User.create({
      name,
      email,
      phone,
      password: hashed,
      city,
      profession,
      emailVerified: true,
      identityNumber,
      cvFile: cvFilePath,
      diplomaFiles
    });

    // Kayıt sonrası bilgilendirme maili gönder
    try {
      const templatePath = path.join(__dirname, '../templates/registration_ack.html');
      let html = fs.readFileSync(templatePath, 'utf8');
      html = html.replace('{{name}}', name);
      await sendMail({
        to: email,
        subject: 'Başvurunuz Alındı | İSPDER',
        html
      });
    } catch (mailErr) {
      // Mail hatası loglanabilir, kullanıcıya hata gösterilmez
    }

    res.status(201).json({ message: 'User registered, awaiting approval' });
  } catch (err) {
    res.status(500).json({ message: 'Registration failed' });
  }
};

exports.login = async (req, res) => {
  try {
    const { email, password } = req.body;

    // Kullanıcıyı bul
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(400).json({ message: 'Geçersiz email veya şifre' });
    }

    // Şifre kontrolü
    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) {
      return res.status(400).json({ message: 'Geçersiz email veya şifre' });
    }

    // Hesap aktif mi kontrolü
    if (user.isActive === false) {
      return res.status(403).json({ 
        message: 'Hesabınız pasif durumda. Lütfen yönetici ile iletişime geçin.',
        code: 'ACCOUNT_INACTIVE'
      });
    }

    // Hesap onaylı mı kontrolü
    if (!user.approved) {
      return res.status(403).json({ 
        message: 'Hesabınız henüz onaylanmamış. Lütfen onay sürecini bekleyin.',
        code: 'ACCOUNT_NOT_APPROVED'
      });
    }

    // Giriş kısıtlaması kontrolü
    if (user.restrictions?.cannotLogin) {
      // Kısıtlama süresi kontrolü
      if (user.restrictions.restrictionEndDate && new Date() > new Date(user.restrictions.restrictionEndDate)) {
        // Süre dolmuş, kısıtlamayı kaldır
        user.restrictions.cannotLogin = false;
        await user.save();
      } else {
        return res.status(403).json({ 
          message: 'Hesabınıza giriş kısıtlaması uygulanmış.',
          code: 'LOGIN_RESTRICTED',
          reason: user.restrictions.reason || 'Belirtilmemiş'
        });
      }
    }

    // Login bilgilerini güncelle (yeni eklenen kısım)
    await User.findByIdAndUpdate(user._id, {
      lastLogin: new Date(),
      $inc: { loginCount: 1 }
    });

    // Güncellenmiş kullanıcı bilgilerini al
    const updatedUser = await User.findById(user._id);

    // Token oluştur - Sadece gerekli alanlar
    const token = jwt.sign(
      { 
        userId: user._id, 
        role: user.role,
        isActive: user.isActive,
        approved: user.approved,
        email: user.email,
        name: user.name
      },
      process.env.JWT_SECRET,
      { expiresIn: '24h' }
    );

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
  } catch (error) {
    res.status(500).json({ message: 'Sunucu hatası' });
  }
};

// Şifre sıfırlama kodu gönderme
exports.forgotPassword = async (req, res) => {
  try {
    const { email } = req.body;
    if (!email) return res.status(400).json({ success: false, message: 'E-posta gerekli' });
    const user = await User.findOne({ email });
    if (!user) return res.status(404).json({ success: false, message: 'Bu e-posta ile kayıtlı kullanıcı yok.' });
    const code = Math.floor(100000 + Math.random() * 900000).toString();
    emailCodes[email] = { code, expires: Date.now() + 10 * 60 * 1000 };
    const templatePath = path.join(__dirname, '../templates/password_reset.html');
    let html = fs.readFileSync(templatePath, 'utf8');
    html = html.replace('{{name}}', user.name || email).replace('{{code}}', code);
    await sendMail({
      to: email,
      subject: 'Şifre Sıfırlama Kodunuz | İSPDER',
      html
    });
    res.json({ success: true, message: 'Şifre sıfırlama kodu gönderildi.' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Kod gönderilemedi', error: err.message });
  }
};

// Şifre sıfırlama kodu doğrulama ve şifre güncelleme
exports.resetPassword = async (req, res) => {
  try {
    const { email, code, newPassword } = req.body;
    if (!email || !code || !newPassword) return res.status(400).json({ success: false, message: 'Tüm alanlar gerekli.' });
    const entry = emailCodes[email];
    if (!entry) return res.status(400).json({ success: false, message: 'Kod bulunamadı veya süresi doldu.' });
    if (Date.now() > entry.expires) {
      delete emailCodes[email];
      return res.status(400).json({ success: false, message: 'Kodun süresi doldu.' });
    }
    if (entry.code !== code) return res.status(400).json({ success: false, message: 'Kod hatalı.' });
    const user = await User.findOne({ email });
    if (!user) return res.status(404).json({ success: false, message: 'Kullanıcı bulunamadı.' });
    user.password = await bcrypt.hash(newPassword, 10);
    await user.save();
    delete emailCodes[email];
    res.json({ success: true, message: 'Şifre başarıyla güncellendi.' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Şifre güncellenemedi', error: err.message });
  }
};

