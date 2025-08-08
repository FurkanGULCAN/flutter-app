import 'package:flutter/material.dart';
import '../services/forum_service.dart';
import '../services/user_storage_service.dart';

class ForumTopicDetailPage extends StatefulWidget {
  final Map<String, dynamic> topic;

  const ForumTopicDetailPage({Key? key, required this.topic}) : super(key: key);

  @override
  _ForumTopicDetailPageState createState() => _ForumTopicDetailPageState();
}

class _ForumTopicDetailPageState extends State<ForumTopicDetailPage> {
  final ForumService _forumService = ForumService();
  final TextEditingController _postController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  Map<String, dynamic>? _topicDetail;
  List<dynamic> _posts = [];
  bool _isLoading = true;
  bool _isAddingPost = false;
  String? _error;
  String? _currentUserId;
  String? _replyToPostId;
  String? _highlightedPostId;
  final Map<String, GlobalKey> _postKeys = {};

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _loadTopicDetail();
    _loadTopicPosts();
    
    // Bildirimden gelen post ID'sini kontrol et
    if (widget.topic['scrollToPostId'] != null) {
      _highlightedPostId = widget.topic['scrollToPostId'].toString();
      print('Highlighted post ID set: $_highlightedPostId'); // Debug
    } else {
      print('No scrollToPostId found in topic data'); // Debug
    }
  }

  @override
  void dispose() {
    _postController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    final userData = await UserStorageService.getUserData();
    if (userData != null && userData['id'] != null) {
      setState(() {
        _currentUserId = userData['id'].toString();
      });
    }
  }

  Future<void> _loadTopicDetail() async {
    try {
      final response = await _forumService.getTopicById(widget.topic['_id']);
      if (response['success'] == true) {
        setState(() {
          _topicDetail = response['data'];
        });
      }
    } catch (e) {
      print('Konu detayı yüklenirken hata: $e');
    }
  }

  Future<void> _loadTopicPosts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _forumService.getTopicPosts(widget.topic['_id']);
      if (response['success'] == true) {
        setState(() {
          _posts = response['data'] ?? [];
          _isLoading = false;
        });
        
        // Post yüklendikten sonra highlighted post'a scroll et
        if (_highlightedPostId != null) {
          // Widget'ların render olması için daha uzun bir süre bekle
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Future.delayed(Duration(milliseconds: 500), () {
              _scrollToHighlightedPost();
            });
          });
        }
      } else {
        setState(() {
          _error = response['message'] ?? 'Postlar yüklenirken hata oluştu';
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

  Future<void> _addPost() async {
    if (_postController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lütfen bir mesaj yazın'),
          backgroundColor: Colors.grey[600]!,
        ),
      );
      return;
    }

    setState(() {
      _isAddingPost = true;
    });

    try {
      final response = await _forumService.createPost(
        topicId: widget.topic['_id'],
        content: _postController.text.trim(),
        parentPost: _replyToPostId,
      );

      if (response['success'] == true) {
        _postController.clear();
        setState(() {
          _replyToPostId = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Mesaj başarıyla gönderildi'),
            backgroundColor: Colors.grey[600]!,
          ),
        );
        _loadTopicPosts(); // Postları yenile
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Mesaj gönderilirken hata oluştu'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isAddingPost = false;
      });
    }
  }

  Future<void> _deletePost(String postId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Mesajı Sil'),
          content: Text('Bu mesajı silmek istediğinizden emin misiniz?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('İptal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('Sil', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        final response = await _forumService.deletePost(postId);
        if (response['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Mesaj başarıyla silindi'),
              backgroundColor: Colors.grey[600]!,
            ),
          );
          _loadTopicPosts(); // Postları yenile
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message'] ?? 'Mesaj silinemedi'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteTopic() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Konuyu Sil'),
          content: Text('Bu konuyu silmek istediğinizden emin misiniz? Bu işlem geri alınamaz ve konuya ait tüm mesajlar silinecektir.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('İptal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('Sil', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        final response = await _forumService.deleteTopic(widget.topic['_id']);
        if (response['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Konu başarıyla silindi'),
              backgroundColor: Colors.grey[600]!,
            ),
          );
          Navigator.of(context).pop(true); // Forum sayfasına geri dön
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message'] ?? 'Konu silinemedi'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _addReaction(String postId, String reactionType) async {
    try {
      final response = await _forumService.addReaction(postId, reactionType);
      if (response['success'] == true) {
        _loadTopicPosts(); // Postları yenile
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Tepki eklenemedi'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  bool _canDeleteTopic() {
    if (_currentUserId == null || _topicDetail == null) return false;
    
    // Konu sahibi veya admin ise silebilir
    return _topicDetail!['author']?['_id'] == _currentUserId ||
           _topicDetail!['author']?['role'] == 'admin';
  }

  bool _canDeletePost(Map<String, dynamic> post) {
    if (_currentUserId == null) return false;
    
    // Post sahibi veya admin ise silebilir
    return post['author']?['_id'] == _currentUserId ||
           post['author']?['role'] == 'admin';
  }

  Widget _buildReactionButton(Map<String, dynamic> post, String reactionType, IconData icon, Color color) {
    final reactionsData = post['reactions'];
    List<dynamic> reactions = [];
    
    // reactions veri tipini kontrol et
    if (reactionsData != null) {
      if (reactionsData is List) {
        reactions = reactionsData;
      } else if (reactionsData is Map) {
        // Eğer Map ise, values'ları al veya uygun dönüşüm yap
        reactions = [reactionsData];
      }
    }
    
    final userReaction = reactions.firstWhere(
      (r) => r['user'] == _currentUserId && r['type'] == reactionType,
      orElse: () => null,
    );
    final isReacted = userReaction != null;
    final count = reactions.where((r) => r['type'] == reactionType).length;

    return InkWell(
      onTap: () => _addReaction(post['_id'], reactionType),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: isReacted ? LinearGradient(
            colors: [color.withOpacity(0.2), color.withOpacity(0.1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ) : null,
          color: isReacted ? null : Colors.grey[50],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isReacted ? color : Colors.grey.shade300,
            width: isReacted ? 2 : 1,
          ),
          boxShadow: isReacted ? [
            BoxShadow(
              color: color.withOpacity(0.3),
              spreadRadius: 1,
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ] : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isReacted ? 1.2 : 1.0,
              duration: Duration(milliseconds: 200),
              child: Icon(
                icon,
                size: 18,
                color: isReacted ? color : Colors.grey[600],
              ),
            ),
            if (count > 0) ...[
              SizedBox(width: 6),
              AnimatedDefaultTextStyle(
                duration: Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 13,
                  color: isReacted ? color : Colors.grey[600],
                  fontWeight: isReacted ? FontWeight.bold : FontWeight.w500,
                ),
                child: Text(count.toString()),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _replyToPost(String postId, String authorName) {
    setState(() {
      _replyToPostId = postId;
      _postController.text = '@$authorName ';
    });
    
    // Focus to text field
    FocusScope.of(context).requestFocus(FocusNode());
  }

  void _cancelReply() {
    setState(() {
      _replyToPostId = null;
    });
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Tarih yok';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Tarih yok';
    }
  }

  Widget _buildPost(Map<String, dynamic> post, {int indentLevel = 0}) {
    final isUserPost = post['author']?['_id'] == _currentUserId;
    final author = post['author'];
    final postId = post['_id']?.toString();
    final isHighlighted = _highlightedPostId != null && _highlightedPostId == postId;
    
    // Post ID varsa ve henüz key oluşturulmamışsa oluştur
    if (postId != null) {
      if (!_postKeys.containsKey(postId)) {
        _postKeys[postId] = GlobalKey();
        print('Created key for post: $postId'); // Debug
      }
    }
    
    return Container(
      key: postId != null ? _postKeys[postId] : null,
      margin: EdgeInsets.only(left: indentLevel * 20.0, bottom: 12.0),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 500),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: isHighlighted ? Border.all(color: Colors.deepOrange, width: 3) : null,
          boxShadow: isHighlighted ? [
            BoxShadow(
              color: Colors.deepOrange.withOpacity(0.4),
              spreadRadius: 4,
              blurRadius: 12,
              offset: Offset(0, 2),
            ),
          ] : null,
        ),
        child: Card(
          elevation: indentLevel > 0 ? 1 : 2,
          color: isHighlighted ? Colors.deepOrange[50] : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: indentLevel > 0 
              ? BorderSide(color: Colors.grey[600]!, width: 1)
              : BorderSide.none,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Post Header
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.grey[600]!,
                      child: Icon(Icons.person, color: Colors.grey[600]!),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            author?['name'] ?? 'Anonim',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            _formatDate(post['createdAt']),
                            style: TextStyle(
                              color: Colors.grey[600]!,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_canDeletePost(post))
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_vert, size: 20),
                        onSelected: (value) {
                          if (value == 'delete') {
                            _deletePost(post['_id']);
                          }
                        },
                        itemBuilder: (BuildContext context) => [
                          PopupMenuItem<String>(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, color: Colors.red, size: 18),
                                SizedBox(width: 8),
                                Text('Sil', style: TextStyle(color: Colors.red)),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                SizedBox(height: 12),

                // Post Content
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    post['content'] ?? '',
                    style: TextStyle(fontSize: 14, height: 1.5),
                  ),
                ),

                SizedBox(height: 12),

                // Post Actions
                Row(
                  children: [
                    // Tepki Butonları
                    Row(
                      children: [
                        _buildReactionButton(post, 'like', Icons.favorite_outline, Colors.blue[600]!),
                        SizedBox(width: 8),
                        _buildReactionButton(post, 'love', Icons.volunteer_activism, Colors.pink[500]!),
                        SizedBox(width: 8),
                        _buildReactionButton(post, 'laugh', Icons.emoji_emotions, Colors.amber[600]!),
                        SizedBox(width: 8),
                        _buildReactionButton(post, 'wow', Icons.auto_awesome, Colors.purple[500]!),
                      ],
                    ),
                    Spacer(),
                    // Yanıtla Butonu
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          colors: [Colors.grey[600]!, Colors.grey[500]!],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _replyToPostId = post['_id'];
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${author?['name'] ?? 'Kullanıcı'} adlı kişiye yanıt veriyorsunuz'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        icon: Icon(Icons.reply_rounded, size: 18),
                        label: Text('Yanıtla', style: TextStyle(fontWeight: FontWeight.w600)),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                
                // Post Replies
                if (post['replies'] != null && post['replies'].isNotEmpty) ...[
                  SizedBox(height: 12),
                  ...post['replies'].map<Widget>((reply) {
                    return _buildPost(reply, indentLevel: indentLevel + 1);
                  }).toList(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Highlighted post'a scroll et
  void _scrollToHighlightedPost({int retryCount = 0}) {
    if (_highlightedPostId == null) return;
    
    print('Scroll to highlighted post: $_highlightedPostId (retry: $retryCount)'); // Debug
    
    // Maksimum 10 kez dene
    if (retryCount > 10) {
      print('Max retry limit reached, giving up'); // Debug
      return;
    }
    
    // Post key'ini kontrol et
    final postKey = _postKeys[_highlightedPostId!];
    if (postKey == null) {
      print('Post key bulunamadı, bekleniyor... (retry: $retryCount)'); // Debug
      // Post key'i henüz oluşturulmamışsa, biraz bekleyip tekrar dene
      Future.delayed(Duration(milliseconds: 300), () {
        _scrollToHighlightedPost(retryCount: retryCount + 1);
      });
      return;
    }
    
    // Context'i kontrol et
    final context = postKey.currentContext;
    if (context == null) {
      print('Context bulunamadı, bekleniyor... (retry: $retryCount)'); // Debug
      // Context henüz hazır değilse, biraz bekleyip tekrar dene
      Future.delayed(Duration(milliseconds: 300), () {
        _scrollToHighlightedPost(retryCount: retryCount + 1);
      });
      return;
    }
    
    print('Scrolling to post...'); // Debug
    try {
      Scrollable.ensureVisible(
        context,
        duration: Duration(milliseconds: 800),
        curve: Curves.easeInOut,
        alignment: 0.2, // Post'u sayfanın %20'sinde göster
      );
      
      // Başarılı scroll sonrası highlight efektini 5 saniye sonra kaldır
      Future.delayed(Duration(seconds: 5), () {
        if (mounted) {
          setState(() {
            _highlightedPostId = null;
          });
        }
      });
    } catch (e) {
      print('Scroll error: $e'); // Debug
      // Hata durumunda tekrar dene
      if (retryCount < 5) {
        Future.delayed(Duration(milliseconds: 500), () {
          _scrollToHighlightedPost(retryCount: retryCount + 1);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Konu Detayı',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.grey[600]!,
        iconTheme: IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          if (_canDeleteTopic())
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.white),
              onSelected: (value) {
                if (value == 'delete') {
                  _deleteTopic();
                }
              },
              itemBuilder: (BuildContext context) => [
                PopupMenuItem<String>(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Konuyu Sil', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          // Konu Başlığı
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[600]!,
              border: Border(bottom: BorderSide(color: Colors.grey[600]!)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.topic['title'] ?? 'Başlıksız',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600]!,
                  ),
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.person, size: 16, color: Colors.grey[600]!),
                    SizedBox(width: 4),
                    Text(
                      widget.topic['author']?['name'] ?? 'Bilinmeyen',
                      style: TextStyle(color: Colors.grey[600]!),
                    ),
                    SizedBox(width: 16),
                    Icon(Icons.access_time, size: 16, color: Colors.grey[600]!),
                    SizedBox(width: 4),
                    Text(
                      _formatDate(widget.topic['createdAt']),
                      style: TextStyle(color: Colors.grey[600]!),
                    ),
                  ],
                ),
                if (widget.topic['content'] != null) ...[
                  SizedBox(height: 12),
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[600]!),
                    ),
                    child: Text(
                      widget.topic['content'],
                      style: TextStyle(fontSize: 14, height: 1.5),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Postlar
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: Colors.grey[600]!),
                        SizedBox(height: 16),
                        Text('Mesajlar yükleniyor...'),
                      ],
                    ),
                  )
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, size: 64, color: Colors.red),
                            SizedBox(height: 16),
                            Text(
                              'Hata',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 8),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey[600]!),
                            ),
                            SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _loadTopicPosts,
                              icon: Icon(Icons.refresh),
                              label: Text('Tekrar Dene'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.grey[600]!,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      )
                    : _posts.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.message_outlined, size: 64, color: Colors.grey),
                                SizedBox(height: 16),
                                Text(
                                  'Henüz mesaj yok',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'İlk mesajı siz gönderin!',
                                  style: TextStyle(color: Colors.grey[600]!),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadTopicPosts,
                            child: ListView.builder(
                              controller: _scrollController,
                              padding: EdgeInsets.all(16),
                              itemCount: _posts.length,
                              itemBuilder: (context, index) {
                                return _buildPost(_posts[index]);
                              },
                            ),
                          ),
          ),

          // Mesaj Yazma Bölümü
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  spreadRadius: 1,
                  blurRadius: 5,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_replyToPostId != null) ...[
                  Container(
                    padding: EdgeInsets.all(12),
                    margin: EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blue[50]!, Colors.blue[25]!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue[200]!, width: 1),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.blue[100],
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.reply_rounded, color: Colors.blue[700], size: 16),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Yanıt yazıyorsunuz',
                            style: TextStyle(
                              color: Colors.blue[700],
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.blue[100],
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            onPressed: _cancelReply,
                            icon: Icon(Icons.close_rounded, size: 18, color: Colors.blue[700]),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.all(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Text(
                  'Mesaj Gönder',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              spreadRadius: 1,
                              blurRadius: 5,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _postController,
                          decoration: InputDecoration(
                            hintText: 'Mesajınızı yazın...',
                            hintStyle: TextStyle(color: Colors.grey[500]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                              borderSide: BorderSide(color: Colors.grey[600]!, width: 2),
                            ),
                            contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          maxLines: null,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _addPost(),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    _isAddingPost
                        ? Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [Colors.grey[400]!, Colors.grey[500]!],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                            ),
                          )
                        : Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [Colors.grey[600]!, Colors.grey[700]!],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey[600]!.withOpacity(0.4),
                                  spreadRadius: 2,
                                  blurRadius: 8,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: IconButton(
                              onPressed: _addPost,
                              icon: Icon(Icons.send_rounded, color: Colors.white),
                              iconSize: 24,
                              padding: EdgeInsets.all(16),
                            ),
                          ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
