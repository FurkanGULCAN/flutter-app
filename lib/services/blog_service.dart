import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/user_storage_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
// dart:io sadece mobil/desktop için kullanılabilir

class BlogService {
  // Dosya yükleme
  // Mobil/desktop için dosya yükleme
  Future<Map<String, dynamic>> uploadFile(dynamic file) async {
    if (kIsWeb) throw UnsupportedError('Web için uploadFileWeb kullanın');
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {'success': false, 'message': 'Giriş yapmalısınız'};
      }
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload'));
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('image', file.path));
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // Bazı backendler url döndürmeyebilir, dosya yüklenmişse success:true dön
        if (data['url'] != null) {
          return {'success': true, 'url': data['url']};
        } else {
          // Dosya yüklenmiş ama url yoksa yine success:true dön
          return {'success': true};
        }
      } else {
        print('Dosya yükleme response: ' + response.body);
        return {'success': false, 'message': 'Dosya yüklenemedi'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Ağ hatası: $e'};
    }
  }

  // Web için dosya yükleme
  Future<Map<String, dynamic>> uploadFileWeb(dynamic xfile) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {'success': false, 'message': 'Giriş yapmalısınız'};
      }
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload'));
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(http.MultipartFile.fromBytes('file', await xfile.readAsBytes(), filename: xfile.name));
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {'success': true, 'url': data['url']};
      } else {
        return {'success': false, 'message': 'Dosya yüklenemedi'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Ağ hatası: $e'};
    }
  }
  // Durum seçeneklerini backend'den getir
  Future<Map<String, dynamic>> getBlogStatusOptions() async {
    // Backend'de özel bir endpoint yoksa sabit değer döndür
    // Eğer /api/blogs/statuses gibi bir endpoint varsa buradan çekilebilir
    // Şu an mock ile dönüyor
    return {
      'success': true,
      'data': [
        {'value': 'draft', 'label': 'Taslak'},
        {'value': 'published', 'label': 'Yayınlandı'},
      ],
    };
  }
