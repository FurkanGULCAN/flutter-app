const mongoose = require('mongoose');
const Category = require('../models/ForumCategory');
const Topic = require('../models/ForumTopic'); // Bu satır doğru mu kontrol edin
const Post = require('../models/ForumPost');
const User = require('../models/User');
const notificationController = require('./notificationController'); // Bu satır eksik

// Kategorileri getir
exports.getCategories = async (req, res) => {
  try {
    const categories = await Category.find({ isActive: true })
      .sort({ order: 1 })
      .lean();

    // Her kategori için istatistikleri hesapla
    const categoriesWithStats = await Promise.all(
      categories.map(async (category) => {
        // Kategori altındaki konuları say
        const topicCount = await Topic.countDocuments({ category: category._id });
        
        // Kategori altındaki tüm postları say
        const topicIds = await Topic.find({ category: category._id }).distinct('_id');
        const postCount = await Post.countDocuments({ topic: { $in: topicIds } });
        
        // Son aktiviteyi bul
        const lastTopic = await Topic.findOne({ category: category._id })
          .sort({ createdAt: -1 })
          .populate('author', 'name');

        return {
          ...category,
          topicCount,
          postCount,
          lastActivity: lastTopic ? lastTopic.createdAt : null,
          lastPost: lastTopic ? {
            title: lastTopic.title,
            author: lastTopic.author,
            createdAt: lastTopic.createdAt
          } : null
        };
      })
    );

    res.json(categoriesWithStats);
  } catch (error) {
    res.status(500).json({ message: 'Kategoriler alınamadı' });
  }
};

// Kategori konularını getir
exports.getTopicsByCategory = async (req, res) => {
  try {
    const { categoryId } = req.params;
    const topics = await Topic.find({ category: categoryId })
      .populate('author', 'name role profileImage')
      .populate('category', 'name')
      .populate('lastReply.author', 'name')
      .sort({ isPinned: -1, createdAt: -1 });

    res.json(topics);
  } catch (error) {
    res.status(500).json({ message: 'Konular alınamadı' });
  }
};

// Konu detayını getir
exports.getTopic = async (req, res) => {
  try {
    const topic = await Topic.findById(req.params.id)
      .populate('author', 'name role profileImage createdAt forumStats')
      .populate('category', 'name color icon');

    if (!topic) {
      return res.status(404).json({ message: 'Konu bulunamadı' });
    }

    // Görüntüleme sayısını artır
    await Topic.findByIdAndUpdate(req.params.id, { $inc: { views: 1 } });

    res.json(topic);
  } catch (error) {
    res.status(500).json({ message: 'Konu alınamadı' });
  }
};

// Konu postlarını nested yapıda getir
exports.getTopicPosts = async (req, res) => {
  try {
    const { topicId } = req.params;
    console.log('getTopicPosts çağrıldı, topicId:', topicId);
    
    // Tüm postları getir
    const allPosts = await Post.find({ topic: topicId, isDeleted: false })
      .populate('author', 'name role profileImage createdAt forumStats')
      .populate({
        path: 'quotedPost',
        populate: {
          path: 'author',
          select: 'name role profileImage'
        }
      })
      .sort({ createdAt: 1 });

    console.log(`Topic ${topicId} için ${allPosts.length} post bulundu`);
    
    // Nested yapıya dönüştür
    const nestedPosts = buildNestedStructure(allPosts);

    console.log('Nested posts oluşturuldu, gönderiliyor');
    res.json(nestedPosts);
  } catch (error) {
    console.error('getTopicPosts hatası:', error);
    res.status(500).json({ message: 'Postlar alınamadı' });
  }
};

// Postları nested yapıya dönüştür
function buildNestedStructure(posts) {
  const postMap = new Map();
  const rootPosts = [];

  // Önce tüm postları map'e ekle
  posts.forEach(post => {
    const postObj = post.toObject();
    postObj.replies = [];
    postMap.set(post._id.toString(), postObj);
  });

  // Sonra parent-child ilişkilerini kur
  posts.forEach(post => {
    const postObj = postMap.get(post._id.toString());
    
    if (post.parentPost) {
      // Bu bir yanıt, parent'ına ekle
      const parentPost = postMap.get(post.parentPost.toString());
      if (parentPost) {
        parentPost.replies.push(postObj);
      }
    } else {
      // Bu bir ana post
      rootPosts.push(postObj);
    }
  });

  // Yanıtları tarihe göre sırala
  function sortReplies(posts) {
    posts.forEach(post => {
      if (post.replies && post.replies.length > 0) {
        post.replies.sort((a, b) => new Date(a.createdAt) - new Date(b.createdAt));
        sortReplies(post.replies);
      }
    });
  }

  sortReplies(rootPosts);
  return rootPosts;
}

