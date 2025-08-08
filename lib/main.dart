import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'pages/admin_forum_categories_page.dart';
import 'pages/home_page.dart';
import 'pages/forum_page.dart';
import 'pages/blogs_page.dart';
import 'pages/profile_page.dart';
import 'pages/login_page.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/admin_users_page.dart';
import 'pages/admin_blogs_page.dart';
import 'pages/notifications_page.dart';
import 'pages/blog_detail_page.dart';
import 'pages/forum_topic_detail_page.dart';
import 'pages/create_blog_page.dart';
import 'pages/create_forum_page.dart';
import 'pages/create_category_page.dart';
import 'pages/exams_page.dart';
import 'pages/exam_detail_page.dart';
import 'pages/exam_results_page.dart';
import 'pages/admin_exam_results_page.dart';
import 'services/user_storage_service.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ISPDER',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.grey,
      ),
      initialRoute: '/login',
      routes: {
        '/': (context) => MyHomePage(title: 'ISPDER'),
        '/login': (context) => LoginPage(),
        '/home': (context) => MyHomePage(title: 'ISPDER'),
        '/register': (context) => RegisterPage(),
        '/forum': (context) => ForumPage(),
        '/blogs': (context) => BlogsPage(),
        '/create-blog': (context) => CreateBlogPage(),
        '/create-forum': (context) => CreateForumPage(),
        '/create-category': (context) => CreateCategoryPage(),
        '/adminForumCategories': (context) => AdminForumCategoriesPage(),
        '/exams': (context) => ExamsPage(),
        '/exam-results': (context) => ExamResultsPage(),
        '/admin-exam-results': (context) => AdminExamResultsPage(),
      },
      onGenerateRoute: (settings) {
        final uri = Uri.parse(settings.name ?? '');
        
        // Blog detay sayfası
        if (settings.name == '/blog_detail') {
          final blog = settings.arguments as Map<String, dynamic>;
          return MaterialPageRoute(
            builder: (context) => BlogDetailPage(blog: blog),
          );
        }
        
        // Forum topic detay sayfası - /forum/topic/{topicId} formatı
        if (uri.pathSegments.length >= 3 && 
            uri.pathSegments[0] == 'forum' && 
            uri.pathSegments[1] == 'topic') {
          final topicId = uri.pathSegments[2];
          final postId = uri.fragment.startsWith('post-') ? uri.fragment.substring(5) : null;
          
          // Topic verisi arguments'ten al veya topicId ile oluştur
          Map<String, dynamic> topic;
          if (settings.arguments != null && settings.arguments is Map<String, dynamic>) {
            topic = settings.arguments as Map<String, dynamic>;
          } else {
            // Minimal topic verisi oluştur
            topic = {
              '_id': topicId,
              'title': 'Forum Başlığı',
              'scrollToPostId': postId, // Belirli bir gönderiye scroll için
            };
          }
          
          return MaterialPageRoute(
            builder: (context) => ForumTopicDetailPage(topic: topic),
          );
        }
        
        // Kategori düzenleme sayfası
        if (settings.name == '/edit-category') {
          final category = settings.arguments as Map<String, dynamic>;
          return MaterialPageRoute(
            builder: (context) => CreateCategoryPage(category: category),
          );
        }
        
        // Sınav detay sayfası
        if (settings.name == '/exam-detail') {
          final examId = settings.arguments as String;
          return MaterialPageRoute(
            builder: (context) => ExamDetailPage(examId: examId),
          );
        }
        
        return null;
      },
    );
  }
}
class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _selectedIndex = 0;
  bool _isAdmin = false;
  bool _isLoading = true;
  int _unreadNotificationCount = 0;

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  Future<void> _checkUserRole() async {
    try {
      final userData = await UserStorageService.getUserData();
      print('Main.dart - Kullanıcı verisi: $userData'); // Debug
      print('Main.dart - Role: ${userData?['role']}'); // Debug
      print('Main.dart - isLoggedIn: ${UserStorageService.isLoggedIn()}'); // Debug
      
      // Eğer kullanıcı giriş yapmamışsa admin değil
      if (!UserStorageService.isLoggedIn() || userData == null) {
        print('Main.dart - Kullanıcı giriş yapmamış, admin değil'); // Debug
        setState(() {
          _isAdmin = false;
          _selectedIndex = 0; // Index'i sıfırla
          _isLoading = false;
        });
        return;
      }
      
      final isAdminNow = userData['role'] == 'admin';
      
      setState(() {
        _isAdmin = isAdminNow;
        // Rol değişiyorsa index'i sıfırla
        if (_isAdmin != isAdminNow) {
          _selectedIndex = 0;
        }
        // Admin değilse ve index 4'ten büyükse sıfırla
        if (!_isAdmin && _selectedIndex > 4) {
          _selectedIndex = 0;
        }
        // Admin ise ve index 4'ten büyükse sıfırla
        if (_isAdmin && _selectedIndex > 4) {
          _selectedIndex = 0;
        }
        _isLoading = false;
      });
      print('Main.dart - _isAdmin: $_isAdmin, _selectedIndex: $_selectedIndex'); // Debug
      
      // Admin değilse bildirim sayısını al
      if (!_isAdmin) {
        _loadUnreadNotificationCount();
      }
    } catch (e) {
      print('Main.dart - Kullanıcı role kontrolü hatası: $e'); // Debug
      setState(() {
        _isAdmin = false;
        _selectedIndex = 0;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadUnreadNotificationCount() async {
    try {
      final response = await NotificationService.getUnreadCount();
      if (response['success'] == true) {
        setState(() {
          _unreadNotificationCount = response['count'] ?? 0;
        });
      }
    } catch (e) {
      print('Bildirim sayısı yüklenemedi: $e');
    }
  }

  void _onItemTapped(int index) {
    print('Main.dart - _onItemTapped çağrıldı: index=$index, _isAdmin=$_isAdmin'); // Debug
    
    // Admin için geçerli index kontrolü
    if (_isAdmin && index > 4) {
      print('Main.dart - Admin için geçersiz index: $index, 0 yapılıyor'); // Debug
      index = 0;
    }
    // Normal kullanıcı için geçerli index kontrolü
    if (!_isAdmin && index > 4) {
      print('Main.dart - Kullanıcı için geçersiz index: $index, 0 yapılıyor'); // Debug
      index = 0;
    }
    
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _getSelectedPage() {
    print('Main.dart - _getSelectedPage çağrıldı: _isAdmin=$_isAdmin, _selectedIndex=$_selectedIndex'); // Debug
    if (_isAdmin) {
      // Admin için sayfalar
      switch (_selectedIndex) {
        case 0:
          return AdminUsersPage();
        case 1:
          return AdminBlogsPage();
        case 2:
          return AdminForumCategoriesPage();
        case 3:
          return ExamsPage();
        case 4:
          return ProfilePage();
        default:
          print('Main.dart - Admin için geçersiz index: $_selectedIndex, AdminUsersPage gösteriliyor'); // Debug
          return AdminUsersPage();
      }
    } else {
      // Normal kullanıcı için sayfalar
      switch (_selectedIndex) {
        case 0:
          return HomePage();
        case 1:
          return ForumPage();
        case 2:
          return ExamsPage();
        case 3:
          return NotificationsPage(
            onUnreadCountChanged: (int newCount) {
              setState(() {
                _unreadNotificationCount = newCount;
              });
            },
          );
        case 4:
          return ProfilePage();
        default:
          print('Main.dart - Kullanıcı için geçersiz index: $_selectedIndex, HomePage gösteriliyor'); // Debug
          return HomePage();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    print('Main.dart - build çağrıldı: _isLoading=$_isLoading, _isAdmin=$_isAdmin'); // Debug
    
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.blueAccent),
              SizedBox(height: 16),
              Text('Yükleniyor...'),
            ],
          ),
        ),
      );
    }

    // Eğer kullanıcı giriş yapmamışsa login sayfasına yönlendir
    if (!UserStorageService.isLoggedIn()) {
      print('Main.dart - Kullanıcı giriş yapmamış, login sayfasına yönlendiriliyor'); // Debug
      return LoginPage();
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        elevation: 0,
        backgroundColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1.0),
          child: Container(
            color: Colors.grey.shade300,
            height: 1.0,
          ),
        ),
        actions: _isAdmin ? [
          IconButton(
            icon: Icon(Icons.logout, color: Colors.red),
            onPressed: () {
              UserStorageService.logout();
              setState(() {
                _isAdmin = false;
                _selectedIndex = 0;
              });
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => LoginPage()),
                (route) => false,
              );
            },
            tooltip: 'Çıkış Yap',
          ),
        ] : null,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/images.png',
                  width: 36,
                  height: 36,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  isAntiAlias: true,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: (_isAdmin ? Colors.grey[600]! : Colors.grey[600]!)!.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isAdmin ? Icons.admin_panel_settings : Icons.business,
                        color: _isAdmin ? Colors.grey[600]! : Colors.grey[600]!,
                        size: 20,
                      ),
                    );
                  },
                ),
              ),
            ),
            SizedBox(width: 8),
            Text(
              _isAdmin ? 'ISPDER ADMIN' : 'ISPDER',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      body: _getSelectedPage(),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        items: _isAdmin ? const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.admin_panel_settings),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.category),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.quiz),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: '',
          ),
        ] : <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.forum),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.quiz),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: _unreadNotificationCount > 0 
                ? Badge(
                    label: Text(_unreadNotificationCount.toString()),
                    child: Icon(Icons.notifications),
                  )
                : Icon(Icons.notifications),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: '',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: _isAdmin ? Colors.purple : Colors.blueAccent,
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
        backgroundColor: Colors.white,
        elevation: 8,
      ),
    );
  }
}
