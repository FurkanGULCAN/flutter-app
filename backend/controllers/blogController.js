const Blog = require('../models/Blog');
const Comment = require('../models/Comment');
const User = require('../models/User');
const multer = require('multer');
const path = require('path');

// Multer ayarları
const storage = multer.diskStorage({
  destination: function (req, file, cb) {
    cb(null, 'uploads/blog-images/') // Resimler bu klasöre kaydedilecek
  },
  filename: function (req, file, cb) {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    cb(null, file.fieldname + '-' + uniqueSuffix + path.extname(file.originalname));
  }
});

const upload = multer({ 
  storage: storage,
  fileFilter: function (req, file, cb) {
    // Sadece resim dosyalarına izin ver
    if (file.mimetype.startsWith('image/')) {
      cb(null, true);
    } else {
      cb(new Error('Sadece resim dosyaları yüklenebilir!'), false);
    }
  },
  limits: {
    fileSize: 5 * 1024 * 1024 // 5MB limit
  }
});

// Tüm blogları getir (basit liste - ana sayfa için)
exports.getAllBlogs = async (req, res) => {
  try {
    const blogs = await Blog.find({ status: 'published' })
      .populate('author', 'name email profileImage')
      .sort({ createdAt: -1 });
    
    res.json(blogs);
  } catch (err) {
    res.status(500).json({ message: 'Bloglar alınamadı' });
  }
};

// Tüm blogları getir (sayfalama ile - ana sayfa için)
exports.getBlogsWithPagination = async (req, res) => {
  try {
    const page = parseInt(req.query.page) || 1;
    const limit = parseInt(req.query.limit) || 12;
    const skip = (page - 1) * limit;
    
    
    const blogs = await Blog.find({ status: 'published' })
      .populate('author', 'name email profileImage')
      .sort({ createdAt: -1 })
      .skip(skip)
      .limit(limit);
      
    const total = await Blog.countDocuments({ status: 'published' });
    
    
    res.json({
      blogs,
      currentPage: page,
      totalPages: Math.ceil(total / limit),
      totalBlogs: total
    });
  } catch (err) {
    res.status(500).json({ message: 'Bloglar alınamadı' });
  }
};

// Tüm blogları detaylı şekilde getir (admin yönetimi için)
exports.getAllBlogsManage = async (req, res) => {
  try {
    const blogs = await Blog.find()
      .populate('author', 'name email')
      .sort({ createdAt: -1 });
    res.json(blogs);
  } catch (err) {
    res.status(500).json({ message: 'Bloglar alınamadı' });
  }
};

// Yeni blog ekle
exports.createBlog = async (req, res) => {
  try {
    const { 
      title, 
      content, 
      excerpt, 
      category, 
      tags, 
      status, 
      featuredImage,
      date 
    } = req.body;
    const userId = req.user.id;

    
    // Tags'i parse et
    let parsedTags = [];
    if (tags) {
      try {
        parsedTags = Array.isArray(tags) ? tags : JSON.parse(tags);
      } catch (e) {
        parsedTags = [];
      }
    }
    
    const blog = new Blog({
      title,
      content,
      excerpt: excerpt || '',
      category: category || 'Genel',
      tags: parsedTags,
      status: status || 'published',
      image: req.file ? req.file.filename : null,
      featuredImage: req.file ? `/uploads/blog-images/${req.file.filename}` : (featuredImage || ''),
      author: userId,
      date: date || new Date()
    });
    
    await blog.save();
    
    const populatedBlog = await Blog.findById(blog._id).populate('author', 'name email');
    res.status(201).json(populatedBlog);
  } catch (err) {
    res.status(500).json({ message: 'Blog eklenemedi: ' + err.message });
  }
};

