import 'package:flutter/material.dart';
import 'create_blog_page.dart';
import 'blog_detail_page.dart';
import '../services/blog_service.dart';

class BlogsPage extends StatefulWidget {
  @override
  _BlogsPageState createState() => _BlogsPageState();
}

class _BlogsPageState extends State<BlogsPage> {
  final BlogService _blogService = BlogService();
  List<Map<String, dynamic>> _blogs = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _testConnectionAndLoadBlogs();
  }

  Future<void> _testConnectionAndLoadBlogs() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    // Önce sunucu bağlantısını test et
    print('Sunucu bağlantısı test ediliyor...');
    final connectionTest = await _blogService.testConnection();
    print('Bağlantı test sonucu: $connectionTest');

    if (connectionTest['success'] == true) {
      // Bağlantı başarılıysa blogları yükle
      await _loadBlogs();
    } else {
      // Bağlantı başarısızsa mock data kullan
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
  
  void _createNewPost() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateBlogPage(),
      ),
    );
    
    if (result == true) {
      // Blog oluşturulduktan sonra blogları yenile
      _loadBlogs();
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Tarih yok';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Tarih yok';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        slivers: [
          // Basit AppBar - başlık ve açıklama olmadan
          SliverAppBar(
            expandedHeight: 80.0,
            floating: false,
            pinned: true,
            backgroundColor: Colors.white,
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
              ),
            ),
            iconTheme: IconThemeData(color: Colors.grey[700]),
            actions: [
              Container(
                margin: EdgeInsets.all(8),
                child: ElevatedButton.icon(
                  onPressed: _createNewPost,
                  icon: Icon(Icons.add_rounded, size: 18),
                  label: Text('Yeni Blog'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[600],
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
          
          // Blog Listesi
          // Blog Listesi
          _isLoading
              ? SliverFillRemaining(
                  child: Center(
                    child: Container(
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
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            color: Colors.grey[600]!,
                            strokeWidth: 3,
                          ),
                          SizedBox(height: 20),
                          Text(
                            'Bloglar yükleniyor...',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : _error != null
                  ? SliverFillRemaining(
                      child: Center(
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
                              Column(
                                children: [
                                  ElevatedButton.icon(
                                    onPressed: _testConnectionAndLoadBlogs,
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
                                  SizedBox(height: 10),
                                  TextButton.icon(
                                    onPressed: () async {
                                      await _loadBlogs(useMockData: true);
                                    },
                                    icon: Icon(Icons.storage),
                                    label: Text('Demo Verileri Kullan'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.blue[600],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : _blogs.isEmpty
                      ? SliverFillRemaining(
                          child: Center(
                            child: Container(
                              margin: EdgeInsets.all(20),
                              padding: EdgeInsets.all(40),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(25),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.08),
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
                                    padding: EdgeInsets.all(24),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[50],
                                      borderRadius: BorderRadius.circular(50),
                                    ),
                                    child: Icon(
                                      Icons.article_outlined,
                                      size: 60,
                                      color: Colors.grey[400],
                                    ),
                                  ),
                                  SizedBox(height: 24),
                                  Text(
                                    'Henüz Blog Yok',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey[800],
                                    ),
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'İlk blog yazısını oluşturmak için\nyukarıdaki butona tıklayın!',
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
                          ),
                        )
                      : SliverPadding(
                          padding: EdgeInsets.all(16),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final blog = _blogs[index];
                                return Container(
                                  margin: EdgeInsets.only(bottom: 16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.grey.withOpacity(0.08),
                                        spreadRadius: 3,
                                        blurRadius: 15,
                                        offset: Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => BlogDetailPage(blog: blog),
                                          ),
                                        );
                                      },
                                      child: Padding(
                                        padding: EdgeInsets.all(24),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            // Blog Başlığı
                                            Text(
                                              blog['title'] ?? 'Başlıksız',
                                              style: TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.grey[800],
                                                height: 1.3,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            SizedBox(height: 12),

                                            // Blog İçeriği (Önizleme)
                                            Text(
                                              blog['content'] ?? 'İçerik yok',
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 14,
                                                height: 1.5,
                                              ),
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            SizedBox(height: 16),

                                            // Alt Bilgiler
                                            Row(
                                              children: [
                                                // Yazar Bilgisi
                                                Container(
                                                  padding: EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey[100],
                                                    borderRadius: BorderRadius.circular(20),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons.person_rounded,
                                                        size: 16,
                                                        color: Colors.grey[600],
                                                      ),
                                                      SizedBox(width: 6),
                                                      Text(
                                                        blog['author']?['name'] ?? 'Anonim',
                                                        style: TextStyle(
                                                          color: Colors.grey[700],
                                                          fontSize: 13,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                SizedBox(width: 12),

                                                // Tarih
                                                Container(
                                                  padding: EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey[100],
                                                    borderRadius: BorderRadius.circular(20),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons.calendar_today_rounded,
                                                        size: 16,
                                                        color: Colors.grey[600],
                                                      ),
                                                      SizedBox(width: 6),
                                                      Text(
                                                        _formatDate(blog['createdAt']),
                                                        style: TextStyle(
                                                          color: Colors.grey[700],
                                                          fontSize: 13,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Spacer(),

                                                // Okuma ikonu
                                                Container(
                                                  padding: EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey[50],
                                                    borderRadius: BorderRadius.circular(20),
                                                  ),
                                                  child: Icon(
                                                    Icons.arrow_forward_ios_rounded,
                                                    size: 16,
                                                    color: Colors.grey[500],
                                                  ),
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
                              childCount: _blogs.length,
                            ),
                          ),
                        ),
        ],
      ),
    );
  }
}
