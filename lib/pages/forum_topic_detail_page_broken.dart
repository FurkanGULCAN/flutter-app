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

class _ForumTopicDetailPageState extends State<ForumTopicDetailPage> with TickerProviderStateMixin {
  // Her post için seçili emoji indexini tutan map
  Map<String, int> _selectedEmojiByPost = {};

  // Post için emoji barı widget'ı
  Widget _buildPostEmojiBar(String postId, int selectedEmoji, List<int> counts) {
    final List<IconData> iconsOutline = [
      Icons.thumb_up_alt_outlined,
      Icons.favorite_outline,
      Icons.emoji_emotions_outlined,
    ];
    final List<IconData> iconsFilled = [
      Icons.thumb_up_alt,
      Icons.favorite,
      Icons.emoji_emotions,
    ];
    final List<Color> colors = [
      Colors.blueAccent,
      Colors.pinkAccent,
      Colors.amber,
    ];
    return Container(
      margin: EdgeInsets.only(top: 8, bottom: 8),
      padding: EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey[200]!, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: List.generate(3, (index) {
          final isSelected = selectedEmoji == index;
          return GestureDetector(
            onTap: () async {
              if (selectedEmoji != index) {
                String reactionType;
                if (index == 0) reactionType = "like";
                else if (index == 1) reactionType = "heart";
                else reactionType = "laugh";
                // Parametre kontrolü
                if (postId.isEmpty || reactionType.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Hata: postId veya reactionType boş!'),
                      backgroundColor: Colors.red[400],
                      duration: Duration(seconds: 2),
                    ),
                  );
                  return;
                }
                setState(() {
                  _selectedEmojiByPost[postId] = index;
                });
                try {
                  final response = await _forumService.addReaction(postId, reactionType);
                  print("addReaction postId: $postId, reactionType: $reactionType");
                  print("addReaction response: $response");
                  if (response['success'] == true) {
                    await _loadTopicPosts();
                  } else {
                    String errorMsg = response['message']?.toString() ?? response['error']?.toString() ?? response.toString();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Reaksiyon eklenemedi!\n$postId, $reactionType\nHata: $errorMsg'),
                        backgroundColor: Colors.red[400],
                        duration: Duration(seconds: 3),
                      ),
                    );
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('İstek hatası: $e'),
                      backgroundColor: Colors.red[400],
                      duration: Duration(seconds: 3),
                    ),
                  );
                }
              }
            },
            child: AnimatedContainer(
              duration: Duration(milliseconds: 180),
              curve: Curves.easeOut,
              margin: EdgeInsets.symmetric(horizontal: 8),
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? colors[index].withOpacity(0.12) : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? colors[index] : Colors.grey[300]!,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isSelected ? iconsFilled[index] : iconsOutline[index],
                    color: isSelected ? colors[index] : Colors.grey[500],
                    size: isSelected ? 24 : 22,
                  ),
                  SizedBox(width: 6),
                  Text(
                    counts[index].toString(),
                    style: TextStyle(
                      color: isSelected ? colors[index] : Colors.grey[600],
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  // ...existing code...
  // All other methods and variables should be inside this class body
  // Remove any duplicate or misplaced code outside the class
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
        final posts = response['data'] ?? [];
        print('DEBUG: Backendden gelen postlar:');
        for (var post in posts) {
          print(post);
        }
        // Her post için seçili emoji ve sayıları güncelle
        Map<String, int> selectedMap = {};
        for (var post in posts) {
          final postId = post['_id']?.toString();
          if (postId != null && post['userReaction'] != null) {
            if (post['userReaction'] == 'like') selectedMap[postId] = 0;
            else if (post['userReaction'] == 'heart') selectedMap[postId] = 1;
            else if (post['userReaction'] == 'laugh') selectedMap[postId] = 2;
            else selectedMap[postId] = -1;
          } else if (postId != null) {
            selectedMap[postId] = -1;
          }
        }
        setState(() {
          _posts = posts;
          _selectedEmojiByPost = selectedMap;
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
      print('DEBUG: createPost API çağrılıyor:');
      print('topicId: ${widget.topic['_id']}');
      print('content: ${_postController.text.trim()}');
      String? parentPostId;
      String? quotedPostId;
      if (_showReplyBox && _replyToPostId != null) {
        parentPostId = _replyToPostId;
        quotedPostId = _replyToPostId;
      }
      print('parentPost: $parentPostId');
      print('quotedPost: $quotedPostId');
      final response = await _forumService.createPost(
        topicId: widget.topic['_id'],
        content: _postController.text.trim(),
        parentPost: parentPostId,
        quotedPost: quotedPostId,
      );
      print('DEBUG: createPost API response: $response');

      if (response['success'] == true) {
        // Optimistic update: yeni yanıtı local olarak ekle
        final newPost = response['data'];
        String? newPostId = newPost != null ? newPost['_id']?.toString() : null;
        if (newPost != null) {
          setState(() {
            _posts.add(newPost);
          });
        }
        _postController.clear();
        setState(() {
          _replyToPostId = null;
          _showReplyBox = false;
        });
        _replyController.reverse();
        HapticFeedback.lightImpact();
        Future.delayed(Duration(milliseconds: 500), () async {
          await _loadTopicPosts();
        });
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
      expandedHeight: 140,
      floating: false,
      pinned: true,
      elevation: 4,
      backgroundColor: Colors.white,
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
            shadows: [
              Shadow(
                color: Colors.black26,
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF4F8EFF),
                Color(0xFFB6FFEA),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.12),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Kategori bilgisi
                  if (widget.topic['category'] != null)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        widget.topic['category']['name'] ?? 'Kategori',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  SizedBox(height: 8),
                  // Yazar ve tarih bilgisi
                  Row(
                    children: [
                      Icon(Icons.person, color: Colors.white70, size: 16),
                      SizedBox(width: 4),
                      Text(
                        widget.topic['author']?['name'] ?? 'Bilinmeyen',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      SizedBox(width: 16),
                      Icon(Icons.access_time, color: Colors.white70, size: 16),
                      SizedBox(width: 4),
                      Text(
                        _formatDate(widget.topic['createdAt']),
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Material(
          color: Colors.white.withOpacity(0.18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: Colors.blue[700], size: 26),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      actions: [
        if (_canDeleteTopic())
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Material(
              color: Colors.white.withOpacity(0.18),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: Colors.blue[700], size: 26),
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
                        Icon(Icons.delete_outline, color: Colors.red[400], size: 22),
                        SizedBox(width: 12),
                        Text(
                          'Konuyu Sil',
                          style: TextStyle(color: Colors.red[400], fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTopicHeader() {
    return AnimatedBuilder(
      animation: _slideAnimation,
      builder: (context, child) {
        return SizedBox.shrink();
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
      delegate: SliverChildListDelegate([
        // Konu içeriği kartı
        _buildTopicContentCard(),
        SizedBox(height: 16),
        
        // Post başlığı
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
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
        ),
        
        // Eğer hiç post yoksa mesaj göster
        if (_posts.isEmpty)
          Center(
            child: Card(
              margin: EdgeInsets.all(16),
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
          ),
          
        // Postları göster
        ..._posts.map((post) => _buildPostWidget(post)).toList(),
      ]),
    );
  }

    // ...existing code...
    List<Map<String, dynamic>> rootPosts = [];
    Map<String, List<Map<String, dynamic>>> repliesByParent = {};
    for (var post in _posts) {
      final postId = post['_id']?.toString();
      String? parentId;
      if (post.containsKey('parentPost') && post['parentPost'] != null) {
        var parentRaw = post['parentPost'];
        if (parentRaw is String && parentRaw.isNotEmpty && parentRaw != 'null' && parentRaw != 'undefined') {
          parentId = parentRaw;
        } else if (parentRaw is int || parentRaw is double) {
          parentId = parentRaw.toString();
        } else if (parentRaw is Map && parentRaw.containsKey('_id')) {
          parentId = parentRaw['_id'].toString();
        }
      }
      if (parentId == null || parentId.isEmpty || parentId == 'null' || parentId == 'undefined') {
        rootPosts.add(post);
      } else {
        repliesByParent[parentId] = repliesByParent[parentId] ?? [];
        repliesByParent[parentId]!.add(post);
      }
      if (postId != null && !_postKeys.containsKey(postId)) {
        _postKeys[postId] = GlobalKey();
      }
    }

    List<Widget> postWidgets = [];
    int globalIndex = 0;
    void addPostWithReplies(Map<String, dynamic> post, int indent) {
      postWidgets.add(
        Padding(
          padding: EdgeInsets.only(left: 16.0 * indent),
          child: AnimatedBuilder(
            animation: _fadeAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, _slideAnimation.value * (globalIndex + 1) * 0.1),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: _buildModernPostCard(post, globalIndex),
                ),
              );
            },
          ),
        ),
      );
      globalIndex++;
      final postId = post['_id']?.toString();
      if (postId != null && repliesByParent[postId] != null) {
        for (var reply in repliesByParent[postId]!) {
          addPostWithReplies(reply, indent + 2);
        }
      }
    }
    for (var post in rootPosts) {
      addPostWithReplies(post, 0);
    }

    return SliverList(
      delegate: SliverChildListDelegate(postWidgets),
    );
  }

  Widget _buildModernPostCard(Map<String, dynamic> post, int index) {
    final postId = post['_id']?.toString();
    final isHighlighted = postId == _highlightedPostId;
    final isOwnPost = post['author']?['_id']?.toString() == _currentUserId;

    // quotedPost varsa, alıntılanan mesajı bul (id veya obje olarak, nested reply'larda da)
    Widget? quotedWidget;
    if (post.containsKey('quotedPost') && post['quotedPost'] != null) {
      final quotedRaw = post['quotedPost'];
      if (quotedRaw is Map && quotedRaw.containsKey('content')) {
        quotedWidget = Container(
          width: double.infinity,
          margin: EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!),
          ),
          padding: EdgeInsets.all(12),
          child: Text(
            quotedRaw['content'] ?? '',
            style: TextStyle(
              fontStyle: FontStyle.italic,
              color: Colors.grey[700],
            ),
          ),
        );
      } else {
        dynamic quotedId;
        if (quotedRaw is String && quotedRaw.isNotEmpty && quotedRaw != 'null' && quotedRaw != 'undefined') {
          quotedId = quotedRaw;
        } else if (quotedRaw is int || quotedRaw is double) {
          quotedId = quotedRaw.toString();
        } else if (quotedRaw is Map && quotedRaw.containsKey('_id')) {
          quotedId = quotedRaw['_id'].toString();
        }
        if (quotedId != null) {
          // quotedPost id'si root veya nested reply'larda olabilir
          Map<String, dynamic>? findQuoted(List<dynamic> posts) {
            for (var p in posts) {
              if (p is Map<String, dynamic>) {
                if (p['_id']?.toString() == quotedId || p['_id'] == quotedId) {
                  return p;
                }
                if (p['replies'] != null && p['replies'] is List) {
                  final found = findQuoted(p['replies']);
                  if (found != null) return found;
                }
              }
            }
            return null;
          }
          final quoted = findQuoted(_posts);
          if (quoted != null && quoted['content'] != null && quoted['content'].toString().trim().isNotEmpty) {
            quotedWidget = Container(
              width: double.infinity,
              margin: EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
              ),
              padding: EdgeInsets.all(12),
              child: Text(
                quoted['content'] ?? '',
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                  color: Colors.grey[700],
                ),
              ),
            );
          }
        }
      }
    }

    return AnimatedContainer(
      duration: Duration(milliseconds: 400),
      curve: Curves.easeOut,
      key: postId != null ? _postKeys[postId] : null,
      margin: EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: isHighlighted ? Color(0xFFE3F2FD) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: isHighlighted
            ? Border.all(color: Color(0xFF4F8EFF), width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: isHighlighted ? Color(0xFF4F8EFF).withOpacity(0.18) : Colors.black.withOpacity(0.07),
            blurRadius: isHighlighted ? 18 : 12,
            offset: Offset(0, isHighlighted ? 10 : 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => HapticFeedback.selectionClick(),
          child: Padding(
            padding: EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (quotedWidget != null) quotedWidget,
                Text(
                  post['content'] ?? '',
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: Colors.grey[800],
                  ),
                ),
                _buildPostEmojiBar(
                  postId ?? '',
                  _selectedEmojiByPost[postId ?? ''] ?? -1,
                  [
                    post['likeCount'] ?? 0,
                    post['heartCount'] ?? 0,
                    post['laughCount'] ?? 0,
                  ],
                ),
                SizedBox(height: 14),
                Row(
                  children: [
                    _buildMinimalActionButton(
                      Icons.format_quote_rounded,
                      'Alıntıla',
                      () {
                        setState(() {
                          _replyToPostId = postId;
                          _showReplyBox = true;
                          _postController.text = '';
                        });
                      },
                    ),
                    Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          post['author']?['name'] ?? 'Bilinmeyen',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: Colors.blue[700],
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          _formatDate(post['createdAt']),
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // Alıntı kutusu sadece ilgili postun altında açılır
                if (_showReplyBox && _replyToPostId == postId)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey[300]!),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                post['content'] ?? '',
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                            SizedBox(height: 12),
                            TextField(
                              controller: _postController,
                              maxLines: 3,
                              decoration: InputDecoration(
                                hintText: 'Yanıtınızı yazın...',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: Colors.grey[300]!),
                                ),
                                contentPadding: EdgeInsets.all(12),
                              ),
                            ),
                            SizedBox(height: 12),
                            Row(
                              children: [
                                ElevatedButton(
                                  onPressed: _isAddingPost ? null : _addPost,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Color(0xFF667eea),
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: _isAddingPost
                                    ? SizedBox(
                                        height: 18,
                                        width: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                        ),
                                      )
                                    : Text('Gönder', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                                SizedBox(width: 12),
                                IconButton(
                                  icon: Icon(Icons.close, color: Colors.grey[600]),
                                  onPressed: () {
                                    setState(() {
                                      _showReplyBox = false;
                                      _replyToPostId = null;
                                      _postController.clear();
                                    });
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMinimalActionButton(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey[300]!, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: Colors.blue[700]),
            SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: Colors.blue[700],
                fontSize: 13,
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
        // Alıntılanan mesajı bul
        Map<String, dynamic>? quotedPost;
        if (_replyToPostId != null) {
          quotedPost = _posts.firstWhere(
            (p) => p['_id']?.toString() == _replyToPostId,
            orElse: () => null,
          );
        }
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
                  if (quotedPost != null) ...[
                    SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      padding: EdgeInsets.all(12),
                      child: Text(
                        quotedPost['content'] ?? '',
                        style: TextStyle(
                          fontStyle: FontStyle.italic,
                          color: Colors.grey[700],
                        ),
                      ),
                    ),
                  ],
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
          // Konu başlığı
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
          
          // Yazar bilgileri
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
                      widget.topic['author']?['name'] ?? 'Bilinmeyen Kullanıcı',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.grey[800],
                      ),
                    ),
                    Text(
                      _formatDate(widget.topic['createdAt']),
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Etiketler
              if (widget.topic['tags'] != null && widget.topic['tags'].isNotEmpty)
                Wrap(
                  spacing: 6,
                  children: (widget.topic['tags'] as List)
                      .take(3)
                      .map((tag) => Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.blue[50],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blue[200]!),
                            ),
                            child: Text(
                              tag.toString(),
                              style: TextStyle(
                                color: Colors.blue[700],
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ))
                      .toList(),
                ),
            ],
          ),
          
          SizedBox(height: 16),
          Divider(color: Colors.grey[200]),
          SizedBox(height: 16),
          
          // Konu içeriği
          Text(
            widget.topic['content'] ?? 'İçerik bulunamadı',
            style: TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Colors.grey[700],
            ),
          ),
          
          SizedBox(height: 20),
          
          // Alt bilgi çubuğu
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.visibility, size: 16, color: Colors.grey[600]),
                SizedBox(width: 6),
                Text(
                  'Görüntüleme',
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
                Spacer(),
                Icon(Icons.chat_bubble_outline, size: 16, color: Colors.grey[600]),
                SizedBox(width: 6),
                Text(
                  '${_posts.length} yanıt',
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
