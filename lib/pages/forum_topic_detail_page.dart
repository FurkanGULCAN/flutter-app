import 'package:flutter/material.dart';
import '../services/forum_service.dart';
import '../services/socket_service.dart';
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
  
  List<dynamic> _posts = [];
  bool _isLoading = true;
  bool _isAddingPost = false;
  String? _error;
  String? _replyToPostId;
  bool _showReplyBox = false;
  Map<String, dynamic>? _topicDetail;
  String? _highlightedPostId; // Vurgulanacak post ID'si
  bool _isHighlighting = false; // Vurgulama animasyonu durumu

  @override
  void initState() {
    super.initState();
    print('DEBUG: ForumTopicDetailPage initState - topic: ${widget.topic}');
    print('DEBUG: scrollToPostId: ${widget.topic['scrollToPostId']}');
    _loadTopicDetail();
    _loadTopicPosts();
  }

  @override
  void dispose() {
    _postController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadTopicDetail() async {
    // Eğer topic verisi eksikse backend'den çek
    if (widget.topic['author'] == null || widget.topic['content'] == null) {
      try {
        final response = await _forumService.getTopicById(widget.topic['_id']);
        
        if (response['success'] == true) {
          setState(() {
            _topicDetail = response['data'];
          });
        }
      } catch (e) {
        print('Topic detail yüklenemedi: $e');
      }
    }
  }

  Future<void> _loadTopicPosts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _forumService.getTopicPosts(widget.topic['_id']);
      print('Posts response: $response');
      
      if (response['success'] == true) {
        setState(() {
          _posts = response['data'] ?? [];
          _isLoading = false;
        });
        
        // Eğer belirli bir post'a scroll edilmesi gerekiyorsa
        if (widget.topic['scrollToPostId'] != null) {
          _highlightedPostId = widget.topic['scrollToPostId'];
          _scrollToPost(widget.topic['scrollToPostId']);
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

  void _scrollToPost(String postId) {
    print('DEBUG: _scrollToPost çağrıldı, postId: $postId');
    // Scroll işlemini bir miktar geciktir ki widget'lar render olsun
    Future.delayed(Duration(milliseconds: 500), () {
      print('DEBUG: Scroll işlemi başlatılıyor...');
      final result = _findPostPosition(postId, _posts);
      print('DEBUG: Post pozisyon sonucu: $result');
      if (result['found'] && _scrollController.hasClients) {
        final position = result['position'] as double;
        print('DEBUG: Scroll pozisyonu: $position');
        _scrollController.animateTo(
          position,
          duration: Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        );
        print('DEBUG: Scroll animasyonu başlatıldı');
        
        // Scroll tamamlandıktan sonra highlight animasyonu başlat
        Future.delayed(Duration(milliseconds: 900), () {
          _startHighlightAnimation();
        });
      } else {
        print('DEBUG: Scroll yapılamadı - found: ${result['found']}, hasClients: ${_scrollController.hasClients}');
      }
    });
  }

  void _startHighlightAnimation() {
    setState(() {
      _isHighlighting = true;
    });
    
    // 3 saniye sonra highlight'ı kaldır
    Future.delayed(Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _isHighlighting = false;
          _highlightedPostId = null;
        });
      }
    });
  }

  Map<String, dynamic> _findPostPosition(String postId, List<dynamic> posts) {
    print('DEBUG: _findPostPosition çağrıldı, aranan postId: $postId');
    print('DEBUG: Toplam post sayısı: ${posts.length}');
    
    double currentPosition = 0.0;
    const double mainPostHeight = 200.0; // Ana post yüksekliği
    const double replyHeight = 120.0; // Reply yüksekliği
    
    for (int i = 0; i < posts.length; i++) {
      print('DEBUG: Post $i - ID: ${posts[i]['_id']} / ${posts[i]['id']}');
      
      // Ana post kontrolü
      if (posts[i]['_id'] == postId || posts[i]['id'] == postId) {
        print('DEBUG: Ana post bulundu! Index: $i, Pozisyon: $currentPosition');
        return {'found': true, 'position': currentPosition};
      }
      
      // Ana post'un yüksekliğini ekle
      currentPosition += mainPostHeight;
      
      // Nested replies içinde ara
      final replies = posts[i]['replies'] as List<dynamic>? ?? [];
      print('DEBUG: Post $i - Reply sayısı: ${replies.length}');
      
      for (int j = 0; j < replies.length; j++) {
        print('DEBUG: Reply $j - ID: ${replies[j]['_id']} / ${replies[j]['id']}, Pozisyon: $currentPosition');
        
        if (replies[j]['_id'] == postId || replies[j]['id'] == postId) {
          print('DEBUG: Reply bulundu! Ana post index: $i, Reply index: $j, Pozisyon: $currentPosition');
          return {'found': true, 'position': currentPosition};
        }
        
        // Her reply'ın yüksekliğini ekle
        currentPosition += replyHeight;
      }
    }
    
    print('DEBUG: Post bulunamadı!');
    return {'found': false, 'position': 0.0};
  }

  Future<void> _addPost() async {
    if (_postController.text.trim().isEmpty) return;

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
          _showReplyBox = false;
          _replyToPostId = null;
        });
        
        // Optimistic update: Hemen postları yeniden yükle
        await _loadTopicPosts();
        
        // Eğer nested yanıt ise, biraz daha bekle ve tekrar yükle (nested yapı için)
        if (_replyToPostId != null) {
          await Future.delayed(Duration(milliseconds: 300));
          await _loadTopicPosts();
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Yanıt başarıyla eklendi'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Yanıt eklenirken hata oluştu'),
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

  void _toggleReplyBox() {
    setState(() {
      _showReplyBox = !_showReplyBox;
      _replyToPostId = null;
      _postController.clear();
    });
  }

  String _formatDate(dynamic dateString) {
    try {
      final date = DateTime.parse(dateString.toString());
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 1) {
        return 'Az önce';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes} dk önce';
      } else if (difference.inDays < 1) {
        return '${difference.inHours} sa önce';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} gün önce';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return 'Geçersiz tarih';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          _buildModernAppBar(),
          if (_isLoading)
            SliverFillRemaining(child: _buildLoadingState())
          else if (_error != null)
            SliverFillRemaining(child: _buildErrorState())
          else
            _buildContent(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _toggleReplyBox,
        child: Icon(_showReplyBox ? Icons.close : Icons.reply),
        backgroundColor: Colors.blueAccent,
      ),
      bottomSheet: _showReplyBox ? _buildReplyBox() : null,
    );
  }

  Widget _buildModernAppBar() {
    return SliverAppBar(
      expandedHeight: 100, // Yüksekliği azalttık
      floating: false,
      pinned: true,
      elevation: 4,
      backgroundColor: Colors.blueAccent, // Ana renk
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          widget.topic['title'] ?? 'Konu Detayı',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        background: Container(
          decoration: BoxDecoration(
            color: Colors.blueAccent, // Gradient yerine düz ana renk
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    return SliverList(
      delegate: SliverChildListDelegate([
        _buildTopicContentCard(),
        SizedBox(height: 16),
        _buildPostsSection(),
      ]),
    );
  }

  Widget _buildTopicContentCard() {
    return Container(
      margin: EdgeInsets.all(16),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.topic['title'] ?? 'Konu Başlığı',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
              height: 1.3,
            ),
          ),
          SizedBox(height: 16),
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: Colors.blue[100],
                child: Icon(Icons.person, color: Colors.blue[600]),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (_topicDetail ?? widget.topic)['author']?['name'] ?? 'Bilinmeyen Kullanıcı',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.grey[800],
                      ),
                    ),
                    Text(
                      _formatDate((_topicDetail ?? widget.topic)['createdAt']),
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Divider(color: Colors.grey[200]),
          SizedBox(height: 16),
          Text(
            (_topicDetail ?? widget.topic)['content'] ?? 'İçerik bulunamadı',
            style: TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostsSection() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.chat_bubble_outline, color: Colors.grey[600], size: 20),
              SizedBox(width: 8),
              Text(
                'Yanıtlar (${_posts.length})',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          if (_posts.isEmpty)
            _buildEmptyPostsWidget()
          else
            ..._posts.map((post) => _buildPostWidget(post)).toList(),
        ],
      ),
    );
  }

  Widget _buildEmptyPostsWidget() {
    return Center(
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.emoji_events_rounded, color: Color(0xFF6366F1), size: 48),
              SizedBox(height: 18),
              Text(
                'İlk yanıtı veren sen ol',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF6366F1),
                  letterSpacing: 0.2,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Henüz kimse yanıt vermedi. Katkı sağlamak için ilk mesajı sen yaz!',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPostWidget(Map<String, dynamic> post, {int depth = 0}) {
    final postId = post['_id'] ?? post['id'];
    final isHighlighted = _highlightedPostId == postId && _isHighlighting;
    
    return Column(
      children: [
        AnimatedContainer(
          duration: Duration(milliseconds: 500),
          margin: EdgeInsets.only(
            bottom: 16,
            left: depth > 0 ? 24.0 * depth : 0, // Nested yanıtlar için girintili göster
          ),
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isHighlighted 
                ? Color(0xFF6B73FF).withOpacity(0.1) 
                : (depth > 0 ? Colors.grey[50] : Colors.white), // Nested yanıtlar için farklı renk
            borderRadius: BorderRadius.circular(12),
            border: isHighlighted 
                ? Border.all(color: Color(0xFF6B73FF), width: 2)
                : (depth > 0 ? Border.all(color: Colors.grey[300]!, width: 1) : null),
            boxShadow: isHighlighted ? [
              BoxShadow(
                color: Color(0xFF6B73FF).withOpacity(0.3),
                spreadRadius: 2,
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ] : [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                spreadRadius: 1,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AnimatedContainer(
                    duration: Duration(milliseconds: 500),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: isHighlighted ? Color(0xFF6B73FF) : Colors.blue[100],
                      child: Icon(
                        Icons.person, 
                        color: isHighlighted ? Colors.white : Colors.blue[600], 
                        size: 16
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedDefaultTextStyle(
                          duration: Duration(milliseconds: 500),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isHighlighted ? Color(0xFF6B73FF) : Colors.black,
                          ),
                          child: Text(post['author']?['name'] ?? 'Bilinmeyen'),
                        ),
                        Text(
                          _formatDate(post['createdAt']),
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isHighlighted)
                    AnimatedOpacity(
                      duration: Duration(milliseconds: 500),
                      opacity: _isHighlighting ? 1.0 : 0.0,
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Color(0xFF6B73FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.my_location,
                              color: Colors.white,
                              size: 12,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Hedef',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 12),
              AnimatedDefaultTextStyle(
                duration: Duration(milliseconds: 500),
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: isHighlighted ? Colors.grey[800]! : Colors.black,
                  fontWeight: isHighlighted ? FontWeight.w500 : FontWeight.normal,
                ),
                child: Text(post['content'] ?? ''),
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _replyToPostId = post['_id'];
                        _showReplyBox = true;
                      });
                    },
                    icon: Icon(Icons.reply, size: 16),
                    label: Text('Yanıtla'),
                    style: TextButton.styleFrom(
                      foregroundColor: isHighlighted ? Color(0xFF6B73FF) : Colors.blueAccent,
                      padding: EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Nested yanıtları render et
        if (post['replies'] != null && post['replies'].isNotEmpty)
          ...post['replies'].map<Widget>((reply) => 
            _buildPostWidget(reply, depth: depth + 1)).toList(),
      ],
    );
  }

  Widget _buildReplyBox() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.reply, color: Colors.blueAccent),
              SizedBox(width: 8),
              Text(
                _replyToPostId != null ? 'Yanıt Yazıyorsun' : 'Yeni Yanıt',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          TextField(
            controller: _postController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Yanıtınızı yazın...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.grey[50],
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Spacer(),
              ElevatedButton(
                onPressed: _isAddingPost ? null : _addPost,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isAddingPost
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text('Gönder'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red),
          SizedBox(height: 16),
          Text(
            _error ?? 'Bilinmeyen hata',
            style: TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadTopicPosts,
            child: Text('Tekrar Dene'),
          ),
        ],
      ),
    );
  }
}
