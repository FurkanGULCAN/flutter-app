import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiService {
  // Platform kontrolü ile backend URL belirleme  
  static String get baseUrl => dotenv.env['API_BASE_URL'] ?? (kIsWeb ? 'http://localhost:5002/api' : 'http://10.0.2.2:5002/api');
  
  static Map<String, String> get headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // Backend'e bağlanabilir mi test et
  static Future<bool> testConnection() async {
    try {
      print('Testing connection to: $baseUrl');
      final response = await http.get(
        Uri.parse('$baseUrl/health'), // Health endpoint
        headers: headers,
      ).timeout(Duration(seconds: 5));
      
      print('Health Check Response: ${response.statusCode}');
      print('Response Body: ${response.body}');
      return response.statusCode == 200;
    } catch (e) {
      print('Connection Test Failed: $e');
      return false;
    }
  }

  // Popüler konuları getir
  static Future<List<Map<String, dynamic>>> getPopularTopics() async {
    try {
      print('Fetching popular topics from: $baseUrl/topics/popular');
      final response = await http.get(
        Uri.parse('$baseUrl/topics/popular'),
        headers: headers,
      );
      
      print('Popular Topics Response: ${response.statusCode}');
      print('Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        } else if (data is Map && data['data'] != null) {
          return List<Map<String, dynamic>>.from(data['data']);
        } else if (data is Map && data['topics'] != null) {
          return List<Map<String, dynamic>>.from(data['topics']);
        }
        return [];
      } else {
        print('API Error: ${response.statusCode} - ${response.body}');
        return _getMockPopularTopics();
      }
    } catch (e) {
      print('Network Error (Popular Topics): $e');
      return _getMockPopularTopics();
    }
  }

  // Blogları getir
  static Future<List<Map<String, dynamic>>> getBlogs() async {
    try {
      print('Fetching blogs from: $baseUrl/blogs');
      final response = await http.get(
        Uri.parse('$baseUrl/blogs'),
        headers: headers,
      );
      
      print('Blogs Response: ${response.statusCode}');
      print('Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        } else if (data is Map && data['data'] != null) {
          return List<Map<String, dynamic>>.from(data['data']);
        } else if (data is Map && data['blogs'] != null) {
          return List<Map<String, dynamic>>.from(data['blogs']);
        }
        return [];
      } else {
        print('API Error: ${response.statusCode} - ${response.body}');
        return _getMockBlogs();
      }
    } catch (e) {
      print('Network Error (Blogs): $e');
      return _getMockBlogs();
    }
  }

  // Kullanıcı konularını getir
  static Future<List<Map<String, dynamic>>> getUserTopics() async {
    try {
      print('Fetching user topics from: $baseUrl/topics/user');
      final response = await http.get(
        Uri.parse('$baseUrl/topics/user'),
        headers: headers,
      );
      
      print('User Topics Response: ${response.statusCode}');
      print('Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        } else if (data is Map && data['data'] != null) {
          return List<Map<String, dynamic>>.from(data['data']);
        } else if (data is Map && data['topics'] != null) {
          return List<Map<String, dynamic>>.from(data['topics']);
        }
        return [];
      } else {
        print('API Error: ${response.statusCode} - ${response.body}');
        return _getMockUserTopics();
      }
    } catch (e) {
      print('Network Error (User Topics): $e');
      return _getMockUserTopics();
    }
  }

  // Yeni blog oluştur
  static Future<bool> createBlog(Map<String, dynamic> blogData) async {
    try {
      print('Creating blog: $blogData');
      final response = await http.post(
        Uri.parse('$baseUrl/blogs'),
        headers: headers,
        body: json.encode(blogData),
      );
      
      print('Create Blog Response: ${response.statusCode}');
      print('Response Body: ${response.body}');
      
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Create Blog Error: $e');
      return false;
    }
  }

  // Yeni konu oluştur
  static Future<bool> createTopic(Map<String, dynamic> topicData) async {
    try {
      print('Creating topic: $topicData');
      final response = await http.post(
        Uri.parse('$baseUrl/topics'),
        headers: headers,
        body: json.encode(topicData),
      );
      
      print('Create Topic Response: ${response.statusCode}');
      print('Response Body: ${response.body}');
      
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Create Topic Error: $e');
      return false;
    }
  }

  // Forum kategorilerini getir
  static Future<List<Map<String, dynamic>>> getForumCategories() async {
    try {
      print('Fetching forum categories from: $baseUrl/forum/categories');
      final response = await http.get(
        Uri.parse('$baseUrl/forum/categories'),
        headers: headers,
      );
      
      print('Forum Categories Response: ${response.statusCode}');
      print('Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        } else if (data is Map && data['data'] != null) {
          return List<Map<String, dynamic>>.from(data['data']);
        } else if (data is Map && data['categories'] != null) {
          return List<Map<String, dynamic>>.from(data['categories']);
        }
        return [];
      } else {
        print('API Error: ${response.statusCode} - ${response.body}');
        return _getMockForumCategories();
      }
    } catch (e) {
      print('Network Error (Forum Categories): $e');
      return _getMockForumCategories();
    }
  }

  // Forum istatistiklerini getir
  static Future<Map<String, dynamic>> getForumStats() async {
    try {
      print('Fetching forum stats from: $baseUrl/forum/stats');
      final response = await http.get(
        Uri.parse('$baseUrl/forum/stats'),
        headers: headers,
      );
      
      print('Forum Stats Response: ${response.statusCode}');
      print('Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        print('API Error: ${response.statusCode} - ${response.body}');
        return {
          'success': true,
          'data': _getMockForumStats(),
        };
      }
    } catch (e) {
      print('Network Error (Forum Stats): $e');
      return {
        'success': true,
        'data': _getMockForumStats(),
      };
    }
  }
  
  // Mock data methods (API çalışmadığında kullanılacak)
  static List<Map<String, dynamic>> _getMockPopularTopics() {
    return [
      {
        'id': '1',
        'title': 'Flutter vs React Native',
        'author': 'Ahmet Yılmaz',
        'views': 2100,
        'replies': 45,
        'icon': 'compare_arrows',
        'isHot': true,
      },
      {
        'id': '2',
        'title': 'Dart 3.0 Yenilikleri',
        'author': 'Ayşe Kaya',
        'views': 1800,
        'replies': 32,
        'icon': 'new_releases',
        'isHot': false,
      },
      {
        'id': '3',
        'title': 'Mobile App Security',
        'author': 'Mehmet Öz',
        'views': 1500,
        'replies': 28,
        'icon': 'security',
        'isHot': true,
      },
    ];
  }
  
  static List<Map<String, dynamic>> _getMockBlogs() {
    return [
      {
        'id': '1',
        'title': 'Flutter Performans İpuçları',
        'date': '2025-07-09',
        'views': 1200,
        'icon': 'speed',
        'author': 'Ahmet Dev',
        'content': 'Flutter uygulamalarında performansı artırmak için önemli ipuçları...',
        'status': 'published',
        'category': 'Flutter',
        'comments': [
          {'id': '1', 'author': 'User1', 'content': 'Harika makale!'},
          {'id': '2', 'author': 'User2', 'content': 'Çok faydalı bilgiler.'}
        ],
      },
      {
        'id': '2',
        'title': 'Dart Null Safety Rehberi',
        'date': '2025-07-08',
        'views': 890,
        'icon': 'shield',
        'author': 'Ayşe Coder',
        'content': 'Dart 3.0 ile gelen null safety özelliklerini detaylı inceliyoruz...',
        'status': 'published',
        'category': 'Dart',
        'comments': [
          {'id': '3', 'author': 'User3', 'content': 'Null safety gerçekten harika!'}
        ],
      },
      {
        'id': '3',
        'title': 'State Management Guide',
        'date': '2025-07-07',
        'views': 1500,
        'icon': 'psychology',
        'author': 'Mehmet Flutter',
        'content': 'Flutter\'da state management yaklaşımlarını karşılaştırıyoruz...',
        'status': 'published',
        'category': 'State Management',
        'comments': [
          {'id': '4', 'author': 'User4', 'content': 'Provider vs Bloc karşılaştırması harika!'},
          {'id': '5', 'author': 'User5', 'content': 'Riverpod da eklenebilir.'},
          {'id': '6', 'author': 'User6', 'content': 'Çok net anlatım.'}
        ],
      },
    ];
  }
  
  static List<Map<String, dynamic>> _getMockUserTopics() {
    return [
      {
        'id': '1',
        'title': 'Flutter State Management Tartışması',
        'date': '2025-07-09',
        'replies': 24,
        'icon': 'psychology',
        'isActive': true,
      },
      {
        'id': '2',
        'title': 'Dart Null Safety Deneyimleri',
        'date': '2025-07-08',
        'replies': 18,
        'icon': 'shield',
        'isActive': false,
      },
      {
        'id': '3',
        'title': 'Firebase Authentication Sorunları',
        'date': '2025-07-07',
        'replies': 12,
        'icon': 'security',
        'isActive': true,
      },
    ];
  }
  
  static Map<String, dynamic> _getMockForumStats() {
    return {
      'totalTopics': 1247,
      'totalPosts': 8932,
      'totalMembers': 456,
      'onlineMembers': 23,
      'todayTopics': 15,
      'todayPosts': 89,
    };
  }
  
  static List<Map<String, dynamic>> _getMockForumCategories() {
    return [
      {
        '_id': '1',
        'name': 'Genel',
        'description': 'Genel tartışmalar',
        'topicCount': 45,
      },
      {
        '_id': '2',
        'name': 'Flutter',
        'description': 'Flutter framework konuları',
        'topicCount': 32,
      },
      {
        '_id': '3',
        'name': 'Dart',
        'description': 'Dart programlama dili',
        'topicCount': 28,
      },
      {
        '_id': '4',
        'name': 'Mobile',
        'description': 'Mobil uygulama geliştirme',
        'topicCount': 38,
      },
      {
        '_id': '5',
        'name': 'Web',
        'description': 'Web geliştirme konuları',
        'topicCount': 25,
      },
      {
        '_id': '6',
        'name': 'Backend',
        'description': 'Backend ve API geliştirme',
        'topicCount': 19,
      },
      {
        '_id': '7',
        'name': 'UI/UX',
        'description': 'Kullanıcı arayüzü ve deneyimi',
        'topicCount': 22,
      },
      {
        '_id': '8',
        'name': 'Testing',
        'description': 'Test yazımı ve QA',
        'topicCount': 15,
      },
    ];
  }
}
