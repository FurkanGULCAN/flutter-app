import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../services/user_storage_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ForumService {
  static String get baseUrl {
    return kIsWeb ? 'http://localhost:5000/api' : 'http://10.0.2.2:5000/api'; // Platform kontrolü
  }

  // Forum kategorilerini getir (Backend uyumlu)
  Future<Map<String, dynamic>> getCategories() async {
    try {
      final response = await http.get(
        Uri.parse('${ForumService.baseUrl}/forum/categories'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'message': 'Kategoriler alınamadı'};
      }
    } catch (e) {
      print('getCategories error: $e');
      return {'success': false, 'message': 'Bağlantı hatası: $e'};
    }
  }
  
  // Kategoriye göre konuları getir
  Future<Map<String, dynamic>> getTopicsByCategory(String categoryId) async {
    try {
      print('ForumService - getTopicsByCategory çağrıldı: categoryId=$categoryId');
      print('ForumService - URL: ${ForumService.baseUrl}/forum/categories/$categoryId/topics');
      
      final response = await http.get(
        Uri.parse('${ForumService.baseUrl}/forum/categories/$categoryId/topics'),
        headers: {'Content-Type': 'application/json'},
      );
      
      print('ForumService - getTopicsByCategory Response Status: ${response.statusCode}');
      print('ForumService - getTopicsByCategory Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'message': 'Konular alınamadı'};
      }
    } catch (e) {
      print('getTopicsByCategory error: $e');
      return {'success': false, 'message': 'Bağlantı hatası: $e'};
    }
  }
  
  // Konu detayını getir
  Future<Map<String, dynamic>> getTopicById(String topicId) async {
    try {
      final response = await http.get(
        Uri.parse('${ForumService.baseUrl}/forum/topics/$topicId'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'message': 'Konu bulunamadı'};
      }
    } catch (e) {
      print('getTopicById error: $e');
      return {'success': false, 'message': 'Bağlantı hatası: $e'};
    }
  }
  
  // Konuya ait postları getir
  Future<Map<String, dynamic>> getTopicPosts(String topicId) async {
    try {
      final url = '${ForumService.baseUrl}/forum/topics/$topicId/posts';
      print('ForumService - getTopicPosts URL: $url');
      print('ForumService - topicId: $topicId');
      
      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );
      
      print('ForumService - getTopicPosts Response Status: ${response.statusCode}');
      print('ForumService - getTopicPosts Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'message': 'Postlar alınamadı'};
      }
    } catch (e) {
      print('getTopicPosts error: $e');
      return {'success': false, 'message': 'Bağlantı hatası: $e'};
    }
  }
  
  // Post oluştur
  Future<Map<String, dynamic>> createPost({
    required String topicId,
    required String content,
    String? parentPost,
    String? quotedPost,
  }) async {
    try {
      print('ForumService - createPost çağrıldı');
      print('topicId: $topicId, content: $content, parentPost: $parentPost');
      
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        print('ForumService - Token bulunamadı');
        return {
          'success': false,
          'message': 'Giriş yapmalısınız',
        };
      }
      
      final postData = {
        'topicId': topicId,
        'content': content,
        'parentPost': parentPost,
        'quotedPost': quotedPost,
      };
      
      print('ForumService - Post data: $postData');
      print('ForumService - URL: ${ForumService.baseUrl}/forum/posts');
      
      final response = await http.post(
        Uri.parse('${ForumService.baseUrl}/forum/posts'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(postData),
      );
      
      print('ForumService - createPost Response Status: ${response.statusCode}');
      print('ForumService - createPost Response Body: ${response.body}');
      
      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Post oluşturulamadı',
        };
      }
    } catch (e) {
      print('createPost Error: $e');
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }
  
  // Reply için emoji güncelleme fonksiyonu
  Future<void> updateReplyEmoji(String replyId, String emojiValue) async {
    final url = Uri.parse('${ForumService.baseUrl}/forum/replies/$replyId/emoji');
    await http.patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'emoji': emojiValue}),
    );
  }

  // Konu sil (Backend uyumlu)
  Future<Map<String, dynamic>> deleteTopic(String topicId) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Giriş yapmalısınız',
        };
      }
      final response = await http.delete(
        Uri.parse('${ForumService.baseUrl}/forum/topics/$topicId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {'success': true, 'message': data['message'] ?? 'Konu silindi'};
      } else {
        final errorData = json.decode(response.body);
        return {'success': false, 'message': errorData['message'] ?? 'Konu silinemedi'};
      }
    } catch (e) {
      print('deleteTopic error: $e');
      return {'success': false, 'message': 'Bağlantı hatası: $e'};
    }
  }

  // Kullanıcıya ait postları getir
  Future<Map<String, dynamic>> getUserPosts(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('${ForumService.baseUrl}/forum/users/$userId/posts'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'message': 'Kullanıcı postları alınamadı'};
      }
    } catch (e) {
      print('getUserPosts error: $e');
      return {'success': false, 'message': 'Bağlantı hatası: $e'};
    }
  }

  // Popüler konuları getir
  Future<Map<String, dynamic>> getPopularTopics() async {
    try {
      print('Trying to get popular topics...');
      
      // Önce kategorileri al ve her kategoriden konuları çek
        final categoriesResponse = await getCategories();
      if (categoriesResponse['success'] == true && categoriesResponse['data'] != null) {
        List<dynamic> allTopics = [];
        
        final categories = categoriesResponse['data'] as List;
        print('Found ${categories.length} categories');
        
        // Her kategoriden konuları al
        for (var category in categories) {
          try {
              final topicsResponse = await getTopicsByCategory(category['_id']);
            if (topicsResponse['success'] == true && topicsResponse['data'] != null) {
              final topics = topicsResponse['data'] as List;
              allTopics.addAll(topics);
              print('Added ${topics.length} topics from category ${category['name']}');
            }
          } catch (e) {
            print('Error getting topics for category ${category['_id']}: $e');
          }
        }
        
        // Konuları views sayısına göre sırala
        allTopics.sort((a, b) {
          int aViews = (a['views'] ?? 0) is String ? int.tryParse(a['views']) ?? 0 : (a['views'] ?? 0) as int;
          int bViews = (b['views'] ?? 0) is String ? int.tryParse(b['views']) ?? 0 : (b['views'] ?? 0) as int;
          return bViews.compareTo(aViews);
        });
        
        print('Total topics collected: ${allTopics.length}');
        return {
          'success': true,
          'data': allTopics,
        };
      } else {
        print('Could not get categories, falling back to mock data');
        return {
          'success': true,
          'data': _getMockPopularTopics(),
        };
      }
    } catch (e) {
      print('getPopularTopics Error: $e');
      // Hata durumunda mock data kullan
      return {
        'success': true,
        'data': _getMockPopularTopics(),
      };
    }
  }

  // Quizleri getir
  Future<List<dynamic>?> getAllQuizzes() async {
    try {
      final response = await http.get(Uri.parse('${ForumService.baseUrl}/quizzes'));
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return null;
      }
    } catch (e) {
      print('getAllQuizzes error: $e');
      return null;
    }
  }

  // Quiz cevabını kontrol et
  Future<Map<String, dynamic>> checkQuizAnswer(String quizId, dynamic answer) async {
    try {
      final response = await http.post(
        Uri.parse('${ForumService.baseUrl}/quizzes/$quizId/answer'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'answer': answer}),
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return {'correct': false, 'explanation': 'Cevap kontrol edilemedi'};
      }
    } catch (e) {
      print('checkQuizAnswer error: $e');
      return {'correct': false, 'explanation': 'Bağlantı hatası'};
    }
  }

  // Reply için emoji güncelleme fonksiyonu (tek tanım kaldı)

  // Forum istatistiklerini getir
  Future<Map<String, dynamic>> getForumStats() async {
    try {
      final response = await http.get(
        Uri.parse('${ForumService.baseUrl}/forum/stats'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      print('getForumStats Response Status: ${response.statusCode}');
      print('getForumStats Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        print('API hatası, mock istatistikler kullanılıyor');
        return await getMockForumStats();
      }
    } catch (e) {
      print('getForumStats Error: $e, mock istatistikler kullanılıyor');
      return await getMockForumStats();
    }
  }


  // Konu oluştur
  Future<Map<String, dynamic>> createTopic(Map<String, dynamic> forumData) async {
    try {
      print('ForumService - createTopic çağrıldı: $forumData');
      
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        print('ForumService - Token bulunamadı');
        return {
          'success': false,
          'message': 'Giriş yapmalısınız',
        };
      }
      
      print('ForumService - Token alındı: ${token.substring(0, 20)}...');
      print('ForumService - URL: ${ForumService.baseUrl}/forum/topics');
      
      final response = await http.post(
        Uri.parse('${ForumService.baseUrl}/forum/topics'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(forumData),
      );
      
      print('ForumService - createTopic Response Status: ${response.statusCode}');
      print('ForumService - createTopic Response Body: ${response.body}');
      
      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Konu oluşturulamadı',
        };
      }
    } catch (e) {
      print('createTopic Error: $e');
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }

  // Admin - Kategori oluştur
  Future<Map<String, dynamic>> createCategory({
    required String name,
    required String description,
    String? color,
    String? icon,
    int? order,
    bool? isActive,
  }) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Giriş yapmalısınız',
        };
      }

      final response = await http.post(
        Uri.parse('${ForumService.baseUrl}/forum/admin/categories'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'name': name,
          'description': description,
          'color': color ?? '#3498db',
          'icon': icon ?? 'forum',
          'order': order ?? 0,
          'isActive': isActive ?? true,
        }),
      );

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Kategori oluşturulamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }

  // Admin - Kategori güncelle
  Future<Map<String, dynamic>> updateCategory(String categoryId, Map<String, dynamic> updates) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Giriş yapmalısınız',
        };
      }

      final response = await http.put(
        Uri.parse('${ForumService.baseUrl}/forum/admin/categories/$categoryId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(updates),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Kategori güncellenemedi',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }

  // Admin - Kategori sil
  Future<Map<String, dynamic>> deleteCategory(String categoryId) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Giriş yapmalısınız',
        };
      }

      final response = await http.delete(
        Uri.parse('${ForumService.baseUrl}/forum/admin/categories/$categoryId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Kategori silindi',
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Kategori silinemedi',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }

  // Admin - Kategori istatistikleri
  Future<Map<String, dynamic>> getCategoryStats() async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Giriş yapmalısınız',
        };
      }

      final response = await http.get(
        Uri.parse('${ForumService.baseUrl}/forum/admin/categories/stats'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        return {
          'success': false,
          'message': 'Kategori istatistikleri alınamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }


  // Tüm konuları getir
  Future<Map<String, dynamic>> getAllTopics() async {
    try {
      final response = await http.get(
        Uri.parse('${ForumService.baseUrl}/forum/topics'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      print('getAllTopics Response Status: ${response.statusCode}');
      print('getAllTopics Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // Data'yı views veya reply count'a göre sırala
        if (data is List) {
          data.sort((a, b) {
            int aViews = (a['views'] ?? 0) as int;
            int bViews = (b['views'] ?? 0) as int;
            return bViews.compareTo(aViews);
          });
        }
        return {
          'success': true,
          'data': data,
        };
      } else {
        // Backend'den veri alınamazsa mock data kullan
        print('Backend\'den konular alınamadı, mock data kullanılıyor');
        return {
          'success': true,
          'data': _getMockPopularTopics(),
        };
      }
    } catch (e) {
      print('getAllTopics Error: $e');
      // Hata durumunda mock data kullan
      return {
        'success': true,
        'data': _getMockPopularTopics(),
      };
    }
  }

  // Mock popüler konular
  List<Map<String, dynamic>> _getMockPopularTopics() {
    return [
      {
        '_id': 'popular_topic_1',
        'title': 'Flutter vs React Native 2025',
        'content': 'Hangi framework daha iyi performans gösteriyor?',
        'category': 'Mobile Development',
        'author': {
          '_id': 'author1',
          'name': 'Ahmet Yılmaz',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 2)).toIso8601String(),
        'views': 2100,
        'repliesCount': 45,
        'isHot': true,
      },
      {
        '_id': 'popular_topic_2',
        'title': 'Dart 3.0 Null Safety Best Practices',
        'content': 'Dart 3.0 ile gelen yenilikler ve en iyi uygulamalar',
        'category': 'Programming',
        'author': {
          '_id': 'author2',
          'name': 'Ayşe Kaya',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 3)).toIso8601String(),
        'views': 1800,
        'repliesCount': 32,
        'isHot': false,
      },
      {
        '_id': 'popular_topic_3',
        'title': 'Mobile App Security 2025',
        'content': 'Mobil uygulama güvenliği için dikkat edilmesi gerekenler',
        'category': 'Security',
        'author': {
          '_id': 'author3',
          'name': 'Mehmet Öz',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 1)).toIso8601String(),
        'views': 1500,
        'repliesCount': 28,
        'isHot': true,
      },
      {
        '_id': 'popular_topic_4',
        'title': 'State Management Karşılaştırması',
        'content': 'Provider vs Bloc vs Riverpod hangisi daha iyi?',
        'category': 'Architecture',
        'author': {
          '_id': 'author4',
          'name': 'Fatma Demir',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 4)).toIso8601String(),
        'views': 1200,
        'repliesCount': 38,
        'isHot': false,
      },
      {
        '_id': 'popular_topic_5',
        'title': 'Firebase ile Real-time Apps',
        'content': 'Firebase kullanarak gerçek zamanlı uygulamalar geliştirme',
        'category': 'Backend',
        'author': {
          '_id': 'author5',
          'name': 'Ali Vural',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 6)).toIso8601String(),
        'views': 980,
        'repliesCount': 22,
        'isHot': false,
      },
    ];
  }

  // Post'a tepki ekle
  Future<Map<String, dynamic>> addReaction(String postId, String reactionType) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Giriş yapmalısınız',
        };
      }
      final response = await http.post(
        Uri.parse('${ForumService.baseUrl}/forum/posts/$postId/reaction'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'type': reactionType,
        }),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Tepki eklenemedi',
        };
      }
    } catch (e) {
      print('addReaction Error: $e');
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }

  // Post sil
  Future<Map<String, dynamic>> deletePost(String postId) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Giriş yapmalısınız',
        };
      }
      final response = await http.delete(
        Uri.parse('${ForumService.baseUrl}/forum/posts/$postId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Post silinemedi',
        };
      }
    } catch (e) {
      print('deletePost Error: $e');
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }

  // Mock kullanıcı forum yazıları
  List<Map<String, dynamic>> _getMockUserPosts(String userId) {
    // Demo amaçlı kullanıcıya ait 5 forum yazısı döndür
    return [
      {
        '_id': 'user_post_1',
        'title': 'Flutter ile çoklu platform geliştirme deneyimim',
        'content': 'Flutter kullanarak hem iOS hem de Android için uygulama geliştirme deneyimlerimi paylaşmak istiyorum.',
        'category': 'Mobile Development',
        'author': {
          '_id': userId,
          'name': 'Kullanıcı',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 5)).toIso8601String(),
        'replies': 8,
        'views': 124,
      },
      {
        '_id': 'user_post_2',
        'title': 'Dart programlama dili hakkında sorularım',
        'content': 'Dart diline yeni başladım, null safety konusunda kafam karıştı.',
        'category': 'Programming',
        'author': {
          '_id': userId,
          'name': 'Kullanıcı',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 10)).toIso8601String(),
        'replies': 12,
        'views': 89,
      },
      {
        '_id': 'user_post_3',
        'title': 'Firebase Authentication entegrasyonu',
        'content': 'Firebase Authentication\'ı Flutter projesine entegre ederken karşılaştığım problemler.',
        'category': 'Backend',
        'author': {
          '_id': userId,
          'name': 'Kullanıcı',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 15)).toIso8601String(),
        'replies': 6,
        'views': 67,
      },
      {
        '_id': 'user_post_4',
        'title': 'UI/UX tasarım önerileri',
        'content': 'Mobil uygulama tasarımında dikkat edilmesi gereken noktalar nelerdir?',
        'category': 'Design',
        'author': {
          '_id': userId,
          'name': 'Kullanıcı',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 20)).toIso8601String(),
        'replies': 15,
        'views': 203,
      },
      {
        '_id': 'user_post_5',
        'title': 'State management karşılaştırması',
        'content': 'Provider, Bloc, Riverpod arasında hangisini tercih etmeliyim?',
        'category': 'Architecture',
        'author': {
          '_id': userId,
          'name': 'Kullanıcı',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 25)).toIso8601String(),
        'replies': 18,
        'views': 156,
      },
    ];
  }

  // Mock forum istatistikleri (API çalışmadığında kullanılacak)
  Future<Map<String, dynamic>> getMockForumStats() async {
    await Future.delayed(Duration(milliseconds: 300)); // Gerçek API gibi gecikme
    
    return {
      'success': true,
      'data': {
        'totalTopics': 1247,
        'totalPosts': 8932,
        'totalMembers': 456,
        'onlineMembers': 23,
        'todayTopics': 15,
        'todayPosts': 89,
      },
    };
  }

  // Mock kategoriler (API çalışmadığında kullanılacak)
  Future<Map<String, dynamic>> getMockCategories() async {
    await Future.delayed(Duration(milliseconds: 500)); // Gerçek API gibi gecikme
    
    return {
      'success': true,
      'data': [
        {'_id': '1', 'name': 'Genel', 'description': 'Genel konular', 'topicCount': 45},
        {'_id': '2', 'name': 'Flutter', 'description': 'Flutter framework konuları', 'topicCount': 32},
        {'_id': '3', 'name': 'Dart', 'description': 'Dart programlama dili', 'topicCount': 28},
        {'_id': '4', 'name': 'Mobile', 'description': 'Mobil uygulama geliştirme', 'topicCount': 38},
        {'_id': '5', 'name': 'Web', 'description': 'Web geliştirme konuları', 'topicCount': 25},
        {'_id': '6', 'name': 'Backend', 'description': 'Backend ve API geliştirme', 'topicCount': 19},
        {'_id': '7', 'name': 'UI/UX', 'description': 'Kullanıcı arayüzü ve deneyimi', 'topicCount': 22},
        {'_id': '8', 'name': 'Testing', 'description': 'Test yazımı ve QA', 'topicCount': 15},
        {'_id': '9', 'name': 'DevOps', 'description': 'CI/CD ve dağıtım', 'topicCount': 12},
        {'_id': '10', 'name': 'AI/ML', 'description': 'Yapay zeka ve makine öğrenmesi', 'topicCount': 8},
      ],
    };
  }
}