// Blog güncelleme
exports.updateBlog = async (req, res) => {
  try {
    const { 
      title, 
      content, 
      excerpt, 
      category, 
      tags, 
      status, 
      featuredImage,
      date 
    } = req.body;
    
    // Tags'i parse et
    let parsedTags = [];
    if (tags) {
      try {
        parsedTags = Array.isArray(tags) ? tags : JSON.parse(tags);
      } catch (e) {
        parsedTags = [];
      }
    }
    
    const updateData = { 
      title, 
      content, 
      excerpt,
      category,
      tags: parsedTags,
      status,
      date,
      updatedAt: new Date()
    };
    

    // Görsel tamamen kaldırılmak isteniyorsa
    if (req.body.clearImage === 'true') {
      updateData.image = null;
      updateData.featuredImage = '';
    } else if (req.file) {
      // Yeni resim yüklendiyse güncelle
      updateData.image = req.file.filename;
      updateData.featuredImage = `/uploads/blog-images/${req.file.filename}`;
    } else {
      updateData.featuredImage = featuredImage;
    }
    
    const blog = await Blog.findByIdAndUpdate(
      req.params.id,
      updateData,
      { new: true }
    ).populate('author', 'name email');
    
    if (!blog) {
      return res.status(404).json({ message: 'Blog bulunamadı' });
    }
    
    res.json(blog);
  } catch (err) {
    res.status(500).json({ message: 'Blog güncellenemedi: ' + err.message });
  }
};

// Blog görüntüle ve views artır
exports.getBlogAndIncreaseViews = async (req, res) => {
  try {
    const blog = await Blog.findByIdAndUpdate(
      req.params.id,
      { $inc: { views: 1 } },
      { new: true }
    ).populate('author', 'name email profileImage');
    
    if (!blog) {
      return res.status(404).json({ message: 'Blog bulunamadı' });
    }
    
    res.json(blog);
  } catch (err) {
    res.status(500).json({ message: 'Blog alınamadı' });
  }
};

// Tek blog detayını getir
exports.getBlogById = async (req, res) => {
  try {
    const blog = await Blog.findById(req.params.id).populate('author', 'name email');
    if (!blog) {
      return res.status(404).json({ message: 'Blog bulunamadı' });
    }
    res.json(blog);
  } catch (err) {
    res.status(500).json({ message: 'Blog alınamadı' });
  }
};

// Blog silme
exports.deleteBlog = async (req, res) => {
  try {
    const blog = await Blog.findByIdAndDelete(req.params.id);
    if (!blog) {
      return res.status(404).json({ message: 'Blog bulunamadı' });
    }
    
    // Blog silinirken yorumlarını da sil
    await Comment.deleteMany({ blog: req.params.id });

    res.json({ message: 'Blog başarıyla silindi' });
  } catch (err) {
    res.status(500).json({ message: 'Blog silinemedi' });
  }
};

// ===================== YORUM FONKSİYONLARI =====================

// Blog yorumlarını getir (sonsuz seviyeli yanıtları ile birlikte)
exports.getBlogComments = async (req, res) => {
  try {
    const comments = await Comment.find({ 
      blog: req.params.id
    })
      .populate('author', 'name profileImage')
      .sort({ createdAt: -1 });

    const commentsWithReplies = await Promise.all(
      comments.map(async (comment) => {
        const commentObj = comment.toObject();
        commentObj.replies = await getNestedReplies(comment._id);
        return commentObj;
      })
    );
    res.json(commentsWithReplies);
  } catch (err) {
    res.status(500).json({ message: 'Yorumlar getirilemedi' });
  }
};

// Sonsuz seviyeli yanıtları getiren yardımcı fonksiyon
const getNestedReplies = async (parentId) => {
  try {

    const replies = await Comment.find({ parentComment: parentId })
      .populate('author', 'name profileImage')
      .sort({ createdAt: 1 });

    const repliesWithNested = await Promise.all(
      replies.map(async (reply) => {
        const replyObj = reply.toObject();
        replyObj.replies = await getNestedReplies(reply._id);
        return replyObj;
      })
    );

    return repliesWithNested;
  } catch (error) {
    return [];
  }
};

