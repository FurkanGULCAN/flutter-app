const express = require('express');
const router = express.Router();
const { register, login, sendEmailVerification, verifyEmailCode, forgotPassword, resetPassword } = require('../controllers/authController');
const registerUpload = require('../middleware/registerUploadMiddleware');

router.post('/register', registerUpload.fields([
  { name: 'cvFile', maxCount: 1 },
  { name: 'diplomaFile', maxCount: 10 }
]), register);
router.post('/login', login);
router.post('/send-email-verification', sendEmailVerification);
router.post('/verify-email-code', verifyEmailCode);
router.post('/forgot-password', forgotPassword);
router.post('/reset-password', resetPassword);

module.exports = router;

