const express = require('express');
const router = express.Router();
const {
  getAllUsers,
  getPendingUsers,
  approveUser,
  getProfile,
  updateUser,
  getCityCounts,
  getCityStats,
  toggleUserStatus,
  restrictUser,
  removeRestrictions,
  getUserStats,
  uploadProfileImage,
  removeProfileImage,
  sendEmailChangeCode,
  verifyEmailChangeCodeAndUpdate
} = require('../controllers/userController');

const auth = require('../middleware/authMiddleware');
const upload = require('../middleware/uploadMiddleware');

// E-posta değişikliği için kod gönder
router.post('/send-email-change-code', auth, sendEmailChangeCode);
// E-posta değişikliği kodunu doğrula ve güncelle
router.post('/verify-email-change', auth, verifyEmailChangeCodeAndUpdate);
// Temel kullanıcı işlemleri
router.get('/', auth, getAllUsers);
router.get('/pending', auth, getPendingUsers);
router.put('/approve/:id', auth, approveUser);
router.get('/profile', auth, getProfile);
router.put('/:id', auth, updateUser);

// Şehir bazlı istatistikler
router.get('/city-counts', auth, getCityCounts);
router.get('/city-stats', auth, getCityStats);

// Kullanıcı yönetimi (Admin only)
router.put('/toggle-status/:id', auth, toggleUserStatus);
router.put('/restrict/:id', auth, restrictUser);
router.put('/remove-restrictions/:id', auth, removeRestrictions);
router.get('/stats', auth, getUserStats);

// Profil resmi yükleme ve kaldırma
router.post('/upload-profile-image', auth, upload.single('profileImage'), uploadProfileImage);
router.delete('/remove-profile-image', auth, removeProfileImage);

module.exports = router;