// Yorum ekleme (mevcut fonksiyonu güncelle)
exports.addComment = async (req, res) => {
  try {
    const { content, parentId = null } = req.body;
    const { id } = req.params;

    if (!content || !content.trim()) {
      return res.status(400).json({ message: 'Yorum içeriği gerekli' });
    }

    const blog = await Blog.findById(id).populate('author', 'name');
    if (!blog) {
      return res.status(404).json({ message: 'Blog bulunamadı' });
    }

    let parentComment = null;
    if (parentId) {
      parentComment = await Comment.findById(parentId).populate('author', 'name');
      if (!parentComment) {
        return res.status(404).json({ message: 'Ana yorum bulunamadı' });
      }
    }

    const comment = new Comment({
      content: content.trim(),
      author: req.user._id,
      blog: id,
      parentComment: parentId
    });

    await comment.save();

    // Populate comment with author info
    const populatedComment = await Comment.findById(comment._id)
      .populate('author', 'name profileImage')
      .populate('parentComment');

    // Blog'daki yorum sayısını güncelle
    await Blog.findByIdAndUpdate(id, {
      $inc: { commentsCount: 1 }
    });

    // Socket event gönder - BU KISMI KONTROL EDİN
    const socketManager = require('../socket/socketManager');
    socketManager.sendNewCommentToBlog(req.params.id, {
      blogId: req.params.id,
      commentId: comment._id,
      authorId: req.user._id,
      authorName: req.user.name,
      content: comment.content,
      isReply: !!comment.parentComment,
      parentCommentId: comment.parentComment || null,
      createdAt: comment.createdAt
    });

    // BİLDİRİM SİSTEMİNİ EKLE - Bu kısmı düzelt
    try {
      // Yanıt veriyorsa, ana yorum sahibine de bildirim gönder
      if (parentComment && parentComment.author._id.toString() !== req.user._id.toString()) {
        const notification = {
          type: 'comment_reply',
          title: '💬 Yorumunuza Yanıt',
          message: `${req.user.name} yorumunuza yanıt verdi: "${content.substring(0, 50)}..."`,
          blogId: id,
          blogTitle: blog.title,
          blogCategory: blog.category, // <-- kategori eklendi
          commentId: comment._id,
          authorId: req.user._id,
          authorName: req.user.name,
          createdAt: new Date()
        };
        
        // EKSIK: Bildirimi veritabanına kaydet
        const Notification = require('../models/Notification'); // Model import et
        const savedNotification = await Notification.create({
          recipient: parentComment.author._id,
          sender: req.user._id,
          type: 'comment_reply',
          title: notification.title,
          message: notification.message,
          blogId: id,
          commentId: comment._id,
          isRead: false
        });
        
        // EKSIK: Socket ile bildirimi gönder
        socketManager.sendNotificationToUser(parentComment.author._id.toString(), {
          ...notification,
          _id: savedNotification._id
        });
      }
      
    } catch (notificationError) {
    }


    res.status(201).json(populatedComment);
  } catch (error) {
    res.status(500).json({ message: 'Yorum eklenemedi' });
  }
};

// Yorum sil
exports.deleteComment = async (req, res) => {
  try {
    const { id, commentId } = req.params;
    
    // Önce yorumu bul ve yetki kontrolü yap
    const comment = await Comment.findById(commentId);
    if (!comment) {
      return res.status(404).json({ message: 'Yorum bulunamadı' });
    }
    
    // Yetki kontrolü
    if (comment.author.toString() !== req.user._id.toString() && req.user.role !== 'admin') {
      return res.status(403).json({ message: 'Bu yorumu silme yetkiniz yok' });
    }
    
    // Recursive function to delete comment and all its replies
    const deleteCommentAndReplies = async (commentId) => {
      // Bu yorumun tüm yanıtlarını bul
      const replies = await Comment.find({ parentComment: commentId });
      
      // Önce tüm yanıtları sil (recursive)
      for (const reply of replies) {
        await deleteCommentAndReplies(reply._id);
      }
      
      // Sonra bu yorumu sil
      await Comment.findByIdAndDelete(commentId);
      
      return replies.length + 1; // Silinen yorum sayısı
    };
    
    // Yorumu ve tüm alt yanıtlarını sil
    const deletedCount = await deleteCommentAndReplies(commentId);
    
    // Blog'daki yorum sayısını güncelle
    await Blog.findByIdAndUpdate(id, {
      $inc: { commentsCount: -deletedCount }
    });
    
    // Socket event gönder
    const socketManager = require('../socket/socketManager');
    socketManager.sendCommentDeleteToBlog(id, {
      blogId: id,
      commentId: commentId,
      deletedBy: req.user._id,
      deletedByName: req.user.name,
      deletedCount: deletedCount,
      deletedAt: new Date().toISOString()
    });
    
    res.json({ 
      message: 'Yorum ve tüm yanıtları silindi',
      deletedCount: deletedCount
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// Upload middleware'ini export et
exports.uploadImage = upload.single('image');


