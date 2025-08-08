const express = require('express');
const router = express.Router();
const { getAllQuizzes, checkAnswer } = require('../controllers/quizController');

router.get('/', getAllQuizzes);
router.post('/:id/answer', checkAnswer);

module.exports = router;

