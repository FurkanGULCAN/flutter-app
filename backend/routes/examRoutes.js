const express = require('express');
const router = express.Router();
const multer = require('multer');
const path = require('path');
const examController = require('../controllers/examController');
const authMiddleware = require('../middleware/authMiddleware');
const adminMiddleware = require('../middleware/adminMiddleware');
const { questionImageUpload } = require('../middleware/questionImageMiddleware');

const storage = multer.diskStorage({
  destination: function (req, file, cb) {
    cb(null, path.join(__dirname, '../uploads/exams'));
  },
  filename: function (req, file, cb) {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    cb(null, uniqueSuffix + '-' + file.originalname);
  }
});
const upload = multer({ storage });

// Admin: Sınav ekle
router.post('/', authMiddleware, adminMiddleware, examController.createExam);
// Admin: Excel ile sınav yükle
router.post('/upload', authMiddleware, adminMiddleware, upload.single('file'), examController.uploadExam);
// Admin: Soru görseli yükleme
router.post('/question-image', authMiddleware, adminMiddleware, questionImageUpload.single('image'), examController.uploadQuestionImage);
// Sınavları listele
router.get('/', authMiddleware, examController.getExams);
// Sınav güncelle (admin)
router.put('/:id', authMiddleware, adminMiddleware, examController.updateExam);
// Sınav sil (admin)
router.delete('/:id', authMiddleware, adminMiddleware, examController.deleteExam);
// Sınav detay
router.get('/:id', authMiddleware, examController.getExamDetail);
// Sınavı çözme ve sonucu kaydetme
router.post('/:id/submit', authMiddleware, examController.submitExam);
// Kullanıcı sınav sonuçları
router.get('/user/results', authMiddleware, examController.getUserResults);
// Admin: tüm sonuçlar
router.get('/admin/results', authMiddleware, adminMiddleware, examController.getAllResults);

module.exports = router;
