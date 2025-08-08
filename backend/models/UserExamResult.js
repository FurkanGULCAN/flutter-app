const mongoose = require('mongoose');

const UserExamResultSchema = new mongoose.Schema({
  user: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  exam: { type: mongoose.Schema.Types.ObjectId, ref: 'Exam', required: true },
  answers: [{ questionId: String, answer: String }],
  score: Number,
  completedAt: Date,
  duration: Number // saniye cinsinden harcanan süre
});

module.exports = mongoose.model('UserExamResult', UserExamResultSchema);