// Yeni konu oluştur
exports.createTopic = async (req, res) => {
  try {
    console.log('createTopic çağrıldı:', req.body);
    const { title, content, category, tags } = req.body;
    
    console.log('Gelen veriler:', { title, content, category, tags });
    
    if (!title || !content || !category) {
      console.log('Eksik alanlar:', { title: !!title, content: !!content, category: !!category });
      return res.status(400).json({ 
        message: 'Başlık, içerik ve kategori zorunludur' 
      });
    }

    const topic = new Topic({
      title,
      content,
      category,
      tags: tags || [],
      author: req.user._id
    });

    await topic.save();
    
    // Kullanıcının forum istatistiklerini güncelle
    await User.findByIdAndUpdate(req.user._id, { 
      $inc: { 
        'forumStats.topicCount': 1,
        'forumStats.reputationPoints': 5 // Konu açma bonusu
      },
      $set: {
        'forumStats.lastActivity': new Date()
      }
    });

    await topic.populate('author', 'name role profileImage createdAt forumStats');
    await topic.populate('category', 'name color icon');

    res.status(201).json(topic);
  } catch (error) {
    res.status(500).json({ message: 'Konu oluşturulamadı' });
  }
};

// Yeni post oluşturma
exports.createPost = async (req, res) => {
  try {
    console.log('createPost çağrıldı:', req.body);
    console.log('User ID:', req.user._id);
    
    const { content, parentPost,quotedPost ,topicId} = req.body;
    
    console.log('Gelen veriler:', { content, parentPost, quotedPost, topicId });
    
    // Topic'in var olduğunu kontrol et
    const topic = await Topic.findById(topicId);
    if (!topic) {
      console.log('Topic bulunamadı:', topicId);
      return res.status(404).json({ message: 'Konu bulunamadı' });
    }
    
    console.log('Topic bulundu:', topic.title);
    
    // Topic kapalı mı kontrol et
    if (topic.isClosed || topic.isLocked) {
      return res.status(403).json({ message: 'Bu konu kapalı veya kilitli' });
    }
    
    // Post oluştur
    const post = new Post({
      content,
      author: req.user._id,
      topic: topicId,
      parentPost: parentPost || null,
      quotedPost: quotedPost || null // Eğer bir alıntı varsa
    });
    
    await post.save();
    
    // Post'u populate et
    const populatedPost = await Post.findById(post._id)
      .populate('author', 'name profileImage role')
      .populate('topic', 'title');
    

    // Topic'in reply count'ını artır ve son aktiviteyi güncelle
    const updateResult = await Topic.findByIdAndUpdate(topicId, {
      $inc: { replyCount: 1 },
      lastActivity: new Date(),
      lastReply: {
        author: req.user._id,
        createdAt: new Date()
      }
    });
    
    
    // Kullanıcının forum istatistiklerini güncelle
    await User.findByIdAndUpdate(req.user._id, {
      $inc: { 
        'forumStats.postCount': 1,
        'forumStats.reputationPoints': 2
      },
      $set: {
        'forumStats.lastActivity': new Date()
      }
    });
    
    // Socket event gönder
    const socketManager = require('../socket/socketManager');
    if (socketManager.sendPostToTopic) {
      socketManager.sendPostToTopic(topicId, {
        topicId: topicId,
        postId: post._id,
        authorId: req.user._id,
        authorName: req.user.name,
        content: content,
        createdAt: post.createdAt,
        parentPost: parentPost || null
      });
    }
    
    // Bildirim gönder (eğer yanıt ise)
    if (parentPost) {
      try {
        const parentPostData = await Post.findById(parentPost).populate('author');
        if (parentPostData && parentPostData.author._id.toString() !== req.user._id.toString()) {
          // Veritabanına bildirim kaydet
          await notificationController.createNotification({
            recipient: parentPostData.author._id,
            sender: req.user._id,
            type: 'forum_reply',
            title: 'Yanıtınız yanıtlandı',
            message: `${req.user.name} forum yanıtınızı yanıtladı`,
            topicId: topicId,
            postId: post._id,
            url: `/forum/topic/${topicId}#post-${post._id}`
          });

          // Anlık bildirim gönder
          const socketManager = require('../socket/socketManager');
          socketManager.sendNotificationToUser(parentPostData.author._id.toString(), {
            id: post._id,
            type: 'forum_reply',
            title: 'Yanıtınız yanıtlandı',
            message: `${req.user.name} forum yanıtınızı yanıtladı`,
            sender: {
              id: req.user._id,
              name: req.user.name
            },
            topicId: topicId,
            postId: post._id,
            createdAt: new Date(),
            read: false
          });
        }
      } catch (notificationError) {
        console.error('Bildirim gönderme hatası:', notificationError);
      }
    }
    if (quotedPost) {
      try {
        const quotedPostData = await Post.findById(quotedPost).populate('author');
        if (quotedPostData && quotedPostData.author._id.toString() !== req.user._id.toString()) {
          // Veritabanına bildirim kaydet
          await notificationController.createNotification({
            recipient: quotedPostData.author._id,
            sender: req.user._id,
            type: 'forum_reply',
            title: 'Yanıtınız alıntıladı',
            message: `${req.user.name} forum yanıtınızı alıntıladı`,
            topicId: topicId,
            postId: post._id,
            url: `/forum/topic/${topicId}#post-${post._id}`
          });

          // Anlık bildirim gönder
          const socketManager = require('../socket/socketManager');
          socketManager.sendNotificationToUser(quotedPostData.author._id.toString(), {
            id: post._id,
            type: 'forum_quote',
            title: 'Yanıtınız alıntıladı',
            message: `${req.user.name} forum yanıtınızı alıntıladı`,
            sender: {
              id: req.user._id,
              name: req.user.name
            },
            topicId: topicId,
            postId: post._id,
            createdAt: new Date(),
            read: false
          });
        }
      } catch (notificationError) {
        console.error('Alıntı bildirimi gönderme hatası:', notificationError);
      }
    }
    
    console.log('Post başarıyla oluşturuldu:', post._id);
    console.log('Populated post:', JSON.stringify(populatedPost, null, 2));
    
    res.status(201).json(populatedPost);
  } catch (error) {
    console.error('createPost hatası:', error);
    res.status(500).json({ 
      message: 'Post oluşturulurken hata oluştu',
      error: error.message 
    });
  }
};

