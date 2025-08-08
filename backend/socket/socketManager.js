const jwt = require('jsonwebtoken');
const User = require('../models/User');

class SocketManager {
  constructor() {
    this.io = null;
    this.connectedUsers = new Map(); // userId -> socketId
  }

  initialize(server) {
    this.io = require('socket.io')(server, {
      path: '/ispder/socket.io',
      cors: {
        origin: "*",
        methods: ["GET", "POST", "PUT", "DELETE"],
        credentials: true
      }
    });

    this.io.use(async (socket, next) => {
      try {
        const token = socket.handshake.auth.token;
        if (!token) {
          return next(new Error('Authentication error'));
        }

        const decoded = jwt.verify(token, process.env.JWT_SECRET);
        const user = await User.findById(decoded.userId);
        
        if (!user) {
          return next(new Error('User not found'));
        }

        socket.userId = user._id.toString();
        socket.user = user;
        next();
      } catch (error) {
        next(new Error('Authentication error'));
      }
    });

    this.io.on('connection', (socket) => {
      
      // Kullanıcıyı kaydet
      this.connectedUsers.set(socket.userId, socket.id);
      
      // Kullanıcıyı bildirim odasına ekle
      socket.join(`user_${socket.userId}`);
      
      // Forum konusuna katıl/ayrıl
      socket.on('join_topic', (topicId) => {
        if (topicId) {
          socket.join(`topic_${topicId}`);
        }
      });

      socket.on('leave_topic', (topicId) => {
        if (topicId) {
          socket.leave(`topic_${topicId}`);
        }
      });

      // Blog sayfasına katıl/ayrıl - TEK STANDART
      socket.on('join_blog', (blogId) => {
        if (blogId) {
          socket.join(`blog_${blogId}`);
        }
      });

      socket.on('leave_blog', (blogId) => {
        if (blogId) {
          socket.leave(`blog_${blogId}`);
        }
      });

      // Bildirim odasına katıl
      socket.on('join_user_notifications', (userId) => {
        if (userId && userId === socket.userId) {
          socket.join(`user_${userId}`);
        }
      });

      socket.on('disconnect', () => {
        this.connectedUsers.delete(socket.userId);
      });
    });

    return this.io;
  }

  // Belirli bir kullanıcıya bildirim gönder
  sendNotificationToUser(userId, notification) {
    if (this.io) {
      this.io.to(`user_${userId}`).emit('new_notification', notification);
    }
  }

  // Forum konusundaki herkese yeni post bildir
  sendNewPostToTopic(topicId, post) {
    if (this.io) {
      this.io.to(`topic_${topicId}`).emit('new_post', post);
    }
  }

  // Blog'daki herkese yeni yorum bildir - EVENT İSMİ YANLIŞ
  sendNewCommentToBlog(blogId, comment) {
    if (this.io) {
      this.io.to(`blog_${blogId}`).emit('new_blog_comment', comment);
    }
  }

  // Blog'daki herkese yorum silme bildir - YENİ FONKSYON
  sendCommentDeleteToBlog(blogId, commentData) {
    if (this.io) {
      this.io.to(`blog_${blogId}`).emit('comment_deleted', commentData);
    }
  }

  // Forum post'u topic'teki herkese gönder
  sendPostToTopic(topicId, postData) {
    if (this.io) {
      
      // DEBUG: Room kontrolü
      const room = this.io.sockets.adapter.rooms.get(`topic_${topicId}`);
      
      // Event gönder
      this.io.to(`topic_${topicId}`).emit('new_forum_post', postData);
    }
  }

  // Post silme event'i gönder
  sendDeletePostToTopic(topicId, data) {
    if (this.io) {
      this.io.to(`topic_${topicId}`).emit('delete_forum_post', data);
    }
  }

  // Kullanıcının online durumunu kontrol et
  isUserOnline(userId) {
    return this.connectedUsers.has(userId);
  }

  getIO() {
    return this.io;
  }
}

module.exports = new SocketManager();