const express = require('express');
const router = express.Router();
const {
  getAllBlogs,
  getBlogById,
  createBlog,
  updateBlog,
  deleteBlog,
  addComment,
  deleteComment,
  getBlogAndIncreaseViews,
  getBlogsWithPagination,
  getBlogComments,
  getAllBlogsManage,
  uploadImage
} = require('../controllers/blogController');
const auth = require('../middleware/authMiddleware');
const { checkCommentRestriction, checkPostRestriction } = require('../middleware/restrictionMiddleware');

// Admin blog yönetimi için özel endpoint (tüm blogları getirir - taslak dahil)
router.get('/manage', auth, getAllBlogsManage);

// Ana sayfa için sayfalama endpoint'i
router.get('/paginated', getBlogsWithPagination);

// Blog görüntüleme (views artırır)
router.get('/:id/view', getBlogAndIncreaseViews);

// Tüm blogları getir (basit liste)
router.get('/', getAllBlogs);

// Tek blog detayı
router.get('/:id', getBlogById);

// Blog işlemleri (auth gerekli)
router.post('/', auth, checkPostRestriction, uploadImage, createBlog);
router.put('/:id', auth, uploadImage, updateBlog);
router.delete('/:id', auth, deleteBlog);

// Yorum işlemleri - tutarlı parametre isimleri kullan
router.get('/:id/comments', getBlogComments);
router.post('/:id/comments', auth, checkCommentRestriction, addComment);
router.delete('/:id/comments/:commentId', auth, deleteComment);

module.exports = router;

