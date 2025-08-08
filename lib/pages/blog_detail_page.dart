import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/blog_service.dart';
import '../services/user_storage_service.dart';

class BlogDetailPage extends StatefulWidget {
  final Map<String, dynamic> blog;

  const BlogDetailPage({Key? key, required this.blog}) : super(key: key);

  @override
  _BlogDetailPageState createState() => _BlogDetailPageState();
}

class _BlogDetailPageState extends State<BlogDetailPage> 
    with TickerProviderStateMixin {
  final BlogService _blogService = BlogService();
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  late AnimationController _animationController;
  late AnimationController _fabController;
  late AnimationController _replyAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _scaleAnimation;
  
  Map<String, dynamic>? _blogDetail;
  bool _isLoading = true;
  bool _isAddingComment = false;
  String? _error;
  String? _currentUserId;
  bool _showCommentBox = false;
  bool _isLiked = false;
  int _likesCount = 0;
  String? _highlightedCommentId; // Vurgulanacak yorum ID'si
  bool _isHighlighting = false; // Vurgulama animasyonu durumu
  final Map<String, GlobalKey> _commentKeys = {}; // Her comment için global key

  @override
  void initState() {
    super.initState();
    print('DEBUG: BlogDetailPage initState - blog: ${widget.blog}');
    print('DEBUG: scrollToCommentId: ${widget.blog['scrollToCommentId']}');
    _setupAnimations();
    _loadCurrentUser();
    _loadBlogDetail();
    _initializeLikes();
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

    _replyAnimationController = AnimationController(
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
      parent: _replyAnimationController,
      curve: Curves.elasticOut,
    ));

    _animationController.forward();
    _fabController.forward();
  }

  void _initializeLikes() {
    _likesCount = widget.blog['likes']?.length ?? 0;
    if (_currentUserId != null) {
      _isLiked = widget.blog['likes']?.contains(_currentUserId) ?? false;
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _fabController.dispose();
    _replyAnimationController.dispose();
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    final userData = await UserStorageService.getUserData();
    if (userData != null && userData['id'] != null) {
      setState(() {
        _currentUserId = userData['id'].toString();
      });
      _initializeLikes();
    }
  }

  Future<void> _loadBlogDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final blogResponse = await _blogService.getBlogById(widget.blog['_id']);
      if (blogResponse['success'] == true) {
        final commentsResponse = await _blogService.getBlogComments(widget.blog['_id']);
        
        setState(() {
          _blogDetail = blogResponse['data'];
          if (commentsResponse['success'] == true) {
            _blogDetail!['comments'] = commentsResponse['data'] ?? [];
          } else {
            _blogDetail!['comments'] = [];
          }
          _isLoading = false;
        });
        
        // Eğer belirli bir comment'e scroll edilmesi gerekiyorsa
        if (widget.blog['scrollToCommentId'] != null) {
          _highlightedCommentId = widget.blog['scrollToCommentId'];
          _scrollToComment(widget.blog['scrollToCommentId']);
        }
      } else {
        setState(() {
          _error = blogResponse['message'] ?? 'Blog detayı yüklenirken hata oluştu';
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

  void _scrollToComment(String commentId) {
    print('DEBUG: _scrollToComment çağrıldı, commentId: $commentId');
    // Scroll işlemini bir miktar geciktir ki widget'lar render olsun
    Future.delayed(Duration(milliseconds: 1000), () {
      print('DEBUG: Scroll işlemi başlatılıyor...');
      
      // GlobalKey kullanarak doğru widget'ı bul (highlight sistemiyle aynı mantık)
      final key = _commentKeys[commentId];
      if (key != null && key.currentContext != null && _scrollController.hasClients) {
        print('DEBUG: Comment key bulundu, pozisyon hesaplanıyor...');
        
        try {
          // Widget'ın RenderBox'ını al (highlight sistemiyle aynı)
          final RenderBox renderBox = key.currentContext!.findRenderObject() as RenderBox;
          
          // Widget'ın ScrollView içindeki mutlak pozisyonunu hesapla
          final RenderObject? scrollViewRenderObject = _scrollController.position.context.storageContext.findRenderObject();
          
          if (scrollViewRenderObject != null) {
            // Widget'ın ekrandaki global pozisyonunu al
            final Offset globalPosition = renderBox.localToGlobal(Offset.zero);
            
            // ScrollView'ın ekrandaki global pozisyonunu al
            final RenderBox scrollViewBox = scrollViewRenderObject as RenderBox;
            final Offset scrollViewGlobalPosition = scrollViewBox.localToGlobal(Offset.zero);
            
            // Widget'ın ScrollView içindeki relatif pozisyonunu hesapla
            final double relativePosition = globalPosition.dy - scrollViewGlobalPosition.dy;
            
            // Hedef scroll pozisyonu = mevcut scroll + widget'ın ScrollView içindeki pozisyonu - margin
            final targetScrollPosition = _scrollController.offset + relativePosition - 200; // 200px margin (daha fazla boşluk)
            
            print('DEBUG: Widget global pozisyonu: ${globalPosition.dy}');
            print('DEBUG: ScrollView global pozisyonu: ${scrollViewGlobalPosition.dy}');
            print('DEBUG: Widget ScrollView içindeki relatif pozisyonu: $relativePosition');
            print('DEBUG: Mevcut scroll offset: ${_scrollController.offset}');
            print('DEBUG: Hesaplanan hedef pozisyon: $targetScrollPosition');
            print('DEBUG: Max scroll extent: ${_scrollController.position.maxScrollExtent}');
            
            // Scroll pozisyonunu sınırlar içinde tut
            final clampedPosition = targetScrollPosition.clamp(0.0, _scrollController.position.maxScrollExtent);
            print('DEBUG: Sınırlandırılmış pozisyon: $clampedPosition');
            
            _scrollController.animateTo(
              clampedPosition,
              duration: Duration(milliseconds: 1000),
              curve: Curves.easeInOut,
            );
            print('DEBUG: Scroll animasyonu başlatıldı');
            
            // Scroll tamamlandıktan sonra highlight animasyonu başlat
            Future.delayed(Duration(milliseconds: 1100), () {
              _startHighlightAnimation();
            });
          } else {
            print('DEBUG: ScrollView RenderObject bulunamadı, fallback kullanılıyor');
            _fallbackScroll(commentId);
          }
          
        } catch (e) {
          print('DEBUG: RenderBox hatası: $e');
          // Fallback: eski yöntemle scroll yap
          _fallbackScroll(commentId);
        }
      } else {
        print('DEBUG: Comment key bulunamadı veya scroll controller yok');
        // Fallback: eski yöntemle scroll yap
        _fallbackScroll(commentId);
      }
    });
  }

  void _fallbackScroll(String commentId) {
    final commentIndex = _findCommentIndex(commentId);
    if (commentIndex != -1) {
      final position = 800.0 + (commentIndex * 150.0);
      print('DEBUG: Fallback scroll pozisyonu: $position');
      _scrollController.animateTo(
        position,
        duration: Duration(milliseconds: 1000),
        curve: Curves.easeInOut,
      );
      Future.delayed(Duration(milliseconds: 1100), () {
        _startHighlightAnimation();
      });
    }
  }

  double _calculateBlogContentHeight() {
    final blog = _blogDetail ?? widget.blog;
    final titleLength = (blog['title']?.toString().length ?? 0);
    final contentLength = (blog['content']?.toString().length ?? 0);
    
    // Dinamik yükseklik hesaplama
    double baseHeight = 300.0; // Temel padding, avatar, category vs.
    double titleHeight = (titleLength / 40) * 35.0; // 40 karakter per line, 35px line height
    double contentHeight = (contentLength / 50) * 24.0; // 50 karakter per line, 24px line height
    
    final totalHeight = baseHeight + titleHeight + contentHeight;
    print('DEBUG: Blog content height hesaplandı: $totalHeight (title: $titleHeight, content: $contentHeight)');
    return totalHeight;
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
          _highlightedCommentId = null;
        });
      }
    });
  }

  int _findCommentIndex(String commentId) {
    print('DEBUG: _findCommentIndex çağrıldı, aranan commentId: $commentId');
    final comments = _blogDetail?['comments'] as List<dynamic>? ?? [];
    print('DEBUG: Toplam comment sayısı: ${comments.length}');
    for (int i = 0; i < comments.length; i++) {
      print('DEBUG: Comment $i - ID: ${comments[i]['_id']} / ${comments[i]['id']}');
      if (comments[i]['_id'] == commentId || comments[i]['id'] == commentId) {
        print('DEBUG: Comment bulundu! Index: $i');
        return i;
      }
    }
    print('DEBUG: Comment bulunamadı!');
    return -1;
  }

  Future<void> _toggleLike() async {
    if (_currentUserId == null) {
      _showSnackBar('Beğenmek için giriş yapmalısınız', isError: true);
      return;
    }

    setState(() {
      if (_isLiked) {
        _likesCount--;
        _isLiked = false;
      } else {
        _likesCount++;
        _isLiked = true;
      }
    });

    HapticFeedback.lightImpact();

    try {
      final response = await _blogService.toggleBlogLike(widget.blog['_id']);
      if (response['success'] != true) {
        // Hata durumunda geri al
        setState(() {
          if (_isLiked) {
            _likesCount--;
            _isLiked = false;
          } else {
            _likesCount++;
            _isLiked = true;
          }
        });
        _showSnackBar('Beğeni işlemi başarısız', isError: true);
      }
    } catch (e) {
      // Hata durumunda geri al
      setState(() {
        if (_isLiked) {
          _likesCount--;
          _isLiked = false;
        } else {
          _likesCount++;
          _isLiked = true;
        }
      });
      _showSnackBar('Ağ hatası: $e', isError: true);
    }
  }

  Future<void> _addComment() async {
    if (_commentController.text.trim().isEmpty) {
      _showSnackBar('Lütfen bir yorum yazın', isError: true);
      return;
    }

    if (_currentUserId == null) {
      _showSnackBar('Yorum yapmak için giriş yapmalısınız', isError: true);
      return;
    }

    setState(() {
      _isAddingComment = true;
    });

    try {
      final response = await _blogService.addBlogComment(
        blogId: widget.blog['_id'],
        content: _commentController.text.trim(),
      );

      if (response['success'] == true) {
        _commentController.clear();
        setState(() {
          _showCommentBox = false;
        });
        _replyAnimationController.reverse();
        _showSnackBar('Yorum başarıyla eklendi');
        HapticFeedback.lightImpact();
        _loadBlogDetail();
      } else {
        _showSnackBar(response['message'] ?? 'Yorum eklenirken hata oluştu', isError: true);
      }
    } catch (e) {
      _showSnackBar('Hata: $e', isError: true);
    } finally {
      setState(() {
        _isAddingComment = false;
      });
    }
  }

  void _toggleCommentBox() {
    setState(() {
      _showCommentBox = !_showCommentBox;
    });
    
    if (_showCommentBox) {
      _replyAnimationController.forward();
      HapticFeedback.selectionClick();
    } else {
      _replyAnimationController.reverse();
      _commentController.clear();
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
          else ...[
            SliverToBoxAdapter(child: _buildBlogContent()),
            SliverToBoxAdapter(child: _buildActionSection()),
            SliverToBoxAdapter(child: _buildCommentsSection()),
          ],
        ],
      ),
      floatingActionButton: _buildFloatingActionButton(),
      bottomSheet: _showCommentBox ? _buildCommentBox() : null,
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
                Color(0xFF6B73FF),
                Color(0xFF000DFF),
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
              'Blog Detayı',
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
          child: IconButton(
            icon: Icon(Icons.share_outlined, color: Colors.white, size: 20),
            onPressed: () {
              HapticFeedback.lightImpact();
              _showSnackBar('Paylaş özelliği yakında eklenecek');
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBlogContent() {
    final blog = _blogDetail ?? widget.blog;
    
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
                padding: EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Kategori ve Başlık
                    if (blog['category'] != null) ...[
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF6B73FF), Color(0xFF000DFF)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          blog['category'],
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      SizedBox(height: 16),
                    ],
                    
                    // Başlık
                    Text(
                      blog['title'] ?? 'Başlıksız',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                        height: 1.2,
                      ),
                    ),
                    
                    SizedBox(height: 20),
                    
                    // Yazar Bilgisi
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: Color(0xFF6B73FF),
                          child: Text(
                            (blog['author']?['name']?.toString().substring(0, 1).toUpperCase() ?? 'U'),
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                blog['author']?['name'] ?? 'Bilinmeyen',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[800],
                                  fontSize: 16,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                _formatDate(blog['createdAt']),
                                style: TextStyle(
                                  color: Colors.grey[500],
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            _buildInfoChip(
                              Icons.visibility_outlined,
                              _formatNumber(blog['views']),
                              Color(0xFF6B73FF),
                            ),
                            SizedBox(width: 8),
                            _buildInfoChip(
                              Icons.access_time_outlined,
                              '5 dk',
                              Color(0xFF000DFF),
                            ),
                          ],
                        ),
                      ],
                    ),
                    
                    SizedBox(height: 24),
                    Divider(color: Colors.grey[200]),
                    SizedBox(height: 24),
                    
                    // İçerik
                    Text(
                      blog['content'] ?? 'İçerik bulunamadı',
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.7,
                        color: Colors.grey[700],
                        letterSpacing: 0.2,
                      ),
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

  Widget _buildActionSection() {
    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    _isLiked ? Icons.favorite : Icons.favorite_outline,
                    '$_likesCount Beğeni',
                    _isLiked ? Colors.red : Colors.grey[600]!,
                    _toggleLike,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: _buildActionButton(
                    Icons.chat_bubble_outline,
                    '${_blogDetail?['comments']?.length ?? 0} Yorum',
                    Color(0xFF6B73FF),
                    _toggleCommentBox,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: _buildActionButton(
                    Icons.share_outlined,
                    'Paylaş',
                    Colors.grey[600]!,
                    () {
                      HapticFeedback.lightImpact();
                      _showSnackBar('Paylaş özelliği yakında eklenecek');
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentsSection() {
    final comments = _blogDetail?['comments'] ?? [];
    
    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return FadeTransition(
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
                      Icon(
                        Icons.chat_bubble_outline,
                        color: Color(0xFF6B73FF),
                        size: 24,
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Yorumlar (${comments.length})',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ],
                  ),
                  
                  if (comments.isEmpty) ...[
                    SizedBox(height: 20),
                    Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.chat_outlined,
                            size: 48,
                            color: Colors.grey[400],
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Henüz yorum yok',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            'İlk yorumu sen yap!',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    SizedBox(height: 20),
                    ...comments.asMap().entries.map((entry) {
                      final index = entry.key;
                      final comment = entry.value;
                      final commentId = comment['_id'] ?? comment['id'];
                      
                      // Her comment için global key oluştur
                      if (!_commentKeys.containsKey(commentId)) {
                        _commentKeys[commentId] = GlobalKey();
                      }
                      
                      return _buildCommentCard(comment, index);
                    }).toList(),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCommentCard(Map<String, dynamic> comment, int index) {
    final commentId = comment['_id'] ?? comment['id'];
    final isHighlighted = _highlightedCommentId == commentId && _isHighlighting;
    
    return AnimatedContainer(
      key: _commentKeys[commentId], // GlobalKey'i widget'a ata
      duration: Duration(milliseconds: 500),
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isHighlighted ? Color(0xFF6B73FF).withOpacity(0.1) : Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHighlighted ? Color(0xFF6B73FF) : Colors.grey[200]!,
          width: isHighlighted ? 2 : 1,
        ),
        boxShadow: isHighlighted ? [
          BoxShadow(
            color: Color(0xFF6B73FF).withOpacity(0.3),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ] : [],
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
                  backgroundColor: isHighlighted ? Color(0xFF6B73FF) : Color(0xFF6B73FF),
                  child: Text(
                    (comment['author']?['name']?.toString().substring(0, 1).toUpperCase() ?? 'U'),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: Duration(milliseconds: 500),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isHighlighted ? Color(0xFF6B73FF) : Colors.grey[800]!,
                        fontSize: 14,
                      ),
                      child: Text(comment['author']?['name'] ?? 'Bilinmeyen'),
                    ),
                    Text(
                      _formatDate(comment['createdAt']),
                      style: TextStyle(
                        color: Colors.grey[500],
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
              fontSize: 14,
              height: 1.5,
              color: isHighlighted ? Colors.grey[800]! : Colors.grey[700]!,
              fontWeight: isHighlighted ? FontWeight.w500 : FontWeight.normal,
            ),
            child: Text(comment['content'] ?? ''),
          ),
        ],
      ),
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
          Icon(icon, size: 14, color: color),
          SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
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
            onPressed: _toggleCommentBox,
            backgroundColor: Color(0xFF6B73FF),
            elevation: 8,
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.comment_outlined, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text(
                  'Yorum Yaz',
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

  Widget _buildCommentBox() {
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
                          'Yorum yazıyor...',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _toggleCommentBox,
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
                      controller: _commentController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Yorumunuzu yazın...',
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
                      onPressed: _isAddingComment ? null : _addComment,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF6B73FF),
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 2,
                      ),
                      child: _isAddingComment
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
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6B73FF)),
              strokeWidth: 3,
            ),
          ),
          SizedBox(height: 20),
          Text(
            'Blog yükleniyor...',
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
              onPressed: _loadBlogDetail,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF6B73FF),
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

  String _formatDate(dynamic dateString) {
    if (dateString == null) return 'Tarih yok';
    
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

  String _formatNumber(dynamic value) {
    if (value == null) return '0';
    
    int number;
    if (value is int) {
      number = value;
    } else if (value is String) {
      number = int.tryParse(value) ?? 0;
    } else if (value is double) {
      number = value.toInt();
    } else {
      // Diğer durumları string'e çevirip parse et
      try {
        number = int.tryParse(value.toString()) ?? 0;
      } catch (e) {
        return '0';
      }
    }
    
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    } else {
      return number.toString();
    }
  }
}
