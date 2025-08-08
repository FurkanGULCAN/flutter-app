import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'create_forum_page.dart';
import 'forum_topic_detail_page.dart';
import '../services/forum_service.dart';
import '../services/user_storage_service.dart';

class ForumPage extends StatefulWidget {
  @override
  _ForumPageState createState() => _ForumPageState();
}

class _ForumPageState extends State<ForumPage> with TickerProviderStateMixin {
  final ForumService _forumService = ForumService();
  late AnimationController _fabController;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;

  List<dynamic> _categories = [];
  Map<String, List<dynamic>> _topicsByCategory = {};
  String? _selectedCategoryId;
  String? _currentUserId;
  Map<String, dynamic>? _forumStats;
  bool _isLoading = true;
  String? _error;
  int _selectedCategoryIndex = 0;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadCurrentUser();
    _loadCategories();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: Duration(milliseconds: 1500),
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
      begin: 50.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutBack,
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

  Future<void> _loadCurrentUser() async {
    final userData = await UserStorageService.getUserData();
    if (userData != null && userData['id'] != null) {
      setState(() {
        _currentUserId = userData['id'].toString();
      });
    }
  }

  Future<void> _loadCategories() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _forumService.getCategories();
      if (response['success']) {
        setState(() {
          _categories = response['data'] ?? [];
          _isLoading = false;
        });
        
        if (_categories.isNotEmpty) {
          final firstCategoryId = _categories[0]['_id'];
          _selectCategory(firstCategoryId, 0);
        }
      } else {
        setState(() {
          _error = response['message'] ?? 'Kategoriler yüklenemedi';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Ağ hatası: Kategoriler yüklenemedi';
        _isLoading = false;
      });
    }
  }

  Future<void> _selectCategory(String categoryId, int index) async {
    setState(() {
      _selectedCategoryId = categoryId;
      _selectedCategoryIndex = index;
      _isLoading = true;
    });

    try {
      final response = await _forumService.getTopicsByCategory(categoryId);
      if (response['success']) {
        setState(() {
          _topicsByCategory[categoryId] = response['data'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['message'] ?? 'Konular yüklenemedi';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Ağ hatası: Konular yüklenemedi';
        _isLoading = false;
      });
    }
  }

  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }

  Widget _buildModernHeader() {
    return FadeTransition(
      opacity: _fadeAnimation,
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
          borderRadius: BorderRadius.circular(20),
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
                Icons.forum,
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
                      'Forum Kategorileri',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildModernHeader(),
              // Kategori seçimi
              SizedBox(
                height: 54,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _categories.length,
                  separatorBuilder: (context, index) => SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final category = _categories[index];
                    final isSelected = index == _selectedCategoryIndex;
                    return GestureDetector(
                      onTap: () => _selectCategory(category['_id'], index),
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
                          category['name'] ?? 'Kategori',
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.grey[700],
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 12),
              Expanded(
                child: _isLoading
                    ? Center(child: CircularProgressIndicator())
                    : _error != null
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.error_outline, size: 64, color: Colors.red),
                                SizedBox(height: 16),
                                Text(
                                  _error!,
                                  style: TextStyle(fontSize: 16, color: Colors.red),
                                  textAlign: TextAlign.center,
                                ),
                                SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: _loadCategories,
                                  child: Text('Tekrar Dene'),
                                ),
                              ],
                            ),
                          )
                        : (_selectedCategoryId == null || (_topicsByCategory[_selectedCategoryId]?.isEmpty ?? true))
                            ? Center(
                                child: Text(
                                  'Bu kategoride henüz konu yok.',
                                  style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                                ),
                              )
                            : SingleChildScrollView(
                                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: Column(
                                  children: List.generate(
                                    _topicsByCategory[_selectedCategoryId]?.length ?? 0,
                                    (index) {
                                      final topic = _topicsByCategory[_selectedCategoryId]![index];
                                      return Container(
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
                                        child: Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(20),
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) => ForumTopicDetailPage(topic: topic),
                                                ),
                                              );
                                            },
                                            child: Padding(
                                              padding: EdgeInsets.all(20),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  SizedBox(height: 10),
                                                  Text(
                                                    topic['title'] ?? 'Başlıksız',
                                                    style: TextStyle(
                                                      fontSize: 18,
                                                      fontWeight: FontWeight.bold,
                                                      color: Colors.grey[800],
                                                    ),
                                                  ),
                                                  if (topic['content'] != null) ...[
                                                    SizedBox(height: 6),
                                                    Text(
                                                      topic['content'],
                                                      maxLines: 2,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(color: Colors.grey[700], fontSize: 14),
                                                    ),
                                                  ],
                                                  SizedBox(height: 10),
                                                  Row(
                                                    children: [
                                                      Icon(Icons.visibility_rounded, size: 18, color: Colors.grey[500]),
                                                      SizedBox(width: 4),
                                                      Text(_formatNumber(topic['views'] ?? 0), style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                                                      SizedBox(width: 16),
                                                      Icon(Icons.chat_bubble_outline_rounded, size: 18, color: Colors.grey[500]),
                                                      SizedBox(width: 4),
                                                      Text(_formatNumber(topic['replies']?.length ?? 0), style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                                                      SizedBox(width: 16),
                                                      Icon(Icons.favorite_outline_rounded, size: 18, color: Colors.grey[500]),
                                                      SizedBox(width: 4),
                                                      Text(_formatNumber(topic['likes']?.length ?? 0), style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                                                    ],
                                                  ),
                                                  Align(
                                                    alignment: Alignment.centerRight,
                                                    child: Padding(
                                                      padding: const EdgeInsets.only(top: 8),
                                                      child: Text(
                                                        topic['author']?['name'] ?? 'Anonim',
                                                        style: TextStyle(
                                                          fontWeight: FontWeight.w500,
                                                          color: Colors.blue[700],
                                                          fontSize: 13,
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
                                    },
                                  ),
                                ),
                              ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FadeTransition(
        opacity: _fadeAnimation,
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CreateForumPage(),
              ),
            );
          },
          backgroundColor: Color(0xFF6366F1),
          elevation: 4,
          label: Text('Yeni Konu'),
          icon: Icon(Icons.add),
        ),
      ),
    );
  }
}