// Konu silme
exports.deleteTopic = async (req, res) => {
  try {
    const { id } = req.params;
    
    const topic = await Topic.findById(id);
    if (!topic) {
      return res.status(404).json({ message: 'Konu bulunamadı' });
    }

    if (topic.author.toString() !== req.user._id.toString() && req.user.role !== 'admin') {
      return res.status(403).json({ message: 'Bu işlem için yetkiniz yok' });
    }

    // Konuya ait tüm postları bul
    const posts = await Post.find({ topic: id });
    
    // Her post sahibinin forum istatistiklerini güncelle
    for (const post of posts) {
      await User.findByIdAndUpdate(post.author, {
        $inc: { 
          'forumStats.postCount': -1,
          'forumStats.reputationPoints': -2
        }
      });
    }

    // Konu sahibinin forum istatistiklerini güncelle
    await User.findByIdAndUpdate(topic.author, {
      $inc: { 
        'forumStats.topicCount': -1,
        'forumStats.reputationPoints': -5
      }
    });

    // Konuya ait tüm postları sil
    await Post.deleteMany({ topic: id });
    
    // Konu sil
    await Topic.findByIdAndDelete(id);



    res.json({ message: 'Konu başarıyla silindi' });
  } catch (error) {
    res.status(500).json({ message: 'Konu silinemedi' });
  }
};

// Post silme
exports.deletePost = async (req, res) => {
  try {
    const { id } = req.params;
    
    const post = await Post.findById(id);
    if (!post) {
      return res.status(404).json({ message: 'Post bulunamadı' });
    }

    if (post.author.toString() !== req.user._id.toString() && req.user.role !== 'admin') {
      return res.status(403).json({ message: 'Bu işlem için yetkiniz yok' });
    }

    // Post sahibinin forum istatistiklerini güncelle
    await User.findByIdAndUpdate(post.author, {
      $inc: { 
        'forumStats.postCount': -1,
        'forumStats.reputationPoints': -2
      }
    });

    // Bu postun alt yanıtlarını bul ve sil (onları da isDeleted yap)
    const childPosts = await Post.find({ parentPost: id });
    for (const childPost of childPosts) {
      await User.findByIdAndUpdate(childPost.author, {
        $inc: { 
          'forumStats.postCount': -1,
          'forumStats.reputationPoints': -2
        }
      });
      // Alt yanıtları da isDeleted yap
      await Post.findByIdAndUpdate(childPost._id, { isDeleted: true });
    }
    
    // Ana post'u isDeleted yap
    await Post.findByIdAndUpdate(id, { isDeleted: true });

    // Topic'in yanıt sayısını güncelle
    const remainingPosts = await Post.countDocuments({ topic: post.topic, isDeleted: false });
    await Topic.findByIdAndUpdate(post.topic, {
      replyCount: remainingPosts
    });

    // Socket event gönder
    const socketManager = require('../socket/socketManager');
    if (socketManager.sendDeletePostToTopic) {
      socketManager.sendDeletePostToTopic(post.topic, {
        topicId: post.topic,
        postId: id,
        authorId: req.user._id,
        authorName: req.user.name,
        deletedAt: new Date()
      });
    }

    res.json({ message: 'Post başarıyla silindi' });
  } catch (error) {
    res.status(500).json({ message: 'Post silinemedi' });
  }
};

