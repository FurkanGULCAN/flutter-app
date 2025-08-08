// Sınav güncelle (admin)
exports.updateExam = async (req, res) => {
  try {
    const { title, duration, questions } = req.body;
    const exam = await Exam.findById(req.params.id);
    if (!exam) return res.status(404).json({ success: false, message: 'Sınav bulunamadı' });
    exam.title = title;
    exam.duration = duration;
    exam.questions = questions;
    await exam.save();
    res.json({ success: true, exam });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Sınav güncellenemedi', error: err.message });
  }
};
const Exam = require('../models/Exam');
const UserExamResult = require('../models/UserExamResult');
const xlsx = require('xlsx');
const path = require('path');

// Sınav sil (admin)
exports.deleteExam = async (req, res) => {
  try {
    const exam = await Exam.findById(req.params.id);
    if (!exam) return res.status(404).json({ success: false, message: 'Sınav bulunamadı' });
    
    // Önce bu sınava ait sonuçları sil
    await UserExamResult.deleteMany({ exam: req.params.id });
    
    // Sonra sınavı sil
    await Exam.findByIdAndDelete(req.params.id);
    
    res.json({ success: true, message: 'Sınav başarıyla silindi' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Sınav silinemedi', error: err.message });
  }
};

// Soru görseli yükleme (admin)
exports.uploadQuestionImage = async (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({ success: false, message: 'Görsel dosyası bulunamadı' });
    }
    
    const imageUrl = `/uploads/questions/${req.file.filename}`;
    res.json({ success: true, imageUrl });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Görsel yüklenemedi', error: err.message });
  }
};

// Sınav ekle (admin)
exports.createExam = async (req, res) => {
  try {
    const { title, duration, questions } = req.body;
    const exam = new Exam({ title, duration, questions });
    await exam.save();
    res.json({ success: true, exam });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Sınav eklenemedi', error: err.message });
  }
};

// Excel ile sınav yükle (admin)
exports.uploadExam = async (req, res) => {
  try {
    const filePath = req.file.path;
    const workbook = xlsx.readFile(filePath);
    const sheet = workbook.Sheets[workbook.SheetNames[0]];
    const rows = xlsx.utils.sheet_to_json(sheet);
    const questions = rows.map(row => ({
      text: row['Soru'],
      options: [row['A'], row['B'], row['C'], row['D'], row['E']].filter(Boolean),
      correctAnswer: row['Doğru Cevap']
    }));
    const { title, duration } = req.body;
    const exam = new Exam({ title, duration, questions });
    await exam.save();
    res.json({ success: true, exam });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Excelden sınav yüklenemedi', error: err.message });
  }
};

// Sınavları listele
exports.getExams = async (req, res) => {
  try {
    const exams = await Exam.find({}, 'title duration createdAt questions');
    res.json(exams);
  } catch (err) {
    res.status(500).json({ message: 'Sınavlar alınamadı' });
  }
};

// Sınav detay (sorularla)
exports.getExamDetail = async (req, res) => {
  try {
    const exam = await Exam.findById(req.params.id);
    if (!exam) return res.status(404).json({ message: 'Sınav bulunamadı' });
    res.json(exam);
  } catch (err) {
    res.status(500).json({ message: 'Sınav alınamadı' });
  }
};

// Sınavı çözme ve sonucu kaydetme
exports.submitExam = async (req, res) => {
  try {
    const { answers, duration } = req.body; // answers: [{questionId, answer}]
    const exam = await Exam.findById(req.params.id);
    if (!exam) return res.status(404).json({ message: 'Sınav bulunamadı' });
    let score = 0;
    exam.questions.forEach(q => {
      const userAnswer = answers.find(a => a.questionId == q._id.toString());
      if (userAnswer && userAnswer.answer === q.correctAnswer) score++;
    });
    const userExamResult = new UserExamResult({
      user: req.user._id,
      exam: exam._id,
      answers,
      score,
      completedAt: new Date(),
      duration
    });
    await userExamResult.save();
    res.json({ success: true, score, total: exam.questions.length });
  } catch (err) {
    res.status(500).json({ message: 'Sınav kaydedilemedi', error: err.message });
  }
};

// Kullanıcının sınav sonuçları
exports.getUserResults = async (req, res) => {
  try {
    const results = await UserExamResult.find({ user: req.user._id }).populate('exam', 'title');
    res.json(results);
  } catch (err) {
    res.status(500).json({ message: 'Sonuçlar alınamadı' });
  }
};

// Admin: tüm kullanıcıların sınav sonuçları
exports.getAllResults = async (req, res) => {
  try {
    const results = await UserExamResult.find().populate('user', 'name email').populate('exam', 'title');
    res.json(results);
  } catch (err) {
    res.status(500).json({ message: 'Sonuçlar alınamadı' });
  }
};
