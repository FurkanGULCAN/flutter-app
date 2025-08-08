
import 'package:flutter/material.dart';
import '../services/user_storage_service.dart';
import '../services/forum_service.dart';
import '../services/blog_service.dart';
import '../services/notification_service.dart';
import 'forum_topic_detail_page.dart';

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedMenuIndex = 0; // 0: Harita, 1: Kullanıcılar, 2: Blog Yönetimi
  final ForumService _forumService = ForumService();
  final BlogService _blogService = BlogService();
  bool _isAdmin = false;
  List<dynamic> _news = [];
  List<dynamic> _announcements = [];
  bool _isLoadingNews = true;
  bool _isLoadingAnnouncements = true;
  List<dynamic> _popularTopics = [];
  List<dynamic> _userTopics = [];
  bool _isLoadingTopics = true;
  bool _isLoadingUserTopics = true;

  Future<void> _loadNews() async {
    setState(() { _isLoadingNews = true; });
    final response = await _blogService.getAllBlogs();
    if (response['success'] == true) {
      final blogs = response['data'] ?? [];
      // Haberler: type veya category 'haber' olanlar
      _news = blogs.where((b) {
        final type = b['type']?.toString().toLowerCase();
        final category = b['category']?.toString().toLowerCase();
        return type == 'haber' || category == 'haber';
      }).toList();
      // Son yazılar: en yeni 5 blog (tüm bloglar)
      _latestBlogs = blogs.take(5).toList();
      setState(() {
        _isLoadingNews = false;
      });
    } else {
      setState(() { _isLoadingNews = false; });
    }
  }

  Future<void> _loadAnnouncements() async {
    setState(() { _isLoadingAnnouncements = true; });
    final response = await _blogService.getAllBlogs();
    if (response['success'] == true) {
      final blogs = response['data'] ?? [];
      // Duyurular: type veya category 'duyuru' olanlar
      _announcements = blogs.where((b) {
        final type = b['type']?.toString().toLowerCase();
        final category = b['category']?.toString().toLowerCase();
        return type == 'duyuru' || category == 'duyuru';
      }).toList();
      setState(() {
        _isLoadingAnnouncements = false;
      });
    } else {
      setState(() { _isLoadingAnnouncements = false; });
    }
  }

  List<dynamic> _latestBlogs = [];

  // Type-safe helper functions
  String? _getStringValue(dynamic value) {
    if (value == null) return null;
    if (value is String) return value;
    if (value is Map && value.containsKey('name')) return value['name']?.toString();
    if (value is Map && value.containsKey('title')) return value['title']?.toString();
    if (value is Map) return '';  // Handle unknown _JsonMap objects
    return value.toString();
  }

  String _formatNumber(dynamic number) {
    if (number == null) return '0';
    
    int intValue;
    if (number is String) {
      try {
        intValue = int.tryParse(number) ?? 0;
      } catch (e) {
        return '0';
      }
    } else if (number is int) {
      intValue = number;
    } else if (number is double) {
      intValue = number.toInt();
    } else if (number is Map) {
      return '0'; // Handle _JsonMap type
    } else {
      // Diğer durumları string'e çevirip parse et
      try {
        intValue = int.tryParse(number.toString()) ?? 0;
      } catch (e) {
        return '0';
      }
    }
    
    if (intValue >= 1000) {
      return '${(intValue / 1000).toStringAsFixed(1)}K';
    }
    return intValue.toString();
  }

  String _formatDate(dynamic date) {
    if (date == null) return '';
    if (date is String) {
      try {
        DateTime dateTime = DateTime.parse(date);
        return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
      } catch (e) {
        return date;
      }
    }
    return date.toString();
  }

  @override
  void initState() {
    super.initState();
    _checkAdminStatus();
    _loadNews();
    _loadAnnouncements();
  }

  Future<void> _checkAdminStatus() async {
    try {
      final userInfo = UserStorageService.getCurrentUser();
      print('Home Page - User Info: $userInfo'); // Debug
      
      if (userInfo != null && userInfo['isAdmin'] == true) {
        print('Home Page - Kullanıcı admin, buton gösteriliyor'); // Debug
        setState(() {
          _isAdmin = true;
        });
      } else {
        print('Home Page - Kullanıcı admin değil: isAdmin=${userInfo?['isAdmin']}'); // Debug
      }
    } catch (e) {
      print('Admin kontrol hatası: $e');
    }
  }

  Future<void> _loadPopularTopics() async {
    try {
      print('Ana sayfa: Popüler konular yükleniyor...');
      final response = await _forumService.getPopularTopics();
      print('Ana sayfa: getPopularTopics response: $response');
      
      if (response['success']) {
        setState(() {
          _popularTopics = response['data'] ?? [];
          _isLoadingTopics = false;
        });
        print('Ana sayfa: ${_popularTopics.length} konu alındı');
        print('Ana sayfa: $_popularTopics konu gösteriliyor');
      } else {
        setState(() {
          _popularTopics = _getMockTopics();
          _isLoadingTopics = false;
        });
        print('Ana sayfa: Mock konular kullanılıyor');
      }
    } catch (e) {
      print('Ana sayfa: Popüler konular yüklenirken hata: $e');
      setState(() {
        _popularTopics = _getMockTopics();
        _isLoadingTopics = false;
      });
    }
  }

  Future<void> _loadUserTopics() async {
    try {
      final currentUser = UserStorageService.getCurrentUser();
      if (currentUser != null && currentUser['id'] != null) {
        final response = await _forumService.getUserPosts(currentUser['id']);
        if (response['success']) {
          setState(() {
            _userTopics = (response['data'] as List).take(5).toList();
            _isLoadingUserTopics = false;
          });
          return;
        }
      }
      
      setState(() {
        _userTopics = _getMockUserTopics();
        _isLoadingUserTopics = false;
      });
    } catch (e) {
      print('Kullanıcı konuları yüklenirken hata: $e');
      setState(() {
        _userTopics = _getMockUserTopics();
        _isLoadingUserTopics = false;
      });
    }
  }

  List<Map<String, dynamic>> _getMockTopics() {
    return [
      {
        'id': '1',
        'title': 'Flutter ile Mobil Uygulama Geliştirme',
        'author': {'name': 'Ali Veli'},
        'category': 'Teknoloji',
        'views': 1234,
        'replyCount': 45,
        'createdAt': '2024-01-15T10:30:00Z',
        'isHot': true,
      },
      {
        'id': '2',
        'title': 'Dart Programlama Dili Temelleri',
        'author': {'name': 'Ayşe Yılmaz'},
        'category': 'Eğitim',
        'views': 856,
        'replyCount': 23,
        'createdAt': '2024-01-14T15:45:00Z',
        'isHot': false,
      },
      {
        'id': '3',
        'title': 'Backend API Entegrasyonu',
        'author': {'name': 'Mehmet Demir'},
        'category': 'Geliştirme',
        'views': 2341,
        'replyCount': 67,
        'createdAt': '2024-01-13T09:15:00Z',
        'isHot': true,
      },
    ];
  }

  List<Map<String, dynamic>> _getMockUserTopics() {
    return [
      {
        'id': '1',
        'title': 'Benim İlk Flutter Projim',
        'content': 'Flutter ile ilk uygulama geliştirme deneyimim...',
        'views': 234,
        'replyCount': 12,
        'createdAt': '2024-01-15T10:30:00Z',
      },
      {
        'id': '2',
        'title': 'API Entegrasyonu Sorunu',
        'content': 'Backend API ile bağlantı kurarken karşılaştığım sorunlar...',
        'views': 156,
        'replyCount': 8,
        'createdAt': '2024-01-14T15:45:00Z',
      },
    ];
  }

  Widget _buildModernNavigationBar() {
    print('Home Page - _buildModernNavigationBar çağrıldı, _isAdmin: $_isAdmin'); // Debug
    
    List<Map<String, dynamic>> items = [
      {
        'icon': Icons.map_rounded,
        'label': 'Harita',
      },
      {
        'icon': Icons.people_alt_rounded,
        'label': 'Kullanıcılar',
      },
    ];

    // Admin öğelerini ekle
    if (_isAdmin) {
      print('Home Page - Admin menü öğeleri ekleniyor'); // Debug
      items.addAll([
        {
          'icon': Icons.dashboard_customize_rounded,
          'label': 'Blog Yönetimi',
        },
        {
          'icon': Icons.category_rounded,
          'label': 'Forum Kategorileri',
        },
        {
          'icon': Icons.assessment_rounded,
          'label': 'Sınav Sonuçları',
        },
      ]);
    } else {
      print('Home Page - Admin değil, admin menü öğeleri eklenmiyor'); // Debug
    }

    // Profil her zaman son sırada
    items.add({
      'icon': Icons.person_rounded,
      'label': 'Profil',
    });

    print('Home Page - Toplam menü öğesi sayısı: ${items.length}'); // Debug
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
                if (items[index]['label'] == 'Forum Kategorileri') {
                  Navigator.pushNamed(context, '/adminForumCategories');
                } else if (items[index]['label'] == 'Sınav Sonuçları') {
                  Navigator.pushNamed(context, '/admin-exam-results');
                }
                // Diğer menü geçişleri burada eklenebilir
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

  @override
  Widget build(BuildContext context) {
    final String baseImageUrl = "http://localhost:3001";
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(Icons.home, color: Colors.grey[700], size: 28),
                    SizedBox(width: 12),
                    Text(
                      'Ana Sayfa',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                  ],
                ),
              ),
              // SON YAZILAR
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Text('Son Yazılar', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              _isLoadingNews
                  ? Center(child: CircularProgressIndicator())
                  : _latestBlogs.isEmpty
                      ? Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Text('Hiç yazı bulunamadı.'),
                        )
                      : Column(
                          children: _latestBlogs.map((blog) {
                            final imageUrlRaw = blog['image'] ?? blog['photo'] ?? blog['cover'];
                            String? fullImageUrl;
                            if (imageUrlRaw != null && imageUrlRaw.toString().isNotEmpty) {
                              fullImageUrl = imageUrlRaw.toString().startsWith('http')
                                  ? imageUrlRaw.toString()
                                  : baseImageUrl + imageUrlRaw.toString();
                            }
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                              child: ListTile(
                                title: Text(blog['title'] ?? blog['name'] ?? 'Başlık yok'),
                                subtitle: Text(blog['excerpt'] ?? blog['summary'] ?? blog['content'] ?? ''),
                                trailing: Text(blog['category'] ?? blog['type'] ?? ''),
                              ),
                            );
                          }).toList(),
                        ),
              // HABERLER
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Text('Haberler', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              _isLoadingNews
                  ? Center(child: CircularProgressIndicator())
                  : _news.isEmpty
                      ? Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Text('Hiç haber bulunamadı.'),
                        )
                      : Column(
                          children: _news.map((news) {
                            final imageUrlRaw = news['image'] ?? news['photo'] ?? news['cover'];
                            String? fullImageUrl;
                            if (imageUrlRaw != null && imageUrlRaw.toString().isNotEmpty) {
                              fullImageUrl = imageUrlRaw.toString().startsWith('http')
                                  ? imageUrlRaw.toString()
                                  : baseImageUrl + imageUrlRaw.toString();
                            }
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                              child: ListTile(
                                title: Text(news['title'] ?? news['name'] ?? 'Başlık yok'),
                                subtitle: Text(news['excerpt'] ?? news['summary'] ?? news['content'] ?? ''),
                                trailing: Text(news['category'] ?? news['type'] ?? ''),
                              ),
                            );
                          }).toList(),
                        ),
              // DUYURULAR
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Text('Duyurular', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              _isLoadingAnnouncements
                  ? Center(child: CircularProgressIndicator())
                  : _announcements.isEmpty
                      ? Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Text('Hiç duyuru bulunamadı.'),
                        )
                      : Column(
                          children: _announcements.map((ann) {
                            final imageUrlRaw = ann['image'] ?? ann['photo'] ?? ann['cover'];
                            String? fullImageUrl;
                            if (imageUrlRaw != null && imageUrlRaw.toString().isNotEmpty) {
                              fullImageUrl = imageUrlRaw.toString().startsWith('http')
                                  ? imageUrlRaw.toString()
                                  : baseImageUrl + imageUrlRaw.toString();
                            }
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                              child: ListTile(
                                leading: (fullImageUrl != null && fullImageUrl.isNotEmpty)
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          fullImageUrl,
                                          width: 56,
                                          height: 56,
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                    : Icon(Icons.article_outlined, size: 40, color: Colors.grey[400]),
                                title: Text(ann['title'] ?? ann['name'] ?? 'Başlık yok'),
                                subtitle: Text(ann['excerpt'] ?? ann['summary'] ?? ann['content'] ?? ''),
                                trailing: Text(ann['category'] ?? ann['type'] ?? ''),
                              ),
                            );
                          }).toList(),
                        ),
            ],
          ),
        ),
      ),
    );
  }
}