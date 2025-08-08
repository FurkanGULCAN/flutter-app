const multer = require('multer');
const path = require('path');

// Soru görselleri için multer konfigürasyonu
const questionImageStorage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, 'uploads/questions/');
  },
  filename: (req, file, cb) => {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    cb(null, 'question-' + uniqueSuffix + path.extname(file.originalname));
  }
});

const questionImageUpload = multer({
  storage: questionImageStorage,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5MB limit
  fileFilter: (req, file, cb) => {
    if (file.mimetype.startsWith('image/')) {
      cb(null, true);
    } else {
      cb(new Error('Sadece görsel dosyaları kabul edilir!'));
    }
  }
});

module.exports = {
  questionImageUpload
};