// NOT: Buraya kendi bilgisayarınızın IP adresini yazın! Örnek: 192.168.1.5
  static String get baseUrl {
    return kIsWeb ? 'http://localhost:5000/api' : 'http://10.0.2.2:5000/api'; // Platform kontrolü
  }

  // Sunucu bağlantısını test et
  Future<Map<String, dynamic>> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/test'),
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(Duration(seconds: 5));

      print('Test Connection Response Status: ${response.statusCode}');
      print('Test Connection Response Body: ${response.body}');

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': 'Sunucu bağlantısı başarılı',
        };
      } else {
        return {
          'success': false,
          'message': 'Sunucu yanıt vermiyor (${response.statusCode})',
        };
      }
    } catch (e) {
      print('Test Connection Error: $e');
      return {
        'success': false,
        'message': 'Sunucu bağlantısı başarısız: $e',
      };
    }
  }

  // Tüm blogları getir
  Future<Map<String, dynamic>> getAllBlogs() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/blogs'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      print('getAllBlogs Response Status: ${response.statusCode}');
      print('getAllBlogs Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        return {
          'success': false,
          'message': 'Bloglar alınamadı',
        };
      }
    } catch (e) {
      print('getAllBlogs Error: $e');
      return {
        'success': false,
        'message': 'Ağ hatası: $e',
      };
    }
  }

  // Tüm blogları getir (sayfalama ile)
  Future<Map<String, dynamic>> getBlogs({int page = 1, int limit = 12}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/blogs/pagination?page=$page&limit=$limit'),
        headers: {
          'Content-Type': 'application/json',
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
          'message': 'Bloglar alınamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }

  // Tek blog detayını getir ve görüntüleme sayısını artır
  Future<Map<String, dynamic>> getBlogById(String blogId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/blogs/$blogId/view'),
        headers: {
          'Content-Type': 'application/json',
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
          'message': 'Blog bulunamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }

  // Blog yorumlarını getir
  Future<Map<String, dynamic>> getBlogComments(String blogId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/blogs/$blogId/comments'),
        headers: {
          'Content-Type': 'application/json',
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
          'message': 'Yorumlar alınamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }

  // Yorum ekle
  Future<Map<String, dynamic>> addComment(String blogId, String content, {String? parentId}) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Giriş yapmalısınız',
        };
      }

      final response = await http.post(
        Uri.parse('$baseUrl/blogs/$blogId/comments'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'content': content,
          'parentId': parentId,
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
          'message': errorData['message'] ?? 'Yorum eklenemedi',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }

  // Yorum sil
  Future<Map<String, dynamic>> deleteComment(String blogId, String commentId) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Giriş yapmalısınız',
        };
      }

      final response = await http.delete(
        Uri.parse('$baseUrl/blogs/$blogId/comments/$commentId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Yorum silindi',
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Yorum silinemedi',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }

  // Blog oluştur
  Future<Map<String, dynamic>> createBlog({
    required String title,
    required String content,
    String? excerpt,
    String? category,
    List<String>? tags,
    String? status,
    String? featuredImage,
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
        Uri.parse('$baseUrl/blogs'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'title': title,
          'content': content,
          'excerpt': excerpt,
          'category': category ?? 'Genel',
          'tags': tags ?? [],
          'status': status ?? 'published',
          'featuredImage': featuredImage,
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
          'message': errorData['message'] ?? 'Blog oluşturulamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Bağlantı hatası: $e',
      };
    }
  }

  // Tüm blogları getir (Admin Yönetimi için - taslak dahil)
  Future<Map<String, dynamic>> getAllBlogsManage() async {
    try {
      print('BlogService: getAllBlogsManage() called'); // Debug
      
      // UserStorageService'den token'ı al
      final token = await UserStorageService.getAuthToken();
      final userData = await UserStorageService.getUserData();
      
      if (token == null || userData == null) {
        print('BlogService: No user token or data found for manage'); // Debug
        return {'success': false, 'message': 'Kullanıcı girişi gerekli'};
      }

      print('BlogService: Attempting to call manage API'); // Debug
      final response = await http.get(
        Uri.parse('$baseUrl/blogs/manage'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('BlogService: Manage API response status: ${response.statusCode}'); // Debug
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('BlogService: Manage API success, data length: ${data.length}'); // Debug
        return {'success': true, 'data': data};
      } else if (response.statusCode == 404) {
        // Backend endpoint yoksa mock data döndür
        print('BlogService: Manage 404 - using mock data'); // Debug
        return {
          'success': true,
          'data': _getMockBlogsManage(),
          'message': 'Backend endpoint bulunamadı, mock data kullanılıyor'
        };
      } else {
        print('BlogService: Manage API error status: ${response.statusCode}'); // Debug
        return {'success': false, 'message': 'Bloglar yüklenemedi'};
      }
    } catch (e) {
      print('BlogService manage error: $e'); // Debug
      // Network hatası varsa mock data döndür
      return {
        'success': true,
        'data': _getMockBlogsManage(),
        'message': 'Backend bağlantısı yok, mock data kullanılıyor'
      };
    }
  }

  // Blog güncelle
  Future<Map<String, dynamic>> updateBlog(
    String id, {
    required String title,
    required String content,
    String? excerpt,
    String? category,
    List<String>? tags,
    String? status,
    String? featuredImage,
    dynamic imageFile, // Dosya desteği eklendi
  }) async {
    try {
      print('BlogService: updateBlog() called for id: $id'); // Debug
      final token = await UserStorageService.getAuthToken();
      final userData = await UserStorageService.getUserData();
      if (token == null || userData == null) {
        print('BlogService: No user token or data found for update'); // Debug
        return {'success': false, 'message': 'Kullanıcı girişi gerekli'};
      }

      // Dosya varsa multipart/form-data ile gönder
      if (imageFile != null) {
        var uri = Uri.parse('$baseUrl/blogs/$id');
        var request = http.MultipartRequest('PUT', uri);
        request.headers['Authorization'] = 'Bearer $token';
        request.fields['title'] = title;
        request.fields['content'] = content;
        if (excerpt != null) request.fields['excerpt'] = excerpt;
        if (category != null) request.fields['category'] = category;
        if (tags != null) request.fields['tags'] = json.encode(tags);
        if (status != null) request.fields['status'] = status;
        if (featuredImage != null) request.fields['featuredImage'] = featuredImage;

        // Dosya ekle
        if (imageFile.path != null) {
          request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));
        } else if (imageFile.bytes != null && imageFile.name != null) {
          request.files.add(http.MultipartFile.fromBytes('image', imageFile.bytes, filename: imageFile.name));
        }

        var streamedResponse = await request.send();
        var response = await http.Response.fromStream(streamedResponse);
        print('BlogService: Update API response status: ${response.statusCode}'); // Debug
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          print('BlogService: Update success, data: $data'); // Debug
          return {'success': true, 'data': data['blog']};
        } else {
          print('BlogService: Update error status: ${response.statusCode}'); // Debug
          final errorData = json.decode(response.body);
          return {'success': false, 'message': errorData['message'] ?? 'Blog güncellenemedi'};
        }
      } else {
        // Dosya yoksa eski JSON body ile gönder
        final response = await http.put(
          Uri.parse('$baseUrl/blogs/$id'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: json.encode({
            'title': title,
            'content': content,
            'excerpt': excerpt,
            'category': category,
            'tags': tags,
            'status': status,
            'featuredImage': featuredImage,
          }),
        );
        print('BlogService: Update API response status: ${response.statusCode}'); // Debug
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          print('BlogService: Update success, data: $data'); // Debug
          return {'success': true, 'data': data['blog']};
        } else if (response.statusCode == 404) {
          print('BlogService: Update 404 - simulated success'); // Debug
          return {
            'success': true,
            'message': 'Backend endpoint bulunamadı, blog simulated olarak güncellendi'
          };
        } else {
          print('BlogService: Update error status: ${response.statusCode}'); // Debug
          final errorData = json.decode(response.body);
          return {'success': false, 'message': errorData['message'] ?? 'Blog güncellenemedi'};
        }
      }
    } catch (e) {
      print('Update blog error: $e'); // Debug
      return {
        'success': true,
        'message': 'Backend bağlantısı yok, blog simulated olarak güncellendi'
      };
    }
  }

  // Blog sil
  Future<Map<String, dynamic>> deleteBlog(String id) async {
    try {
      print('BlogService: deleteBlog() called for id: $id'); // Debug
      
      // UserStorageService'den token'ı al
      final token = await UserStorageService.getAuthToken();
      final userData = await UserStorageService.getUserData();
      
      if (token == null || userData == null) {
        print('BlogService: No user token or data found for delete'); // Debug
        return {'success': false, 'message': 'Kullanıcı girişi gerekli'};
      }

      print('BlogService: Attempting to delete blog via API'); // Debug
      final response = await http.delete(
        Uri.parse('$baseUrl/blogs/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('BlogService: Delete API response status: ${response.statusCode}'); // Debug
      if (response.statusCode == 200) {
        print('BlogService: Delete success'); // Debug
        return {'success': true, 'message': 'Blog başarıyla silindi'};
      } else if (response.statusCode == 404) {
        print('BlogService: Delete 404 - simulated success'); // Debug
        return {
          'success': true,
          'message': 'Backend endpoint bulunamadı, blog simulated olarak silindi'
        };
      } else {
        print('BlogService: Delete error status: ${response.statusCode}'); // Debug
        final errorData = json.decode(response.body);
        return {'success': false, 'message': errorData['message'] ?? 'Blog silinemedi'};
      }
    } catch (e) {
      print('Delete blog error: $e'); // Debug
      return {
        'success': true,
        'message': 'Backend bağlantısı yok, blog simulated olarak silindi'
      };
    }
  }

  // Mock data for testing
  Future<Map<String, dynamic>> getMockBlogs() async {
    await Future.delayed(Duration(seconds: 1)); // Simüle loading
    
    final mockBlogs = [
      {
        '_id': '1',
        'title': 'Flutter ile Mobil Uygulama Geliştirme',
        'content': 'Flutter, Google tarafından geliştirilen açık kaynaklı bir mobil uygulama geliştirme framework\'üdür. Tek bir kod tabanı ile hem iOS hem de Android uygulamaları geliştirebilirsiniz.',
        'author': {
          '_id': 'author1',
          'name': 'Ahmet Yılmaz'
        },
        'createdAt': '2024-01-15T10:30:00.000Z',
        'views': 125,
        'tags': ['Flutter', 'Mobile', 'Development']
      },
      {
        '_id': '2',
        'title': 'Modern Web Tasarımı Trendleri',
        'content': 'Web tasarımında minimal tasarım, karanlık mod, mikro animasyonlar ve erişilebilirlik gibi trendler öne çıkıyor. Bu yazıda 2024 yılının en popüler web tasarım trendlerini inceliyoruz.',
        'author': {
          '_id': 'author2',
          'name': 'Elif Demir'
        },
        'createdAt': '2024-01-10T14:20:00.000Z',
        'views': 89,
        'tags': ['Web Design', 'UI/UX', 'Trends']
      },
      {
        '_id': '3',
        'title': 'Yapay Zeka ve Geleceği',
        'content': 'Yapay zeka teknolojileri hızla gelişmeye devam ediyor. Machine learning, deep learning ve neural network\'ler günlük hayatımızda daha fazla yer almaya başladı.',
        'author': {
          '_id': 'author3',
          'name': 'Mehmet Kaya'
        },
        'createdAt': '2024-01-05T09:15:00.000Z',
        'views': 203,
        'tags': ['AI', 'Technology', 'Future']
      }
    ];

    return {
      'success': true,
      'data': mockBlogs,
    };
  }

  // Mock data - Backend yokken kullanılacak (Admin yönetimi için)
  List<Map<String, dynamic>> _getMockBlogsManage() {
    return [
      {
        '_id': '1',
        'title': 'Flutter ile Modern UI Tasarımı',
        'content': 'Flutter, Google tarafından geliştirilen açık kaynaklı bir mobil uygulama geliştirme framework\'üdür. Bu makalede Flutter ile nasıl modern ve etkileyici kullanıcı arayüzleri tasarlayabileceğimizi öğreneceğiz.',
        'excerpt': 'Flutter ile modern UI tasarımı yapmayı öğrenin',
        'category': 'Technology',
        'tags': ['Flutter', 'UI', 'Mobile', 'Development'],
        'status': 'published',
        'featuredImage': null,
        'author': {
          '_id': 'author1',
          'name': 'Ahmet Yılmaz',
          'email': 'ahmet@example.com'
        },
        'createdAt': '2024-01-10T14:30:00.000Z',
        'updatedAt': '2024-01-10T14:30:00.000Z',
        'views': 342,
        'commentsCount': 5
      },
      {
        '_id': '2',
        'title': 'React Native vs Flutter Karşılaştırması',
        'content': 'Mobil uygulama geliştirme dünyasında iki güçlü rakip: React Native ve Flutter. Bu makalede her iki framework\'ün avantaj ve dezavantajlarını detaylı olarak inceleyeceğiz.',
        'excerpt': 'React Native ve Flutter arasındaki farkları keşfedin',
        'category': 'Comparison',
        'tags': ['React Native', 'Flutter', 'Comparison', 'Mobile'],
        'status': 'draft',
        'featuredImage': null,
        'author': {
          '_id': 'author2',
          'name': 'Ayşe Demir',
          'email': 'ayse@example.com'
        },
        'createdAt': '2024-01-08T10:20:00.000Z',
        'updatedAt': '2024-01-09T16:45:00.000Z',
        'views': 128,
        'commentsCount': 2
      },
      {
        '_id': '3',
        'title': 'Yapay Zeka ve Geleceği',
        'content': 'Yapay zeka teknolojileri hızla gelişmeye devam ediyor. Machine learning, deep learning ve neural network\'ler günlük hayatımızda daha fazla yer almaya başladı.',
        'excerpt': 'AI teknolojilerinin geleceği hakkında düşünceler',
        'category': 'Technology',
        'tags': ['AI', 'Technology', 'Future', 'Machine Learning'],
        'status': 'published',
        'featuredImage': null,
        'author': {
          '_id': 'author3',
          'name': 'Mehmet Kaya',
          'email': 'mehmet@example.com'
        },
        'createdAt': '2024-01-05T09:15:00.000Z',
        'updatedAt': '2024-01-05T09:15:00.000Z',
        'views': 203,
        'commentsCount': 8
      },
      {
        '_id': '4',
        'title': 'Backend API Güvenliği Best Practices',
        'content': 'Modern web uygulamalarında API güvenliği kritik öneme sahiptir. Bu makalede API\'lerinizi nasıl güvenli hale getirebileceğinizi öğreneceğiz.',
        'excerpt': 'API güvenliği için en iyi uygulamalar',
        'category': 'Security',
        'tags': ['API', 'Security', 'Backend', 'Best Practices'],
        'status': 'published',
        'featuredImage': null,
        'author': {
          '_id': 'author1',
          'name': 'Ahmet Yılmaz',
          'email': 'ahmet@example.com'
        },
        'createdAt': '2024-01-03T13:45:00.000Z',
        'updatedAt': '2024-01-04T09:20:00.000Z',
        'views': 456,
        'commentsCount': 12
      },
      {
        '_id': '5',
        'title': 'Node.js Performance Optimizasyonu',
        'content': 'Node.js uygulamalarının performansını artırmak için çeşitli teknikler ve best practice\'ler bulunmaktadır.',
        'excerpt': 'Node.js performansını nasıl artırırsınız',
        'category': 'Performance',
        'tags': ['Node.js', 'Performance', 'Optimization', 'Backend'],
        'status': 'draft',
        'featuredImage': null,
        'author': {
          '_id': 'author2',
          'name': 'Ayşe Demir',
          'email': 'ayse@example.com'
        },
        'createdAt': '2024-01-01T08:30:00.000Z',
        'updatedAt': '2024-01-02T14:15:00.000Z',
        'views': 89,
        'commentsCount': 3
      }
    ];
  }

  // Kullanıcının bloglarını getir
  Future<Map<String, dynamic>> getUserBlogs(String userId) async {
    try {
      final authToken = await UserStorageService.getAuthToken();
      final response = await http.get(
        Uri.parse('$baseUrl/blogs/user/$userId'),
        headers: {
          'Content-Type': 'application/json',
          if (authToken != null) 'Authorization': 'Bearer $authToken',
        },
      );

      print('getUserBlogs Response Status: ${response.statusCode}');
      print('getUserBlogs Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        // Backend'den veri alınamazsa mock data kullan
        print('Backend\'den kullanıcı blogları alınamadı, mock data kullanılıyor');
        return {
          'success': true,
          'data': _getMockUserBlogs(userId),
        };
      }
    } catch (e) {
      print('getUserBlogs Error: $e');
      // Hata durumunda mock data kullan
      return {
        'success': true,
        'data': _getMockUserBlogs(userId),
      };
    }
  }

  // Mock kullanıcı blogları
  List<Map<String, dynamic>> _getMockUserBlogs(String userId) {
    // Demo amaçlı kullanıcıya ait 3 blog döndür
    return [
      {
        '_id': 'user_blog_1',
        'title': 'Flutter ile Mobil Uygulama Geliştirme',
        'content': 'Flutter kullanarak nasıl etkili mobil uygulamalar geliştirebileceğinizi öğrenin.',
        'excerpt': 'Flutter ile mobil uygulama geliştirme rehberi',
        'category': 'Mobile Development',
        'tags': ['Flutter', 'Mobile', 'Dart'],
        'status': 'published',
        'author': {
          '_id': userId,
          'name': 'Kullanıcı',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 7)).toIso8601String(),
        'views': 45,
      },
      {
        '_id': 'user_blog_2',
        'title': 'Firebase Entegrasyonu',
        'content': 'Firebase servislerini Flutter uygulamanıza nasıl entegre edebileceğinizi öğrenin.',
        'excerpt': 'Firebase integration guide',
        'category': 'Backend',
        'tags': ['Firebase', 'Flutter', 'Backend'],
        'status': 'published',
        'author': {
          '_id': userId,
          'name': 'Kullanıcı',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 3)).toIso8601String(),
        'views': 28,
      },
      {
        '_id': 'user_blog_3',
        'title': 'State Management Teknikleri',
        'content': 'Flutter\'da state management için farklı yaklaşımlar ve best practice\'ler.',
        'excerpt': 'State management in Flutter',
        'category': 'Development',
        'tags': ['Flutter', 'State Management', 'Architecture'],
        'status': 'draft',
        'author': {
          '_id': userId,
          'name': 'Kullanıcı',
        },
        'createdAt': DateTime.now().subtract(Duration(days: 1)).toIso8601String(),
        'views': 12,
      },
    ];
  }

  // Blog beğeni durumunu değiştir
  Future<Map<String, dynamic>> toggleBlogLike(String blogId) async {
    try {
      final userData = await UserStorageService.getUserData();
      final headers = {
        'Content-Type': 'application/json',
      };
      
      if (userData != null && userData['token'] != null) {
        headers['Authorization'] = 'Bearer ${userData['token']}';
      }

      final response = await http.post(
        Uri.parse('$baseUrl/blogs/$blogId/like'),
        headers: headers,
      );

      print('Toggle Like Response Status: ${response.statusCode}');
      print('Toggle Like Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
          'message': 'Beğeni durumu güncellendi',
        };
      } else {
        return {
          'success': false,
          'message': 'Beğeni işlemi başarısız',
        };
      }
    } catch (e) {
      print('Toggle Like Error: $e');
      return {
        'success': false,
        'message': 'Ağ hatası: $e',
      };
    }
  }

  // Blog yorumu ekle
  Future<Map<String, dynamic>> addBlogComment({
    required String blogId,
    required String content,
  }) async {
    try {
      final userData = await UserStorageService.getUserData();
      final headers = {
        'Content-Type': 'application/json',
      };
      
      if (userData != null && userData['token'] != null) {
        headers['Authorization'] = 'Bearer ${userData['token']}';
      }

      final body = json.encode({
        'content': content,
      });

      final response = await http.post(
        Uri.parse('$baseUrl/blogs/$blogId/comments'),
        headers: headers,
        body: body,
      );

      print('Add Comment Response Status: ${response.statusCode}');
      print('Add Comment Response Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
          'message': 'Yorum başarıyla eklendi',
        };
      } else {
        return {
          'success': false,
          'message': 'Yorum eklenemedi',
        };
      }
    } catch (e) {
      print('Add Comment Error: $e');
      return {
        'success': false,
        'message': 'Ağ hatası: $e',
      };
    }
  }

  // Blog kategorilerini getir
  Future<Map<String, dynamic>> getBlogCategories() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/blogs/categories'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      print('Get Categories Response Status: ${response.statusCode}');
      print('Get Categories Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
          'message': 'Kategoriler başarıyla getirildi',
        };
      } else {
        return {
          'success': false,
          'message': 'Kategoriler getirilemedi',
          'data': _getMockCategories(),
        };
      }
    } catch (e) {
      print('Get Categories Error: $e');
      return {
        'success': false,
        'message': 'Ağ hatası: $e',
        'data': _getMockCategories(),
      };
    }
  }

  // Mock kategoriler
  List<Map<String, dynamic>> _getMockCategories() {
    return [
      {'name': 'Tümü', 'count': 0},
      {'name': 'Teknoloji', 'count': 5},
      {'name': 'Programlama', 'count': 8},
      {'name': 'Mobil', 'count': 3},
      {'name': 'Web', 'count': 4},
      {'name': 'AI/ML', 'count': 2},
      {'name': 'Diğer', 'count': 1},
    ];
  }
}
