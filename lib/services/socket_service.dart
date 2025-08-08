import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'user_storage_service.dart';

class SocketService {
  static SocketService? _instance;
  static SocketService get instance => _instance ??= SocketService._();
  
  SocketService._();
  
  IO.Socket? _socket;
  bool _isConnected = false;
  String? _currentUserId;
  
  // Bildirim callback'leri
  Function(Map<String, dynamic>)? onNewNotification;
  Function(Map<String, dynamic>)? onNewForumPost;
  
  // Socket'e bağlan
  Future<void> connect() async {
    if (_isConnected) return;
    
    try {
      final token = await UserStorageService.getAuthToken();
      final userData = await UserStorageService.getUserData();
      
      if (token == null || userData == null) {
        print('SocketService: Token veya user data bulunamadı');
        return;
      }
      
      _currentUserId = userData['id']?.toString();
      
      _socket = IO.io('http://localhost:3000', {
        'path': '/ispder/socket.io',
        'transports': ['websocket'],
        'auth': {'token': token},
        'autoConnect': false,
      });
      
      _setupEventListeners();
      _socket!.connect();
      
      print('SocketService: Bağlantı kurulmaya çalışılıyor...');
      
    } catch (e) {
      print('SocketService bağlantı hatası: $e');
    }
  }
  
  void _setupEventListeners() {
    _socket!.onConnect((_) {
      _isConnected = true;
      print('SocketService: Bağlantı kuruldu - User ID: $_currentUserId');
    });
    
    _socket!.onDisconnect((_) {
      _isConnected = false;
      print('SocketService: Bağlantı kesildi');
    });
    
    _socket!.onError((error) {
      print('SocketService hatası: $error');
    });
    
    // Yeni bildirim geldiğinde
    _socket!.on('new_notification', (data) {
      print('SocketService: Yeni bildirim geldi: $data');
      if (onNewNotification != null) {
        onNewNotification!(Map<String, dynamic>.from(data));
      }
    });
    
    // Yeni forum post geldiğinde
    _socket!.on('new_forum_post', (data) {
      print('SocketService: Yeni forum post: $data');
      if (onNewForumPost != null) {
        onNewForumPost!(Map<String, dynamic>.from(data));
      }
    });
  }
  
  // Forum konusuna katıl
  void joinForumTopic(String topicId) {
    if (_isConnected && _socket != null) {
      _socket!.emit('join_forum_topic', topicId);
      print('SocketService: Forum konusuna katıldı: $topicId');
    }
  }
  
  // Forum konusundan ayrıl
  void leaveForumTopic(String topicId) {
    if (_isConnected && _socket != null) {
      _socket!.emit('leave_forum_topic', topicId);
      print('SocketService: Forum konusundan ayrıldı: $topicId');
    }
  }
  
  // Bağlantıyı kes
  void disconnect() {
    if (_socket != null) {
      _socket!.disconnect();
      _socket = null;
      _isConnected = false;
      print('SocketService: Bağlantı kapatıldı');
    }
  }
  
  // Bağlantı durumunu kontrol et
  bool get isConnected => _isConnected;
  
  // Current user ID
  String? get currentUserId => _currentUserId;
}
