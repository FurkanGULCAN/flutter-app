import 'package:flutter/material.dart';
import 'dart:io';
import 'edit_profile_page.dart';
import 'login_page.dart';
import '../services/user_storage_service.dart';
import '../services/user_service.dart';
import '../services/blog_service.dart';
import '../services/forum_service.dart';

class ProfilePage extends StatefulWidget {
  @override
  _ProfilePageState createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  int _forumPostsCount = 0;
  int _blogPostsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadUserStats();
  }

  Future<void> _loadUserStats() async {
    await Future.wait([
      _loadForumPostsCount(),
      _loadBlogPostsCount(),
    ]);
  }

  Future<void> _loadForumPostsCount() async {
    try {
      // Backend'den kullanıcının forum yazıları sayısını al
      final userData = await UserStorageService.getUserData();
      if (userData != null && userData['id'] != null) {
        final forumService = ForumService();
        final response = await forumService.getUserPosts(userData['id'].toString());
        
        if (response['success'] == true && response['data'] != null) {
          setState(() {
            _forumPostsCount = (response['data'] as List).length;
          });
        } else {
          // Mock data kullan
          setState(() {
            _forumPostsCount = 5;
          });
        }
      }
    } catch (e) {
      print('Forum yazıları yüklenirken hata: $e');
      setState(() {
        _forumPostsCount = 0;
      });
    }
  }

  Future<void> _loadBlogPostsCount() async {
    try {
      // Backend'den kullanıcının blog yazıları sayısını al
      final userData = await UserStorageService.getUserData();
      if (userData != null && userData['id'] != null) {
        final blogService = BlogService();
        final response = await blogService.getUserBlogs(userData['id'].toString());
        
        if (response['success'] == true && response['data'] != null) {
          setState(() {
            _blogPostsCount = (response['data'] as List).length;
          });
        } else {
          // Mock data kullan
          setState(() {
            _blogPostsCount = 3;
          });
        }
      }
    } catch (e) {
      print('Blog yazıları yüklenirken hata: $e');
      setState(() {
        _blogPostsCount = 0;
      });
    }
  }

  Future<void> _loadUserData() async {
    try {
      // Önce yerel depodan kullanıcı verilerini al
      final localUserData = await UserStorageService.getUserData();
      
      // Eğer kullanıcı giriş yapmışsa backend'den güncel bilgileri çek
      if (localUserData != null && UserStorageService.isLoggedIn()) {
        try {
          final profileResponse = await UserService.getProfile();
          
          if (profileResponse['success'] == true) {
            // Backend'den gelen güncel veriler
            _userData = profileResponse['data'];
            
            // Yerel depolamayı da güncelle
            if (_userData != null) {
              final currentToken = await UserStorageService.getAuthToken();
              if (currentToken != null) {
                UserStorageService.saveUser(_userData!, currentToken);
              }
            }
          } else {
            // Backend'den veri alınamazsa yerel veriyi kullan
            print('Backend\'den profil alınamadı: ${profileResponse['message']}');
            _userData = localUserData;
          }
        } catch (e) {
          print('Backend bağlantı hatası: $e');
          // Backend'e bağlanılamazsa yerel veriyi kullan
          _userData = localUserData;
        }
      } else if (localUserData != null) {
        // Kullanıcı giriş yapmamışsa yerel veriyi kullan
        _userData = localUserData;
      } else {
        // Hiç veri yoksa demo veri kullan
        _userData = {
          'name': 'Furkan Demirel',
          'email': 'furkan@example.com',
          'profileImage': 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?ixlib=rb-1.2.1&auto=format&fit=crop&w=500&q=60',
        };
      }
      
      setState(() {
        _isLoading = false;
      });
      
    } catch (e) {
      print('Kullanıcı verileri yüklenirken hata: $e');
      // Hata durumunda demo veri kullan
      _userData = {
        'name': 'Furkan Demirel',
        'email': 'furkan@example.com',
        'profileImage': 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?ixlib=rb-1.2.1&auto=format&fit=crop&w=500&q=60',
      };
      setState(() {
        _isLoading = false;
      });
    }
  }

  bool _hasValidProfileImage() {
    return _userData != null && 
           _userData!['profileImage'] != null && 
           _userData!['profileImage'].toString().isNotEmpty;
  }

  String _getProfileImageUrl() {
    if (_userData?['profileImage'] == null) return '';
    return UserService.getFullProfileImageUrl(_userData!['profileImage'].toString());
  }
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF8F9FA), Color(0xFFFFFFFF)],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Profil Başlığı
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 2,
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Profil Fotoğrafı
                  GestureDetector(
                    onTap: null, // _showImagePickerBottomSheet,
                    child: Stack(
                      children: [
                        _isLoading
                            ? CircleAvatar(
                                radius: 60,
                                backgroundColor: Colors.grey[300]!,
                                child: CircularProgressIndicator(
                                  color: Colors.grey[600]!,
                                  strokeWidth: 3,
                                ),
                              )
                            : Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.grey[600]!,
                                ),
                                child: _hasValidProfileImage()
                                    ? ClipOval(
                                        child: Image.network(
                                          _getProfileImageUrl(),
                                          fit: BoxFit.cover,
                                          width: 120,
                                          height: 120,
                                          loadingBuilder: (context, child, loadingProgress) {
                                            if (loadingProgress == null) return child;
                                            return Center(
                                              child: CircularProgressIndicator(
                                                value: loadingProgress.expectedTotalBytes != null
                                                    ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                                    : null,
                                                color: Colors.white,
                                                strokeWidth: 2,
                                              ),
                                            );
                                          },
                                          errorBuilder: (context, error, stackTrace) {
                                            print('Profil resmi yükleme hatası: $error');
                                            return Icon(
                                              Icons.person,
                                              size: 60,
                                              color: Colors.white,
                                            );
                                          },
                                        ),
                                      )
                                    : Icon(
                                        Icons.person,
                                        size: 60,
                                        color: Colors.white,
                                      ),
                              ),
                        if (!_isLoading)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.grey[600]!,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                Icons.camera_alt,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),
                  // Kullanıcı Adı
                  _isLoading
                      ? CircularProgressIndicator(
                          color: Colors.grey[600]!,
                          strokeWidth: 2,
                        )
                      : Text(
                          _userData?['name'] ?? 'Kullanıcı Adı Yok',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                  SizedBox(height: 8),
                  // E-mail
                  _isLoading
                      ? SizedBox.shrink()
                      : Text(
                          _userData?['email'] ?? 'Email Yok',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600]!,
                          ),
                        ),
                  SizedBox(height: 16),
                  // Düzenle Butonu
                  ElevatedButton.icon(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditProfilePage(),
                        ),
                      );
                      
                      // Eğer profil güncellendi ise verileri yenile
                      if (result == true) {
                        await _loadUserData(); // Profil verilerini yeniden yükle
                      }
                    },
                    icon: Icon(Icons.edit, color: Colors.white),
                    label: Text(
                      'Profili Düzenle',
                      style: TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
            
            SizedBox(height: 24),
            
            // İstatistikler
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 2,
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem('Forum Yazıları', _forumPostsCount.toString(), Icons.forum),
                  _buildStatItem('Blog Yazıları', _blogPostsCount.toString(), Icons.article),
                ],
              ),
            ),
            
            SizedBox(height: 24),
            
            // Ayarlar
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 2,
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Hesap Ayarları
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Colors.grey.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey[600]!.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.settings,
                            color: Colors.grey[600]!,
                            size: 20,
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            'Hesap Ayarları',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 16,
                          color: Colors.grey[600]!,
                        ),
                      ],
                    ),
                  ),
                  
                  // Bildirimler
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Colors.grey.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey[600]!.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.notifications,
                            color: Colors.grey[600]!,
                            size: 20,
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            'Bildirimler',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 16,
                          color: Colors.grey[600]!,
                        ),
                      ],
                    ),
                  ),
                  
                  // Gizlilik
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Colors.grey.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey[600]!.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.privacy_tip,
                            color: Colors.grey[600]!,
                            size: 20,
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            'Gizlilik',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 16,
                          color: Colors.grey[600]!,
                        ),
                      ],
                    ),
                  ),
                  
                  // Çıkış Yap
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: InkWell(
                      onTap: () {
                        // Çıkış yap işlemi
                        showDialog(
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              title: Text('Çıkış Yap'),
                              content: Text('Çıkış yapmak istediğinizden emin misiniz?'),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                  },
                                  child: Text('İptal'),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    Navigator.pushAndRemoveUntil(
                                      context,
                                      MaterialPageRoute(builder: (context) => LoginPage()),
                                      (route) => false,
                                    );
                                  },
                                  child: Text('Çıkış Yap'),
                                ),
                              ],
                            );
                          },
                        );
                      },
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.logout,
                              color: Colors.red,
                              size: 20,
                            ),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              'Çıkış Yap',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.red,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: Colors.grey[600]!,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String title, String value, IconData icon) {
    return Column(
      children: [
        Icon(
          icon,
          size: 30,
          color: Colors.grey[600]!,
        ),
        SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600]!,
          ),
        ),
      ],
    );
  }

  // Profil resmi seçme bottom sheet'i göster
  void _showImagePickerBottomSheet() {
    // Geçici olarak devre dışı - Image picker kaldırıldı
  }
  }

  // Image picker option widget'ı
  Widget _buildImagePickerOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return Container(); // Geçici olarak boş widget
  }

  // Resim seç ve yükle
  Future<void> _pickImage(dynamic source) async {
    // Geçici olarak devre dışı - Image picker kaldırıldı
  }

  // Profil resmini kaldır
  Future<void> _removeProfileImage() async {
    // Geçici olarak devre dışı - Image picker kaldırıldı
  }
}
