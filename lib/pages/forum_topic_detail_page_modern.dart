import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/forum_service.dart';
import '../services/user_storage_service.dart';

class ForumTopicDetailPage extends StatefulWidget {
  final Map<String, dynamic> topic;

  const ForumTopicDetailPage({Key? key, required this.topic}) : super(key: key);

  @override
  _ForumTopicDetailPageState createState() => _ForumTopicDetailPageState();
}

class _ForumTopicDetailPageState extends State<ForumTopicDetailPage> 
    with TickerProviderStateMixin {
  final ForumService _forumService = ForumService();
  final TextEditingController _postController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  late AnimationController _animationController;
  late AnimationController _fabController;
  late AnimationController _replyController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _scaleAnimation;
  
  Map<String, dynamic>? _topicDetail;
  List<dynamic> _posts = [];
  bool _isLoading = true;
  bool _isAddingPost = false;
  String? _error;
  String? _currentUserId;
  String? _replyToPostId;
  String? _highlightedPostId;
  final Map<String, GlobalKey> _postKeys = {};
  bool _showReplyBox = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadCurrentUser();
    _loadTopicDetail();
    _loadTopicPosts();
    
    if (widget.topic['scrollToPostId'] != null) {
      _highlightedPostId = widget.topic['scrollToPostId'].toString();
    }
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: Duration(milliseconds: 1200),
      vsync: this,
    );
    
    _fabController = AnimationController(
      duration: Duration(milliseconds: 300),
      vsync: this,
    );

    _replyController = AnimationController(
      duration: Duration(milliseconds: 400),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _slideAnimation = Tween<double>(
      begin: 30.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutBack,
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _replyController,
      curve: Curves.elasticOut,
    ));

    _animationController.forward();
    _fabController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _fabController.dispose();
    _replyController.dispose();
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
        
        if (_highlightedPostId != null) {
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

  void _scrollToHighlightedPost({int retryCount = 0}) {
    if (_highlightedPostId == null || retryCount > 10) return;

    final key = _postKeys[_highlightedPostId];
    if (key?.currentContext != null) {
      final RenderBox renderBox = key!.currentContext!.findRenderObject() as RenderBox;
      final position = renderBox.localToGlobal(Offset.zero);
      final screenHeight = MediaQuery.of(context).size.height;
      final targetPosition = _scrollController.offset + position.dy - (screenHeight / 3);

      _scrollController.animateTo(
        targetPosition.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: Duration(milliseconds: 800),
        curve: Curves.easeInOut,
      );
    } else if (retryCount < 10) {
      Future.delayed(Duration(milliseconds: 200), () {
        _scrollToHighlightedPost(retryCount: retryCount + 1);
      });
    }
  }

  Future<void> _addPost() async {
    if (_postController.text.trim().isEmpty) {
      _showSnackBar('Lütfen bir mesaj yazın', isError: true);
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
          _showReplyBox = false;
        });
        _replyController.reverse();
        _showSnackBar('Mesaj başarıyla gönderildi');
        HapticFeedback.lightImpact();
        _loadTopicPosts();
      } else {
        _showSnackBar(response['message'] ?? 'Mesaj gönderilirken hata oluştu', isError: true);
      }
    } catch (e) {
      _showSnackBar('Hata: $e', isError: true);
    } finally {
      setState(() {
        _isAddingPost = false;
      });
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? Colors.red[400] : Colors.green[400],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: EdgeInsets.all(16),
      ),
    );
  }

  void _toggleReplyBox() {
    setState(() {
      _showReplyBox = !_showReplyBox;
    });
    
    if (_showReplyBox) {
      _replyController.forward();
      HapticFeedback.selectionClick();
    } else {
      _replyController.reverse();
      _postController.clear();
      _replyToPostId = null;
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
          SliverToBoxAdapter(child: _buildTopicHeader()),
          if (_isLoading)
            SliverFillRemaining(child: _buildLoadingState())
          else if (_error != null)
            SliverFillRemaining(child: _buildErrorState())
          else
            _buildPostsList(),
        ],
      ),
      floatingActionButton: _buildFloatingActionButton(),
      bottomSheet: _showReplyBox ? _buildReplyBox() : null,
    );
  }

  Widget _buildModernAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF667eea),
                Color(0xFF764ba2),
              ],
            ),
          ),
        ),
      ),
      leading: Container(
        margin: EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      title: AnimatedBuilder(
        animation: _fadeAnimation,
        builder: (context, child) {
          return Opacity(
            opacity: _fadeAnimation.value,
            child: Text(
              'Konu Detayı',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 18,
              ),
            ),
          );
        },
      ),
      actions: [
        if (_canDeleteTopic())
          Container(
            margin: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.white, size: 20),
              onSelected: (value) {
                if (value == 'delete') {
                  _deleteTopic();
                }
              },
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              itemBuilder: (BuildContext context) => [
                PopupMenuItem<String>(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: Colors.red[400], size: 20),
                      SizedBox(width: 12),
                      Text(
                        'Konuyu Sil',
                        style: TextStyle(color: Colors.red[400], fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildTopicHeader() {
    return AnimatedBuilder(
      animation: _slideAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Container(
              margin: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            Icons.forum_outlined,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.topic['title'] ?? 'Başlıksız',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[800],
                                  height: 1.2,
                                ),
                              ),
                              SizedBox(height: 8),
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor: Color(0xFF667eea),
                                    child: Text(
                                      (widget.topic['author']?['name']?.toString().substring(0, 1).toUpperCase() ?? 'U'),
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    widget.topic['author']?['name'] ?? 'Bilinmeyen',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (widget.topic['content'] != null) ...[
                      SizedBox(height: 20),
                      Container(
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: Text(
                          widget.topic['content'],
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.6,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                    ],
                    SizedBox(height: 16),
                    Row(
                      children: [
                        _buildInfoChip(
                          Icons.access_time_outlined,
                          _formatDate(widget.topic['createdAt']),
                          Color(0xFF667eea),
                        ),
                        SizedBox(width: 12),
                        _buildInfoChip(
                          Icons.chat_bubble_outline,
                          '${_posts.length} yanıt',
                          Color(0xFF764ba2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoChip(IconData icon, String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostsList() {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final post = _posts[index];
          final postId = post['_id']?.toString();
          
          if (postId != null && !_postKeys.containsKey(postId)) {
            _postKeys[postId] = GlobalKey();
          }

          return AnimatedBuilder(
            animation: _fadeAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, _slideAnimation.value * (index + 1) * 0.1),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: _buildModernPostCard(post, index),
                ),
              );
            },
          );
        },
        childCount: _posts.length,
      ),
    );
  }

  Widget _buildModernPostCard(Map<String, dynamic> post, int index) {
    final postId = post['_id']?.toString();
    final isHighlighted = postId == _highlightedPostId;
    final isOwnPost = post['author']?['_id']?.toString() == _currentUserId;

    return Container(
      key: postId != null ? _postKeys[postId] : null,
      margin: EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isHighlighted 
          ? Border.all(color: Color(0xFF667eea), width: 2)
          : null,
        boxShadow: [
          BoxShadow(
            color: isHighlighted 
              ? Color(0xFF667eea).withOpacity(0.3)
              : Colors.black.withOpacity(0.05),
            blurRadius: isHighlighted ? 15 : 10,
            offset: Offset(0, isHighlighted ? 8 : 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => HapticFeedback.selectionClick(),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Color(0xFF667eea),
                      child: Text(
                        (post['author']?['name']?.toString().substring(0, 1).toUpperCase() ?? 'U'),
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                post['author']?['name'] ?? 'Bilinmeyen',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[800],
                                  fontSize: 16,
                                ),
                              ),
                              if (isOwnPost) ...[
                                SizedBox(width: 8),
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Color(0xFF667eea).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    'Sen',
                                    style: TextStyle(
                                      color: Color(0xFF667eea),
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: 4),
                          Text(
                            _formatDate(post['createdAt']),
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isOwnPost)
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_vert, color: Colors.grey[400], size: 20),
                        onSelected: (value) {
                          if (value == 'delete' && postId != null) {
                            _deletePost(postId);
                          }
                        },
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        itemBuilder: (BuildContext context) => [
                          PopupMenuItem<String>(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline, color: Colors.red[400], size: 18),
                                SizedBox(width: 8),
                                Text(
                                  'Sil',
                                  style: TextStyle(color: Colors.red[400]),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                SizedBox(height: 16),
                Text(
                  post['content'] ?? '',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: Colors.grey[700],
                  ),
                ),
                SizedBox(height: 16),
                Row(
                  children: [
                    _buildActionButton(
                      Icons.thumb_up_outlined,
                      'Beğen',
                      () => HapticFeedback.lightImpact(),
                    ),
                    SizedBox(width: 16),
                    _buildActionButton(
                      Icons.reply_outlined,
                      'Yanıtla',
                      () {
                        setState(() {
                          _replyToPostId = postId;
                        });
                        _toggleReplyBox();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.grey[600]),
            SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    return AnimatedBuilder(
      animation: _fabController,
      builder: (context, child) {
        return Transform.scale(
          scale: _fabController.value,
          child: FloatingActionButton.extended(
            onPressed: _toggleReplyBox,
            backgroundColor: Color(0xFF667eea),
            elevation: 8,
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.edit_outlined, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text(
                  'Yanıtla',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildReplyBox() {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 20,
                  offset: Offset(0, -5),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _replyToPostId != null 
                            ? 'Mesaja yanıt veriyor...'
                            : 'Yeni mesaj yazıyor...',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _toggleReplyBox,
                        icon: Icon(Icons.close, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: TextField(
                      controller: _postController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Mesajınızı yazın...',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.all(16),
                        hintStyle: TextStyle(color: Colors.grey[500]),
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isAddingPost ? null : _addPost,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF667eea),
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 2,
                      ),
                      child: _isAddingPost
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            'Gönder',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingState() {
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
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 20,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF667eea)),
              strokeWidth: 3,
            ),
          ),
          SizedBox(height: 20),
          Text(
            'Mesajlar yükleniyor...',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Container(
        margin: EdgeInsets.all(20),
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.red[400],
            ),
            SizedBox(height: 16),
            Text(
              'Bir hata oluştu',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            SizedBox(height: 8),
            Text(
              _error ?? 'Bilinmeyen hata',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadTopicPosts,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF667eea),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text('Tekrar Dene'),
            ),
          ],
        ),
      ),
    );
  }

  bool _canDeleteTopic() {
    return widget.topic['author']?['_id']?.toString() == _currentUserId;
  }

  Future<void> _deleteTopic() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.warning_amber_outlined, color: Colors.orange),
              SizedBox(width: 12),
              Text('Konuyu Sil'),
            ],
          ),
          content: Text('Bu konuyu silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[400],
                foregroundColor: Colors.white,
              ),
              child: Text('Sil'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        final response = await _forumService.deleteTopic(widget.topic['_id']);
        if (response['success'] == true) {
          _showSnackBar('Konu başarıyla silindi');
          Navigator.of(context).pop(true);
        } else {
          _showSnackBar(response['message'] ?? 'Konu silinirken hata oluştu', isError: true);
        }
      } catch (e) {
        _showSnackBar('Hata: $e', isError: true);
      }
    }
  }

  Future<void> _deletePost(String postId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.warning_amber_outlined, color: Colors.orange),
              SizedBox(width: 12),
              Text('Mesajı Sil'),
            ],
          ),
          content: Text('Bu mesajı silmek istediğinizden emin misiniz?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[400],
                foregroundColor: Colors.white,
              ),
              child: Text('Sil'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        final response = await _forumService.deletePost(postId);
        if (response['success'] == true) {
          _showSnackBar('Mesaj başarıyla silindi');
          _loadTopicPosts();
        } else {
          _showSnackBar(response['message'] ?? 'Mesaj silinirken hata oluştu', isError: true);
        }
      } catch (e) {
        _showSnackBar('Hata: $e', isError: true);
      }
    }
  }

  String _formatDate(dynamic dateString) {
    if (dateString == null) return 'Bilinmeyen tarih';
    
    try {
      final date = DateTime.parse(dateString.toString());
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 1) {
        return 'Az önce';
      } else if (difference.inHours < 1) {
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
}