// Forum istatistikleri
exports.getForumStats = async (req, res) => {
  try {
    const totalTopics = await Topic.countDocuments();
    const totalPosts = await Post.countDocuments();
    const totalUsers = await User.countDocuments();
    
    const fifteenMinutesAgo = new Date(Date.now() - 15 * 60 * 1000);
    const onlineUsers = await User.countDocuments({ 
      lastActivity: { $gte: fifteenMinutesAgo } 
    });

    res.json({
      totalTopics,
      totalPosts,
      totalUsers,
      onlineUsers
    });
  } catch (error) {
    res.status(500).json({ 
      totalTopics: 0,
      totalPosts: 0,
      totalUsers: 0,
      onlineUsers: 0
    });
  }
};

// Admin fonksiyonları
exports.getAllCategoriesAdmin = async (req, res) => {
  try {
    const categories = await Category.find().sort({ order: 1 });
    res.json(categories);
  } catch (error) {
    res.status(500).json({ message: 'Kategoriler alınamadı' });
  }
};

exports.createCategory = async (req, res) => {
  try {
    const category = new Category(req.body);
    await category.save();
    res.status(201).json(category);
  } catch (error) {
    res.status(500).json({ message: 'Kategori oluşturulamadı' });
  }
};

exports.updateCategory = async (req, res) => {
  try {
    const category = await Category.findByIdAndUpdate(
      req.params.id,
      req.body,
      { new: true }
    );
    res.json(category);
  } catch (error) {
    res.status(500).json({ message: 'Kategori güncellenemedi' });
  }
};

exports.deleteCategory = async (req, res) => {
  try {
    await Category.findByIdAndDelete(req.params.id);
    res.json({ message: 'Kategori silindi' });
  } catch (error) {
    res.status(500).json({ message: 'Kategori silinemedi' });
  }
};

exports.getCategoryStats = async (req, res) => {
  try {
    const stats = await Category.aggregate([
      {
        $lookup: {
          from: 'forumtopics',
          localField: '_id',
          foreignField: 'category',
          as: 'topics'
        }
      },
      {
        $project: {
          name: 1,
          topicCount: { $size: '$topics' }
        }
      }
    ]);
    
    res.json(stats);
  } catch (error) {
    res.status(500).json({ message: 'İstatistikler alınamadı' });
  }
};

// Alıntı için post getir
exports.quotePost = async (req, res) => {
  try {
    const { id } = req.params;
    const post = await Post.findById(id)
      .populate('author', 'name profileImage role');
    
    if (!post) {
      return res.status(404).json({ message: 'Post bulunamadı' });
    }
    
    res.json(post);
  } catch (error) {
    res.status(500).json({ message: 'Alıntı alınamadı' });
  }
};

// Reaksiyon ekleme/kaldırma
exports.addReaction = async (req, res) => {
  try {
    const { id } = req.params;
    const { type } = req.body; // like, dislike, love, laugh, angry
    
    const post = await Post.findById(id);
    if (!post) {
      return res.status(404).json({ message: 'Post bulunamadı' });
    }
    
    const existingReaction = post.reactions.find(
      r => r.user.toString() === req.user._id.toString()
    );
    
    if (existingReaction) {
      if (existingReaction.type === type) {
        // Aynı reaksiyonu kaldır
        post.reactions = post.reactions.filter(
          r => r.user.toString() !== req.user._id.toString()
        );
      } else {
        // Reaksiyon türünü değiştir
        existingReaction.type = type;
      }
    } else {
      // Yeni reaksiyon ekle
      post.reactions.push({
        user: req.user._id,
        type
      });
    }
    
    await post.save();
    
    // Sadece reactions array'ini döndür
    res.json(post.reactions);
  } catch (error) {
    res.status(500).json({ message: 'Reaksiyon eklenemedi' });
  }
};

