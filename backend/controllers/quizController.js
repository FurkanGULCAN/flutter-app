const Quiz = require('../models/Quiz');

exports.getAllQuizzes = async (req, res) => {
  try {
    const quizzes = await Quiz.find();
    res.json(quizzes);
  } catch (err) {
    res.status(500).json({ message: 'Sorular alınamadı' });
  }
};

exports.checkAnswer = async (req, res) => {
  try {
    const quiz = await Quiz.findById(req.params.id);
    const isCorrect = quiz.correctAnswer === req.body.answer;
    res.json({ correct: isCorrect, explanation: quiz.explanation });
  } catch (err) {
    res.status(500).json({ message: 'Cevap kontrol edilemedi' });
  }
};

