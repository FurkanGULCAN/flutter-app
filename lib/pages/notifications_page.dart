import 'package:flutter/material.dart';
import '../services/notification_service.dart';
import '../services/user_service.dart';

class NotificationsPage extends StatefulWidget {
  final Function(int)? onUnreadCountChanged;
  
  const NotificationsPage({Key? key, this.onUnreadCountChanged}) : super(key: key);
  
  @override
  _NotificationsPageState createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  String? _error;
  int _unreadCount = 0;
  int _skip = 0;
  final int _limit = 15;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadNotifications();
    _loadUnreadCount();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      if (_hasMore && !_isLoading) {
        _loadMoreNotifications();
      }
    }
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _skip = 0;
    });

    try {
      final response = await NotificationService.getNotifications(limit: _limit, skip: 0);
      
      if (response['success'] == true) {
        final data = response['data'];
        setState(() {
          _notifications = List<Map<String, dynamic>>.from(data['notifications'] ?? []);
          _unreadCount = data['unreadCount'] ?? 0;
          _hasMore = _notifications.length >= _limit;
          _skip = _notifications.length;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['message'] ?? 'Bildirimler yüklenirken hata oluştu';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Ağ hatası: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMoreNotifications() async {
    if (_isLoading || !_hasMore) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await NotificationService.getNotifications(limit: _limit, skip: _skip);
      
      if (response['success'] == true) {
        final data = response['data'];
        final newNotifications = List<Map<String, dynamic>>.from(data['notifications'] ?? []);
        
        setState(() {
          _notifications.addAll(newNotifications);
          _hasMore = newNotifications.length >= _limit;
          _skip = _notifications.length;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadUnreadCount() async {
    try {
      final response = await NotificationService.getUnreadCount();
      if (response['success'] == true) {
        setState(() {
          _unreadCount = response['data']['unreadCount'] ?? 0;
        });
        // Ana sayfadaki sayacı güncelle
        if (widget.onUnreadCountChanged != null) {
          widget.onUnreadCountChanged!(_unreadCount);
        }
      }
    } catch (e) {
      // Sessizce hata yoksay
    }
  }

  Future<void> _markAsRead(String notificationId, int index) async {
    try {
      final response = await NotificationService.markAsRead(notificationId);
      if (response['success'] == true) {
        setState(() {
          _notifications[index]['read'] = true;
          if (_unreadCount > 0) _unreadCount--;
        });
        // Ana sayfadaki sayacı güncelle
        if (widget.onUnreadCountChanged != null) {
          widget.onUnreadCountChanged!(_unreadCount);
        }
      }
    } catch (e) {
      // Hata mesajı göster
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bildirim işaretlenirken hata oluştu')),
      );
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      final response = await NotificationService.markAllAsRead();
      if (response['success'] == true) {
        setState(() {
          for (var notification in _notifications) {
            notification['read'] = true;
          }
          _unreadCount = 0;
        });
        
        // Ana sayfadaki sayacı güncelle
        if (widget.onUnreadCountChanged != null) {
          widget.onUnreadCountChanged!(_unreadCount);
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tüm bildirimler okundu işaretlendi'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bildirimler işaretlenirken hata oluştu')),
      );
    }
  }

  Future<void> _deleteNotification(String notificationId, int index) async {
    try {
      final response = await NotificationService.deleteNotification(notificationId);
      if (response['success'] == true) {
        setState(() {
          if (!_notifications[index]['read'] && _unreadCount > 0) {
            _unreadCount--;
          }
          _notifications.removeAt(index);
        });
        
        // Ana sayfadaki sayacı güncelle
        if (widget.onUnreadCountChanged != null) {
          widget.onUnreadCountChanged!(_unreadCount);
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bildirim silindi'),
            backgroundColor: Colors.grey[600]!,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bildirim silinirken hata oluştu')),
      );
    }
  }

  Future<void> _deleteAllNotifications() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Tüm Bildirimleri Sil'),
          content: Text('Tüm bildirimleri silmek istediğinizden emin misiniz?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('İptal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Text('Sil'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        final response = await NotificationService.deleteAllNotifications();
        if (response['success'] == true) {
          setState(() {
            _notifications.clear();
            _unreadCount = 0;
          });
          
          // Ana sayfadaki sayacı güncelle
          if (widget.onUnreadCountChanged != null) {
            widget.onUnreadCountChanged!(_unreadCount);
          }
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Tüm bildirimler silindi'),
              backgroundColor: Colors.grey[600]!,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bildirimler silinirken hata oluştu')),
        );
      }
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Tarih yok';
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);
      
      if (difference.inMinutes < 1) {
        return 'Şimdi';
      } else if (difference.inHours < 1) {
        return '${difference.inMinutes} dakika önce';
      } else if (difference.inDays < 1) {
        return '${difference.inHours} saat önce';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} gün önce';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return 'Tarih yok';
    }
  }

  String _getNotificationIcon(String type) {
    switch (type) {
      case 'blog_comment':
        return '💬';
      case 'blog_like':
        return '❤️';
      case 'forum_reply':
        return '📝';
      case 'follow':
        return '👥';
      case 'system':
        return '⚙️';
      default:
        return '🔔';
    }
  }

  // Profil resmi URL'sini oluştur
  String _getProfileImageUrl(Map<String, dynamic>? sender) {
    if (sender?['profileImage'] == null) return '';
    return UserService.getFullProfileImageUrl(sender!['profileImage'].toString());
  }

  // Bildirim tıklandığında yapılacak işlemler
  void _handleNotificationTap(Map<String, dynamic> notification) {
    final type = notification['type'] as String?;
    final url = notification['url'] as String?;
    
    // URL varsa direkt yönlendir
    if (url != null && url.isNotEmpty) {
      if (url.startsWith('/blog_detail')) {
        // Blog detay sayfasına git
        final blogId = notification['blogId'];
        final commentId = notification['commentId'];
        if (blogId != null) {
          Map<String, dynamic> blogData = {'_id': blogId};
          if (commentId != null) {
            blogData['scrollToCommentId'] = commentId;
          }
          Navigator.pushNamed(
            context,
            '/blog_detail',
            arguments: blogData,
          );
        }
      } else if (url.contains('/forum/topic/')) {
        // Forum topic detay sayfasına git
        final uri = Uri.parse(url);
        final pathSegments = uri.pathSegments;
        if (pathSegments.length >= 3 && pathSegments[1] == 'topic') {
          final topicId = pathSegments[2];
          final postId = uri.fragment.startsWith('post-') ? uri.fragment.substring(5) : null;
          print('Forum URL clicked - topicId: $topicId, postId: $postId'); // Debug
          
          Map<String, dynamic> topicData = {
            '_id': topicId,
            'title': notification['title'] ?? 'Forum Başlığı',
          };
          if (postId != null) {
            topicData['scrollToPostId'] = postId;
            print('Added scrollToPostId from URL: $postId'); // Debug
          }
          Navigator.pushNamed(
            context,
            '/forum/topic/$topicId',
            arguments: topicData,
          );
        } else {
          Navigator.pushNamed(context, url);
        }
      } else {
        // Diğer URL'ler için
        Navigator.pushNamed(context, url);
      }
      return;
    }
    
    // URL yoksa bildirim tipine göre varsayılan sayfaya git
    switch (type) {
      case 'blog_comment':
      case 'blog_like':
        final blogId = notification['blogId'];
        final commentId = notification['commentId'];
        if (blogId != null) {
          Map<String, dynamic> blogData = {'_id': blogId};
          if (commentId != null) {
            blogData['scrollToCommentId'] = commentId;
          }
          Navigator.pushNamed(
            context,
            '/blog_detail',
            arguments: blogData,
          );
        }
        break;
      case 'forum_reply':
      case 'topic_reply':
      case 'post_reply':
      case 'post_quote':
        final topicId = notification['topicId'];
        final postId = notification['postId'];
        print('Forum notification clicked - topicId: $topicId, postId: $postId'); // Debug
        if (topicId != null) {
          Map<String, dynamic> topicData = {
            '_id': topicId,
            'title': notification['title'] ?? 'Forum Başlığı',
          };
          if (postId != null) {
            topicData['scrollToPostId'] = postId;
            print('Added scrollToPostId: $postId to topic data'); // Debug
          }
          Navigator.pushNamed(
            context, 
            '/forum/topic/$topicId',
            arguments: topicData,
          );
        } else {
          // Topic ID yoksa forum ana sayfasına git
          Navigator.pushNamed(context, '/forum');
        }
        break;
      default:
        // Varsayılan olarak ana sayfaya git
        Navigator.pushNamed(context, '/home');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF8F9FA),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Text(
              'Bildirimler',
              style: TextStyle(
                color: Colors.grey[800],
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_unreadCount > 0) ...[
              SizedBox(width: 8),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _unreadCount.toString(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: IconThemeData(color: Colors.grey[700]!),
        actions: [
          if (_notifications.isNotEmpty) ...[
            if (_unreadCount > 0)
              IconButton(
                onPressed: _markAllAsRead,
                icon: Icon(Icons.mark_email_read, color: Colors.grey[700]),
                tooltip: 'Tümünü Okundu İşaretle',
              ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.grey[700]),
              onSelected: (value) {
                if (value == 'delete_all') {
                  _deleteAllNotifications();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'delete_all',
                  child: Row(
                    children: [
                      Icon(Icons.delete_sweep, color: Colors.red, size: 20),
                      SizedBox(width: 8),
                      Text('Tümünü Sil'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadNotifications,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 5,
                    blurRadius: 15,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  CircularProgressIndicator(
                    color: Colors.grey[600]!,
                    strokeWidth: 3,
                  ),
                  SizedBox(height: 20),
                  Text(
                    'Bildirimler yükleniyor...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Container(
          margin: EdgeInsets.all(20),
          padding: EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withOpacity(0.1),
                spreadRadius: 5,
                blurRadius: 15,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Icon(
                  Icons.error_outline,
                  size: 50,
                  color: Colors.red[400],
                ),
              ),
              SizedBox(height: 20),
              Text(
                'Hata Oluştu',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              SizedBox(height: 25),
              ElevatedButton.icon(
                onPressed: _loadNotifications,
                icon: Icon(Icons.refresh_rounded),
                label: Text('Tekrar Dene'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[600]!,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 3,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 5,
                    blurRadius: 15,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Icon(
                      Icons.notifications_outlined,
                      size: 60,
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: 20),
                  Text(
                    'Henüz bildirim yok',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Yeni bildirimleriniz burada görünecek.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.all(16),
      itemCount: _notifications.length + (_hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _notifications.length) {
          // Loading indicator at bottom
          return Container(
            padding: EdgeInsets.all(20),
            child: Center(
              child: CircularProgressIndicator(
                color: Colors.grey[600]!,
                strokeWidth: 2,
              ),
            ),
          );
        }

        final notification = _notifications[index];
        final isRead = notification['read'] == true;
        
        return Container(
          margin: EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isRead ? Colors.white : Colors.blue[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isRead ? Colors.grey[200]! : Colors.blue[200]!,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.05),
                spreadRadius: 1,
                blurRadius: 5,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: EdgeInsets.all(16),
            leading: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: ClipOval(
                    child: notification['sender']?['profileImage'] != null
                        ? Image.network(
                            _getProfileImageUrl(notification['sender']),
                            fit: BoxFit.cover,
                            width: 40,
                            height: 40,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Colors.grey[300]!, Colors.grey[500]!],
                                  ),
                                ),
                                child: Icon(
                                  Icons.person_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              );
                            },
                          )
                        : Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.grey[300]!, Colors.grey[500]!],
                              ),
                            ),
                            child: Center(
                              child: Text(
                                _getNotificationIcon(notification['type'] ?? ''),
                                style: TextStyle(fontSize: 16),
                              ),
                            ),
                          ),
                  ),
                ),
                SizedBox(width: 8),
                if (!isRead)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            title: Text(
              notification['title'] ?? 'Bildirim',
              style: TextStyle(
                fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                fontSize: 16,
                color: Colors.grey[800],
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (notification['message'] != null) ...[
                  SizedBox(height: 4),
                  Text(
                    notification['message'],
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                      height: 1.3,
                    ),
                  ),
                ],
                SizedBox(height: 8),
                Text(
                  _formatDate(notification['createdAt']),
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            trailing: PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.grey[600], size: 20),
              onSelected: (value) {
                if (value == 'read' && !isRead) {
                  _markAsRead(notification['_id'], index);
                } else if (value == 'delete') {
                  _deleteNotification(notification['_id'], index);
                }
              },
              itemBuilder: (context) => [
                if (!isRead)
                  PopupMenuItem(
                    value: 'read',
                    child: Row(
                      children: [
                        Icon(Icons.mark_email_read, size: 16, color: Colors.blue),
                        SizedBox(width: 8),
                        Text('Okundu İşaretle'),
                      ],
                    ),
                  ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 16, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Sil'),
                    ],
                  ),
                ),
              ],
            ),
            onTap: () {
              if (!isRead) {
                _markAsRead(notification['_id'], index);
              }
              // Bildirim URL'sine yönlendirme
              _handleNotificationTap(notification);
            },
          ),
        );
      },
    );
  }
}
