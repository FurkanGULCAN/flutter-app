import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/blog_service.dart';
import '../services/user_storage_service.dart';
import 'create_blog_page.dart';

class AdminBlogsPage extends StatefulWidget {
  @override
  _AdminBlogsPageState createState() => _AdminBlogsPageState();
}

class _AdminBlogsPageState extends State<AdminBlogsPage> with TickerProviderStateMixin {
  final BlogService _blogService = BlogService();
  final TextEditingController _searchController = TextEditingController();
  
  List<Map<String, dynamic>> _blogs = [];
  bool _isLoading = true;
  String _selectedFilter = 'all'; // all, published, draft
  int _selectedMenuIndex = 2; // 0: Harita, 1: Kullanıcılar, 2: Blog Yönetimi
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // İstatistikler
  int get _totalBlogs => _blogs.length;
  int get _publishedBlogs => _blogs.where((blog) => blog['status'] == 'published').length;
  int get _draftBlogs => _blogs.where((blog) => blog['status'] == 'draft').length;
  int get _totalViews => _blogs.fold<int>(0, (sum, blog) {
    final views = blog['views'];
    if (views is int) return sum + views;
    if (views is String) return sum + (int.tryParse(views) ?? 0);
    return sum;
  });

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadBlogs();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: Duration(milliseconds: 1200),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutBack,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadBlogs() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final response = await _blogService.getAllBlogsManage();
      if (response['success'] == true) {
        setState(() {
          // API'den gelen veriyi güvenli hale getir
          final rawData = response['data'] ?? [];
          _blogs = List<Map<String, dynamic>>.from(rawData.map((blog) => _sanitizeBlogData(blog)));
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Bloglar yüklenemedi'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  List<Map<String, dynamic>> get _filteredBlogs {
    return _blogs.where((blog) {
      if (_selectedFilter != 'all' && blog['status'] != _selectedFilter) {
        return false;
      }
      if (_searchController.text.isNotEmpty) {
        return blog['title']
            .toString()
            .toLowerCase()
            .contains(_searchController.text.toLowerCase()) ||
            (_getStringValue(blog['author']) ?? '')
                .toString()
                .toLowerCase()
                .contains(_searchController.text.toLowerCase());
      }
      return true;
    }).toList();
  }

  // API'den gelen blog verisini güvenli hale getir
  Map<String, dynamic> _sanitizeBlogData(dynamic blogData) {
    if (blogData is! Map) return {};
    
    final blog = Map<String, dynamic>.from(blogData);
    
    // Views değerini güvenli int'e çevir
    if (blog['views'] != null) {
      if (blog['views'] is String) {
        blog['views'] = int.tryParse(blog['views']) ?? 0;
      } else if (blog['views'] is! int) {
        blog['views'] = 0;
      }
    } else {
      blog['views'] = 0;
    }
    
    // Diğer sayısal değerleri de güvenli hale getir
    if (blog['commentsCount'] != null) {
      if (blog['commentsCount'] is String) {
        blog['commentsCount'] = int.tryParse(blog['commentsCount']) ?? 0;
      } else if (blog['commentsCount'] is! int) {
        blog['commentsCount'] = 0;
      }
    } else {
      blog['commentsCount'] = 0;
    }
    
    return blog;
  }

  // Sayıları güvenli formatlama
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

  Future<void> _updateBlogStatus(String blogId, String newStatus) async {
    try {
      final blog = _blogs.firstWhere((b) => b['_id'] == blogId, orElse: () => {});
      final title = (blog['title'] ?? '').toString();
      final content = (blog['content'] ?? '').toString();
      final status = (newStatus ?? '').toString();
      // Sadece başlık ve içerik zorunlu
      if (title.isEmpty || content.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Başlık ve içerik alanları boş olamaz!'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Dosya Flutter'da seçildiyse backend'e uygun tipte ilet
      dynamic imageFile;
      if (blog.containsKey('localImageFile') && blog['localImageFile'] != null) {
        // Web ise XFile, mobil/desktop ise File
        imageFile = blog['localImageFile'];
      } else {
        imageFile = null;
      }
      final response = await _blogService.updateBlog(
        blogId.toString(),
        title: title,
        content: content,
        status: status,
        imageFile: imageFile,
      );
      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Blog durumu güncellendi'),
            backgroundColor: Colors.green,
          ),
        );
        await _loadBlogs(); // Listeyi yenile (güncelleme sonrası)
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Durum güncellenemedi'),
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

  Widget _buildStatsCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF8FAFF),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF8FAFF),
              Color(0xFFEEF4FF),
              Color(0xFFFAFCFF),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildModernHeader(),
              _buildFilterAndSearch(),
              Expanded(
                child: _buildBlogsList(),
              ),
            ],
          ),
        ),
      ),
      // bottomNavigationBar kaldırıldı
      floatingActionButton: _buildCreateBlogFAB(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildModernNavigationBar() {
    final items = [
      {
        'icon': Icons.map_rounded,
        'label': 'Harita',
      },
      {
        'icon': Icons.people_alt_rounded,
        'label': 'Kullanıcılar',
      },
      {
        'icon': Icons.dashboard_customize_rounded,
        'label': 'Blog Yönetimi',
      },
      {
        'icon': Icons.person_rounded,
        'label': 'Profil',
      },
    ];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0xFF6366F1).withOpacity(0.10),
            blurRadius: 16,
            offset: Offset(0, -2),
          ),
        ],
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (index) {
          final selected = _selectedMenuIndex == index;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedMenuIndex = index;
                // Burada sayfa geçişi ekleyebilirsin
              });
            },
            child: AnimatedContainer(
              duration: Duration(milliseconds: 300),
              curve: Curves.easeOut,
              padding: EdgeInsets.symmetric(horizontal: 18, vertical: selected ? 10 : 8),
              decoration: BoxDecoration(
                color: selected ? Color(0xFF6366F1).withOpacity(0.08) : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    items[index]['icon'] as IconData,
                    color: selected ? Color(0xFF6366F1) : Colors.grey[500],
                    size: selected ? 30 : 26,
                  ),
                  SizedBox(height: 4),
                  Text(
                    items[index]['label'] as String,
                    style: TextStyle(
                      color: selected ? Color(0xFF6366F1) : Colors.grey[500],
                      fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                      fontSize: selected ? 13 : 12,
                      letterSpacing: 0.2,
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

  // ...eski _buildCreateBlogFAB fonksiyonu zaten mevcut, tekrar eklemeye gerek yok...
  Widget _buildModernHeader() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Container(
          margin: EdgeInsets.all(20),
          padding: EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF6366F1),
                Color(0xFF8B5CF6),
                Color(0xFFEC4899),
                Color(0xFFF59E0B),
              ],
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.dashboard,
                  size: 32,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 20),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: 4),
                      Text(
                        'Blog Yönetim Sistemi',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Yenile butonu kaldırıldı
            ],
          ),
        ),
      ),
    );
  }

  // Filter and Search UI
  Widget _buildFilterAndSearch() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            _buildFilterChip('Tümü', _selectedFilter == 'all'),
            SizedBox(width: 8),
            _buildFilterChip('Yayında', _selectedFilter == 'published'),
            SizedBox(width: 8),
            _buildFilterChip('Taslak', _selectedFilter == 'draft'),
            SizedBox(width: 16),
            Expanded(
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'ara',
                  prefixIcon: Icon(Icons.search, size: 18),
                  contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (value) {
                  setState(() {});
                },
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildFilterChip(String label, bool isSelected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          switch (label) {
            case 'Tümü':
              _selectedFilter = 'all';
              break;
            case 'Yayında':
              _selectedFilter = 'published';
              break;
            case 'Taslak':
              _selectedFilter = 'draft';
              break;
          }
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                )
              : null,
          color: isSelected ? null : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.grey[300]!,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey[700],
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildBlogsList() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 20,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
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

    final filteredBlogs = _getFilteredBlogs();

    if (filteredBlogs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 20,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.article_outlined,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Blog bulunamadı',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    _getEmptyMessage(),
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadBlogs,
      color: Color(0xFF6366F1),
      child: ListView.builder(
        padding: EdgeInsets.all(20),
        itemCount: filteredBlogs.length,
        itemBuilder: (context, index) {
          final blog = filteredBlogs[index];
          return _buildBlogCard(blog, index);
        },
      ),
    );
  // Fonksiyonun sonunda fazladan kapama parantezi kaldırıldı.
  }

  Widget _buildCreateBlogFAB() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CreateBlogPage(),
            ),
          ).then((result) async {
            if (result != null && result == true) {
              await _loadBlogs();
            }
          });
        },
        backgroundColor: Color(0xFF6366F1),
        elevation: 4,
        label: Text('Yeni Blog'),
        icon: Icon(Icons.add),
      ),
    );
  }

  List<dynamic> _getFilteredBlogs() {
    return _blogs.where((blog) {
      // Filter kontrolü
      if (_selectedFilter != 'all' && blog['status'] != _selectedFilter) {
        return false;
      }
      
      // Arama kontrolü
      if (_searchController.text.isNotEmpty) {
        final searchTerm = _searchController.text.toLowerCase();
        return blog['title'].toString().toLowerCase().contains(searchTerm) ||
               (_getStringValue(blog['author']) ?? '').toString().toLowerCase().contains(searchTerm);
      }
      
      return true;
    }).toList();
  }

  String _getEmptyMessage() {
    switch (_selectedFilter) {
      case 'published':
        return 'Henüz yayınlanmış blog yok';
      case 'draft':
        return 'Henüz taslak blog yok';
      default:
        return 'Henüz hiç blog yok';
    }
  }

  Widget _buildBlogCard(dynamic blog, int index) {
    final isPublished = blog['status'] == 'published';
    final isDraft = blog['status'] == 'draft';
    
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, 0.1),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Interval(
              (index * 0.1).clamp(0.0, 1.0),
              ((index * 0.1) + 0.2).clamp(0.0, 1.0),
              curve: Curves.easeOutBack,
            ),
          ),
        ),
        child: Container(
          margin: EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 20,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  blog['title'] ?? 'Başlıksız',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey[800],
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: isPublished
                                      ? Color(0xFF10B981).withOpacity(0.1)
                                      : Color(0xFFF59E0B).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isPublished ? 'Yayında' : 'Taslak',
                                  style: TextStyle(
                                    color: isPublished
                                        ? Color(0xFF10B981)
                                        : Color(0xFFF59E0B),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Yazar: ${_getStringValue(blog['author']) ?? 'Bilinmiyor'}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 4),
                          if (blog['category'] != null)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Color(0xFF6366F1).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _getStringValue(blog['category']) ?? 'Kategori',
                                style: TextStyle(
                                  color: Color(0xFF6366F1),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          SizedBox(height: 12),
                          
                          // Aksiyon butonları - yukarı taşındı
                          Row(
                            children: [
                              _buildActionButton(
                                'Düzenle',
                                Icons.edit_outlined,
                                Color(0xFF3B82F6),
                                () => _editBlog(blog),
                              ),
                              SizedBox(width: 8),
                              blog['status'] == 'draft'
                                  ? _buildActionButton(
                                      'Yayınla',
                                      Icons.publish,
                                      Color(0xFF10B981),
                                      () async {
                                        await _updateBlogStatus(blog['_id'], 'published');
                                      },
                                    )
                                  : _buildActionButton(
                                      'Taslak',
                                      Icons.save_outlined,
                                      Color(0xFFF59E0B),
                                      () => _saveDraft(blog),
                                    ),
                              SizedBox(width: 8),
                              _buildActionButton(
                                'Sil',
                                Icons.delete_outline,
                                Color(0xFFEF4444),
                                () => _deleteBlog(blog),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatViews(dynamic views) {
    if (views == null) return '0';
    
    int number;
    if (views is int) {
      number = views;
    } else if (views is String) {
      number = int.tryParse(views) ?? 0;
    } else {
      number = 0;
    }
    
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    } else {
      return number.toString();
    }
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: Colors.grey[500],
        ),
        SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String text,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: color.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: color,
            ),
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
      ),
    );
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Bilinmiyor';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Bilinmiyor';
    }
  }

  // Aksiyon metodları
  void _editBlog(dynamic blog) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateBlogPage(blog: blog),
      ),
    ).then((result) async {
      // Backend'e uygun şekilde dosya objesini bloga ekle ve güncelle
      if (result != null && result is Map && result.containsKey('localImageFile')) {
        final index = _blogs.indexWhere((b) => b['_id'] == blog['_id']);
        if (index != -1) {
          final updatedBlog = Map<String, dynamic>.from(_blogs[index]);
          updatedBlog['localImageFile'] = result['localImageFile'];
          // Debug: Dosya objesinin tipi ve içeriği
          print('DEBUG: Dosya objesi tipi: [33m${updatedBlog['localImageFile']?.runtimeType}[0m');
          print('DEBUG: Dosya objesi: [36m${updatedBlog['localImageFile']}[0m');
          // Backend'e uygun şekilde updateBlog fonksiyonunu çağır
          final response = await _blogService.updateBlog(
            updatedBlog['_id'].toString(),
            title: updatedBlog['title']?.toString() ?? '',
            content: updatedBlog['content']?.toString() ?? '',
            status: updatedBlog['status']?.toString() ?? '',
            imageFile: updatedBlog['localImageFile'],
          );
          // Debug: Backend yanıtı
          print('DEBUG: Backend response: [35m$response[0m');
          if (response['success'] == true) {
            setState(() {
              _blogs[index]['localImageFile'] = updatedBlog['localImageFile'];
            });
            await _loadBlogs();
          } else {
            String errorMsg = response['message']?.toString() ?? 'Blog güncellenemedi';
            if (response.containsKey('error')) {
              errorMsg += '\nBackend error: ' + response['error'].toString();
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(errorMsg),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } else if (result != null && result == true) {
        await _loadBlogs();
      }
    });
  }

  void _saveDraft(dynamic blog) async {
    try {
      await _updateBlogStatus(blog['_id'], 'draft');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Blog taslak olarak kaydedildi'),
          backgroundColor: Color(0xFFF59E0B),
        ),
      );
      await _loadBlogs();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _deleteBlog(dynamic blog) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Blog Sil',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          content: Text(
            'Bu blogu silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.',
            style: TextStyle(color: Colors.grey[600]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'İptal',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                
                // Loading durumu göster
                setState(() {
                  _isLoading = true;
                });
                
                try {
                  final response = await _blogService.deleteBlog(blog['_id']);
                  
                  if (response['success'] == true) {
                    // Silinen blogu listeden manuel olarak kaldır
                    setState(() {
                      _blogs.removeWhere((b) => b['_id'] == blog['_id']);
                      _isLoading = false;
                    });
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Blog başarıyla silindi'),
                        backgroundColor: Color(0xFF10B981),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    );
                  } else {
                    setState(() {
                      _isLoading = false;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(response['message'] ?? 'Blog silinemedi'),
                        backgroundColor: Colors.red,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    );
                  }
                } catch (e) {
                  setState(() {
                    _isLoading = false;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Hata: $e'),
                      backgroundColor: Colors.red,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFFEF4444),
                foregroundColor: Colors.white,
              ),
              child: Text('Sil'),
            ),
          ],
        );
      },
    );
  }

  String? _getStringValue(dynamic value) {
    if (value == null) return null;
    if (value is String) return value;
    if (value is Map && value.containsKey('name')) return value['name']?.toString();
    if (value is Map && value.containsKey('title')) return value['title']?.toString();
    if (value is Map) return '';  // Handle unknown _JsonMap objects
    return value.toString();
  }
}
