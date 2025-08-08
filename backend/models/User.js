const mongoose = require('mongoose');

const userSchema = new mongoose.Schema({
  name: { type: String, required: true },
  email: { type: String, required: true, unique: true },
  phone: { type: String, required: true, unique: true },
  identityNumber: { type: String, required: true, unique: true }, // T.C. Kimlik Numarası
  cvFile: { type: String, default: null }, // CV dosya yolu
  diplomaFiles: { type: [String], default: [] }, // Diploma/Sertifika dosya yolları (çoklu)
  password: { type: String, required: true },
  city: { type: String, required: true },
  profession: { type: String },
  role: { type: String, enum: ['user', 'admin'], default: 'user' },
  approved: { type: Boolean, default: false },
  isActive: { type: Boolean, default: true }, // Yeni alan - Kullanıcı aktiflik durumu
  
  // Ceza/Kısıtlama Sistemi
  restrictions: {
    canComment: { type: Boolean, default: true }, // Yorum yapabilir mi?
    canCreatePost: { type: Boolean, default: true }, // Forum konusu açabilir mi?
    canUploadFile: { type: Boolean, default: true }, // Dosya yükleyebilir mi?
    canSendMessage: { type: Boolean, default: true }, // Mesaj gönderebilir mi?
    reason: { type: String, default: null }, // Kısıtlama sebebi
    restrictedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null }, // Kısıtlamayı yapan admin
    restrictedAt: { type: Date, default: null }, // Kısıtlama tarihi
    expiresAt: { type: Date, default: null } // Kısıtlama bitiş tarihi (null ise süresiz)
  },
  
  // Ek Bilgiler
  profileImage: {
    type: String,
    default: null
  }, // Profil resmi
  bio: { type: String, default: null }, // Kişisel açıklama
  website: { type: String, default: null }, // Web sitesi
  linkedin: { type: String, default: null }, // LinkedIn profili
  instagram: { type: String, default: null }, // Instagram profili
  
  // Log/İzleme Bilgileri
  lastLogin: { type: Date, default: null },
  loginCount: { type: Number, default: 0 },
  ipAddress: { type: String, default: null },
  userAgent: { type: String, default: null },
  
  // Admin Notları
  adminNotes: { type: String, default: null }, // Admin'in kullanıcı hakkında notları
  
  // Hesap Durumu
  emailVerified: { type: Boolean, default: false },
  phoneVerified: { type: Boolean, default: false },
  twoFactorEnabled: { type: Boolean, default: false },
  
  // Forum İstatistikleri - YENİ EKLENEN
  forumStats: {
    postCount: { type: Number, default: 0 }, // Toplam gönderi sayısı
    topicCount: { type: Number, default: 0 }, // Toplam konu sayısı
    reputationPoints: { type: Number, default: 0 }, // İtibar puanı
    likesReceived: { type: Number, default: 0 }, // Alınan beğeni sayısı
    lastActivity: { type: Date, default: Date.now }, // Son forum aktivitesi
    totalViews: { type: Number, default: 0 }, // Konularının toplam görüntülenme sayısı
    bestAnswers: { type: Number, default: 0 }, // En iyi yanıt sayısı
    warningCount: { type: Number, default: 0 }, // Uyarı sayısı
    rank: { type: String, default: 'Yeni Üye' } // Kullanıcı rütbesi
  },
  
  createdAt: { type: Date, default: Date.now },
  updatedAt: { type: Date, default: Date.now },
  deactivatedAt: { type: Date, default: null }, // Pasifleştirme tarihi
  deactivatedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null } // Pasifleştiren admin
}, {
  timestamps: true
});

// Model güncellendiğinde updatedAt'i otomatik güncelle
userSchema.pre('save', function(next) {
  this.updatedAt = new Date();
  next();
});

// Kısıtlamaların süresi dolmuş mu kontrol et
userSchema.methods.checkRestrictionExpiry = function() {
  if (this.restrictions.expiresAt && this.restrictions.expiresAt < new Date()) {
    this.restrictions.canComment = true;
    this.restrictions.canCreatePost = true;
    this.restrictions.canUploadFile = true;
    this.restrictions.canSendMessage = true;
    this.restrictions.reason = null;
    this.restrictions.restrictedBy = null;
    this.restrictions.restrictedAt = null;
    this.restrictions.expiresAt = null;
    return this.save();
  }
  return Promise.resolve(this);
};

// Kullanıcının aktif olup olmadığını kontrol et
userSchema.methods.isUserActive = function() {
  return this.isActive && this.approved;
};

// Forum istatistiklerini güncelle - YENİ EKLENEN
userSchema.methods.updateForumStats = function(statsUpdate) {
  Object.keys(statsUpdate).forEach(key => {
    if (this.forumStats[key] !== undefined) {
      this.forumStats[key] = statsUpdate[key];
    }
  });
  this.forumStats.lastActivity = new Date();
  return this.save();
};

// Kullanıcının forum rütbesini hesapla - YENİ EKLENEN
userSchema.methods.calculateRank = function() {
  const totalPosts = this.forumStats.postCount + this.forumStats.topicCount;
  const reputation = this.forumStats.reputationPoints;
  
  if (totalPosts >= 1000 && reputation >= 500) {
    this.forumStats.rank = 'Efsane';
  } else if (totalPosts >= 500 && reputation >= 250) {
    this.forumStats.rank = 'Uzman';
  } else if (totalPosts >= 200 && reputation >= 100) {
    this.forumStats.rank = 'Deneyimli';
  } else if (totalPosts >= 100 && reputation >= 50) {
    this.forumStats.rank = 'Aktif Üye';
  } else if (totalPosts >= 50 && reputation >= 25) {
    this.forumStats.rank = 'Düzenli Üye';
  } else if (totalPosts >= 10) {
    this.forumStats.rank = 'Üye';
  } else {
    this.forumStats.rank = 'Yeni Üye';
  }
  
  return this.save();
};

module.exports = mongoose.model('User', userSchema);

