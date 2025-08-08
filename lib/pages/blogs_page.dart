import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'create_blog_page.dart';
import 'blog_detail_page.dart';
import '../services/blog_service.dart';

class BlogsPage extends StatefulWidget {
  @override
  _BlogsPageState createState() => _BlogsPageState();
}

class _BlogsPageState extends State<BlogsPage> with TickerProviderStateMixin {
  final BlogService _blogService = BlogService();
  late AnimationController _animationController;
  late AnimationController _fabController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _scaleAnimation;
  
  List<Map<String, dynamic>> _blogs = [];
  List<Map<String, dynamic>> _filteredBlogs = [];
  List<Map<String, dynamic>> _categories = [];
  bool _isLoading = true;
  String? _error;
  String _selectedCategory = 'Tümü';

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadCategories();
    _testConnectionAndLoadBlogs();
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
      parent: _animationController,
      curve: Curves.elasticOut,
    ));

    _animationController.forward();
    _fabController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _fabController.dispose();
    super.dispose();
  }

  Future<void> _testConnectionAndLoadBlogs() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    print('Sunucu bağlantısı test ediliyor...');
    final connectionTest = await _blogService.testConnection();
    print('Bağlantı test sonucu: $connectionTest');

    if (connectionTest['success'] == true) {
      await _loadBlogs();
    } else {
      print('Sunucu bağlantısı kurulamadı, mock data kullanılıyor...');
      await _loadBlogs(useMockData: true);
    }
  }

  Future<void> _loadBlogs({bool useMockData = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      print('Blog servisi çağrılıyor...');
      Map<String, dynamic> response;
      
      if (useMockData) {
        response = await _blogService.getMockBlogs();
        print('Mock data kullanılıyor');
      } else {
        response = await _blogService.getAllBlogs();
      }
      
      print('Blog servisi yanıtı: $response');
      
      if (response['success'] == true) {
        setState(() {
          _blogs = List<Map<String, dynamic>>.from(response['data'] ?? []);
          _filteredBlogs = _blogs; // Başlangıçta tüm blogları göster
          print('${_blogs.length} blog yüklendi');
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['message'] ?? 'Bloglar yüklenirken hata oluştu';
          print('Blog yükleme hatası: $_error');
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Ağ hatası: $e';
        print('Blog yükleme exception: $e');
        _isLoading = false;
      });
    }
  }

  Future<void> _loadCategories() async {
    try {
      print('Kategoriler yükleniyor...');
      final response = await _blogService.getBlogCategories();
      
      if (response['success'] == true) {
        setState(() {
          _categories = List<Map<String, dynamic>>.from(response['data'] ?? []);
          
          // Tümü kategorisini ekle veya güncelle
          if (_categories.isNotEmpty && _categories[0]['name'] != 'Tümü') {
            _categories.insert(0, {'name': 'Tümü', 'count': _blogs.length});
          }
          
          // İlk yüklemede kategorileri ayarla
          _onCategoryTap(_selectedCategory);
          
          print('${_categories.length} kategori yüklendi');
        });
      } else {
        // Hata durumunda varsayılan kategorileri kullan
        setState(() {
          _categories = [
            {'name': 'Tümü', 'count': _blogs.length},
            {'name': 'Teknoloji', 'count': 0},
            {'name': 'Programlama', 'count': 0},
            {'name': 'Mobil', 'count': 0},
            {'name': 'Web', 'count': 0},
            {'name': 'AI/ML', 'count': 0},
            {'name': 'Diğer', 'count': 0},
          ];
        });
      }
    } catch (e) {
      print('Kategori yükleme hatası: $e');
      setState(() {
        _categories = [
          {'name': 'Tümü', 'count': _blogs.length},
          {'name': 'Teknoloji', 'count': 0},
          {'name': 'Programlama', 'count': 0},
          {'name': 'Mobil', 'count': 0},
          {'name': 'Web', 'count': 0},
          {'name': 'AI/ML', 'count': 0},
          {'name': 'Diğer', 'count': 0},
        ];
      });
    }
  }

  void _onCategoryTap(String category) {
    if (category == 'Tümü') {
      setState(() {
        _filteredBlogs = _blogs;
      });
    } else {
      setState(() {
        _filteredBlogs = _blogs.where((blog) {
          // Eğer blog'da category alanı varsa onu kontrol et
          final blogCategory = blog['category']?.toString().toLowerCase() ?? '';
          final targetCategory = category.toLowerCase();
          
          return blogCategory.contains(targetCategory) || 
                 blog['title']?.toString().toLowerCase().contains(targetCategory) == true ||
                 blog['content']?.toString().toLowerCase().contains(targetCategory) == true ||
                 blog['tags']?.toString().toLowerCase().contains(targetCategory) == true;
        }).toList();
      });
    }
    print('Kategori seçildi: $category, ${_filteredBlogs.length} blog gösteriliyor');
  }
  
  void _createNewPost() async {
    HapticFeedback.lightImpact();
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => CreateBlogPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOut;

          var tween = Tween(begin: begin, end: end).chain(
            CurveTween(curve: curve),
          );

          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
    
    if (result == true) {
      _loadBlogs();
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
        slivers: [
          _buildModernAppBar(),
          SliverToBoxAdapter(child: _buildStatsSection()),
          SliverToBoxAdapter(child: _buildCategoriesSection()),
          if (_isLoading)
            SliverFillRemaining(child: _buildLoadingState())
          else if (_error != null)
            SliverFillRemaining(child: _buildErrorState())
          else
            _buildBlogsList(),
        ],
      ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  Widget _buildModernAppBar() {
    return SliverAppBar(
      expandedHeight: 180,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF6B73FF),
                Color(0xFF000DFF),
                Color(0xFF9A9CE3),
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AnimatedBuilder(
                    animation: _fadeAnimation,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _fadeAnimation.value,
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                Icons.article_outlined,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                            SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Blog',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  Text(
                                    'Teknoloji dünyasından güncel yazılar',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.9),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatsSection() {
    return AnimatedBuilder(
      animation: _slideAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Container(
              margin: EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(child: _buildStatCard('Toplam Blog', '${_blogs.length}', Icons.article, Color(0xFF6B73FF))),
                  SizedBox(width: 12),
                  Expanded(child: _buildStatCard('Bu Ay', '12', Icons.calendar_today, Color(0xFF000DFF))),
                  SizedBox(width: 12),
                  Expanded(child: _buildStatCard('Popüler', '8', Icons.trending_up, Color(0xFF9A9CE3))),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withOpacity(0.1),
            color.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesSection() {
    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: Container(
            height: 50,
            margin: EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = category['name'] == _selectedCategory;
                
                return Container(
                  margin: EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          category['name'] ?? '',
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.grey[700],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (category['count'] != null && category['count'] > 0) ...[
                          SizedBox(width: 4),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.white.withOpacity(0.2) : Color(0xFF6B73FF).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${category['count']}',
                              style: TextStyle(
                                color: isSelected ? Colors.white : Color(0xFF6B73FF),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = category['name'] ?? '';
                      });
                      HapticFeedback.selectionClick();
                      _onCategoryTap(category['name'] ?? '');
                    },
                    backgroundColor: Colors.white,
                    selectedColor: Color(0xFF6B73FF),
                    elevation: isSelected ? 4 : 1,
                    shadowColor: Color(0xFF6B73FF).withOpacity(0.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? Color(0xFF6B73FF) : Colors.grey[300]!,
                        width: 1,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildBlogsList() {
    final filteredBlogs = _filteredBlogs;
    
    if (filteredBlogs.isEmpty) {
      return SliverFillRemaining(
        child: _buildEmptyState(),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final blog = filteredBlogs[index];
          
          return AnimatedBuilder(
            animation: _slideAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, _slideAnimation.value * (index + 1) * 0.1),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: _buildModernBlogCard(blog, index),
                ),
              );
            },
          );
        },
        childCount: filteredBlogs.length,
      ),
    );
  }

  Widget _buildModernBlogCard(Map<String, dynamic> blog, int index) {
    return Container(
      margin: EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) => 
                  BlogDetailPage(blog: blog),
                transitionsBuilder: (context, animation, secondaryAnimation, child) {
                  const begin = Offset(1.0, 0.0);
                  const end = Offset.zero;
                  const curve = Curves.easeInOut;

                  var tween = Tween(begin: begin, end: end).chain(
                    CurveTween(curve: curve),
                  );

                  return SlideTransition(
                    position: animation.drive(tween),
                    child: child,
                  );
                },
              ),
            );
          },
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (blog['category'] != null)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Color(0xFF6B73FF).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                blog['category'] ?? 'Genel',
                                style: TextStyle(
                                  color: Color(0xFF6B73FF),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          SizedBox(height: 8),
                          Text(
                            blog['title'] ?? 'Başlıksız',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                              height: 1.3,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (blog['excerpt'] != null || blog['content'] != null) ...[
                  SizedBox(height: 16),
                  Text(
                    blog['excerpt'] ?? blog['content']?.toString().substring(0, 100) ?? '',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                      height: 1.5,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                SizedBox(height: 16),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: Color(0xFF6B73FF),
                      child: Text(
                        (blog['author']?['name']?.toString().substring(0, 1).toUpperCase() ?? 'U'),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            blog['author']?['name'] ?? 'Bilinmeyen',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[800],
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            _formatDate(blog['createdAt']),
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildInfoChip(
                      Icons.visibility_outlined,
                      _formatNumber(blog['views']),
                      Color(0xFF6B73FF),
                    ),
                    SizedBox(width: 8),
                    _buildInfoChip(
                      Icons.chat_bubble_outline,
                      _formatNumber(blog['comments']?.length),
                      Color(0xFF000DFF),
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

  Widget _buildInfoChip(IconData icon, String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String? category) {
    switch (category?.toLowerCase()) {
      case 'teknoloji':
        return Icons.computer;
      case 'programlama':
        return Icons.code;
      case 'mobil':
        return Icons.phone_android;
      case 'web':
        return Icons.web;
      case 'ai/ml':
        return Icons.psychology;
      default:
        return Icons.article;
    }
  }

  Widget _buildFloatingActionButton() {
    return AnimatedBuilder(
      animation: _fabController,
      builder: (context, child) {
        return Transform.scale(
          scale: _fabController.value,
          child: FloatingActionButton.extended(
            onPressed: _createNewPost,
            backgroundColor: Color(0xFF6B73FF),
            elevation: 8,
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text(
                  'Yeni Blog',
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
            'Bloglar yükleniyor...',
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
              onPressed: _testConnectionAndLoadBlogs,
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

  Widget _buildEmptyState() {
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
              Icons.article_outlined,
              size: 48,
              color: Colors.grey[400],
            ),
            SizedBox(height: 16),
            Text(
              'Henüz blog yok',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            SizedBox(height: 8),
            Text(
              'İlk blogu sen yaz!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _createNewPost,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF6B73FF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text('Blog Yaz'),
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
