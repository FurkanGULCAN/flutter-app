import 'package:flutter/material.dart';
import '../services/blog_service.dart';
import '../services/user_storage_service.dart';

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
  late TabController _tabController;

  // İstatistikler
  int get _totalBlogs => _blogs.length;
  int get _publishedBlogs => _blogs.where((blog) => blog['status'] == 'published').length;
  int get _draftBlogs => _blogs.where((blog) => blog['status'] == 'draft').length;
  int get _totalViews => _blogs.fold(0, (sum, blog) => sum + (blog['views'] ?? 0));

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadBlogs();
  }

  @override
  void dispose() {
    _tabController.dispose();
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
          _blogs = List<Map<String, dynamic>>.from(response['data'] ?? []);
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
            blog['author']['name']
                .toString()
                .toLowerCase()
                .contains(_searchController.text.toLowerCase());
      }
      return true;
    }).toList();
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

  Future<void> _deleteBlog(String blogId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Blog Sil'),
          content: Text('Bu blogu silmek istediğinizden emin misiniz?'),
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
        final response = await _blogService.deleteBlog(blogId);
        if (response['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Blog başarıyla silindi'),
              backgroundColor: Colors.green,
            ),
          );
          _loadBlogs(); // Listeyi yenile
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message'] ?? 'Blog silinemedi'),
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

  Future<void> _updateBlogStatus(String blogId, String newStatus) async {
    try {
      final blog = _blogs.firstWhere((b) => b['_id'] == blogId);
      final response = await _blogService.updateBlog(
        id: blogId,
        title: blog['title'],
        content: blog['content'],
        status: newStatus,
      );
      
      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Blog durumu güncellendi'),
            backgroundColor: Colors.green,
          ),
        );
        _loadBlogs(); // Listeyi yenile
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

  Widget _buildBlogCard(Map<String, dynamic> blog) {
    final status = blog['status'] ?? 'unknown';
    final statusColor = status == 'published' ? Colors.green : Colors.orange;
    final statusText = status == 'published' ? 'Yayınlandı' : 'Taslak';

    return Card(
      margin: EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Blog Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        blog['title'] ?? 'Başlıksız',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Yazar: ${blog['author']?['name'] ?? 'Bilinmeyen'}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            
            SizedBox(height: 12),

            // Blog Excerpt
            if (blog['excerpt'] != null)
              Text(
                blog['excerpt'],
                style: TextStyle(
                  color: Colors.grey[700],
                  fontSize: 14,
                  height: 1.4,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

            SizedBox(height: 12),

            // Blog Stats
            Row(
              children: [
                Icon(Icons.visibility, size: 16, color: Colors.grey[600]),
                SizedBox(width: 4),
                Text(
                  '${blog['views'] ?? 0} görüntüleme',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
                SizedBox(width: 16),
                Icon(Icons.comment, size: 16, color: Colors.grey[600]),
                SizedBox(width: 4),
                Text(
                  '${blog['commentsCount'] ?? 0} yorum',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
                SizedBox(width: 16),
                Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                SizedBox(width: 4),
                Text(
                  _formatDate(blog['createdAt']),
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),

            SizedBox(height: 12),

            // Action Buttons
            Row(
              children: [
                // Durum Değiştir
                TextButton.icon(
                  onPressed: () {
                    final newStatus = status == 'published' ? 'draft' : 'published';
                    _updateBlogStatus(blog['_id'], newStatus);
                  },
                  icon: Icon(
                    status == 'published' ? Icons.unpublished : Icons.publish,
                    size: 16,
                  ),
                  label: Text(
                    status == 'published' ? 'Yayından Kaldır' : 'Yayınla',
                    style: TextStyle(fontSize: 12),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: statusColor,
                  ),
                ),
                
                Spacer(),
                
                // Düzenle
                TextButton.icon(
                  onPressed: () {
                    // TODO: Blog düzenleme sayfasına git
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Blog düzenleme özelliği yakında eklenecek'),
                        backgroundColor: Colors.blue,
                      ),
                    );
                  },
                  icon: Icon(Icons.edit, size: 16),
                  label: Text('Düzenle', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.blue,
                  ),
                ),
                
                // Sil
                TextButton.icon(
                  onPressed: () => _deleteBlog(blog['_id']),
                  icon: Icon(Icons.delete, size: 16),
                  label: Text('Sil', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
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
                    Icon(Icons.article, size: 28, color: Colors.grey[700]),
                    SizedBox(width: 12),
                    Text(
                      'Blog Yönetimi',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                    Spacer(),
                    ElevatedButton.icon(
                      onPressed: _loadBlogs,
                      icon: Icon(Icons.refresh, size: 16),
                      label: Text('Yenile'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[700],
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
                
                SizedBox(height: 16),
                
                // İstatistikler
                Row(
                  children: [
                    Expanded(
                      child: _buildStatsCard(
                        'Toplam Blog',
                        _totalBlogs.toString(),
                        Icons.article,
                        Colors.blue,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildStatsCard(
                        'Yayınlanan',
                        _publishedBlogs.toString(),
                        Icons.publish,
                        Colors.green,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildStatsCard(
                        'Taslak',
                        _draftBlogs.toString(),
                        Icons.edit,
                        Colors.orange,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildStatsCard(
                        'Toplam Görüntüleme',
                        _totalViews.toString(),
                        Icons.visibility,
                        Colors.purple,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Tabs
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.grey[700],
              unselectedLabelColor: Colors.grey[500],
              indicatorColor: Colors.grey[700],
              tabs: [
                Tab(text: 'Tüm Bloglar'),
                Tab(text: 'Yayınlanan'),
                Tab(text: 'Taslaklar'),
              ],
            ),
          ),

          // Search and Filter
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Blog ara...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    onChanged: (value) => setState(() {}),
                  ),
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Tüm Bloglar
                _buildBlogList('all'),
                // Yayınlanan
                _buildBlogList('published'),
                // Taslaklar
                _buildBlogList('draft'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlogList(String filter) {
    // TabBarView içinde setState çağırmak güvenli değil
    final currentFilter = filter;

    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.grey[700]),
            SizedBox(height: 16),
            Text('Bloglar yükleniyor...'),
          ],
        ),
      );
    }

    final filteredBlogs = _blogs.where((blog) {
      if (currentFilter != 'all' && blog['status'] != currentFilter) {
        return false;
      }
      if (_searchController.text.isNotEmpty) {
        return blog['title']
            .toString()
            .toLowerCase()
            .contains(_searchController.text.toLowerCase()) ||
            blog['author']['name']
                .toString()
                .toLowerCase()
                .contains(_searchController.text.toLowerCase());
      }
      return true;
    }).toList();

    if (filteredBlogs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.article_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Blog bulunamadı',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 8),
            Text(
              currentFilter == 'all' 
                ? 'Henüz hiç blog yok'
                : currentFilter == 'published' 
                  ? 'Henüz yayınlanmış blog yok'
                  : 'Henüz taslak blog yok',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadBlogs,
      child: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: filteredBlogs.length,
        itemBuilder: (context, index) {
          return _buildBlogCard(filteredBlogs[index]);
        },
      ),
    );
  }
}
