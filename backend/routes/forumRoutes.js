const express = require('express');
const router = express.Router();
const {
  // Public endpoints
  getCategories,
  getTopicsByCategory,
  getTopic,
  createTopic,
  getTopicPosts,
  createPost,
  quotePost,
  addReaction,
  deletePost,
  // Admin endpoints
  getAllCategoriesAdmin,
  createCategory,
  updateCategory,
  deleteCategory,
  getCategoryStats,
  getForumStats
} = require('../controllers/forumController');
const auth = require('../middleware/authMiddleware');

// Public routes
router.get('/categories', getCategories);
router.get('/categories/:categoryId/topics', getTopicsByCategory);
router.get('/topics/:id', getTopic);
router.get('/topics/:topicId/posts', getTopicPosts);
router.get('/stats', getForumStats);

// Authenticated routes
router.post('/topics', auth, createTopic);
router.post('/posts', auth, createPost);
router.get('/posts/:id/quote', auth, quotePost);
router.post('/posts/:id/reaction', auth, addReaction);
router.delete('/posts/:id', auth, deletePost);

// Admin routes
router.get('/admin/categories', auth, getAllCategoriesAdmin);
router.post('/admin/categories', auth, createCategory);
router.put('/admin/categories/:id', auth, updateCategory);
router.delete('/admin/categories/:id', auth, deleteCategory);
router.get('/admin/categories/stats', auth, getCategoryStats);

module.exports = router;

