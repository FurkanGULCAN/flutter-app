const mongoose = require('mongoose');

const QuestionSchema = new mongoose.Schema({
  text: String,
  options: [String],
  correctAnswer: String,
  image: String // Görsel dosya yolu (isteğe bağlı)
});

const ExamSchema = new mongoose.Schema({
  title: { type: String, required: true },
  duration: { type: Number, required: true }, // dakika cinsinden
  questions: [QuestionSchema],
  createdAt: { type: Date, default: Date.now }
});

module.exports = mongoose.model('Exam', ExamSchema);
