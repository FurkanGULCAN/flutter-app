const express = require('express');
const http = require('http');
const socketManager = require('./socket/socketManager');
const cors = require('cors');
const mongoose = require('mongoose');
const path = require('path');
const dotenv = require('dotenv');
const envFile = `.env.${process.env.NODE_ENV || 'development'}`;
dotenv.config({ path: envFile });

const app = express();
const server = http.createServer(app);

// Socket.IO'yu başlat
const io = socketManager.initialize(server);

// Global erişim için
global.io = io;

// Middleware'ler
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Static dosyalar
app.use('/api/uploads', express.static(path.join(__dirname, 'uploads')));
app.use('/api/templates', express.static(path.join(__dirname, 'templates')));
// Routes
app.use('/api/auth', require('./routes/authRoutes'));
app.use('/api/users', require('./routes/userRoutes'));
app.use('/api/blogs', require('./routes/blogRoutes'));
app.use('/api/forum', require('./routes/forumRoutes'));
app.use('/api/notifications', require('./routes/notificationRoutes'));
app.use('/api/contact', require('./routes/contactRoutes'));
app.use('/api/exams', require('./routes/examRoutes'));

// Test route
app.get('/api/test', (req, res) => {
  res.json({ message: 'API çalışıyor!' });
});

// Database connection
console.log('MongoDB bağlantısı deneniyor...');
mongoose.connect(process.env.MONGO_URI, {
  useNewUrlParser: true,
  useUnifiedTopology: true
}).then(() => {
  console.log('MongoDB bağlantısı başarılı!');
}).catch((error) => {
  console.error('MongoDB bağlantı hatası:', error);
});

// server.listen kullanın app.listen yerine
const PORT = process.env.PORT || 5000;
server.listen(PORT, () => {
  console.log(`Server ${PORT} portunda çalışıyor`);
});

module.exports = app;
