import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';
import 'user_storage_service.dart';

class UserService {
  static String get baseUrl {
    return kIsWeb ? 'http://localhost:5000/api' : 'http://10.0.2.2:5000/api'; // Platform kontrolü
  }
  
  // Kullanıcı profil bilgilerini getir
  static Future<Map<String, dynamic>> getProfile() async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/users/profile'),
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
          'message': errorData['message'] ?? 'Profil bilgileri alınamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Sunucuya bağlanılamadı: $e',
      };
    }
  }

  // Profil resmi yükle
  static Future<Map<String, dynamic>> uploadProfileImage(File imageFile) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/users/upload-profile-image'),
      );

      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath(
        'profileImage',
        imageFile.path,
      ));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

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
          'message': errorData['message'] ?? 'Profil resmi yüklenemedi',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Profil resmi yüklenirken hata oluştu: $e',
      };
    }
  }

  // Profil resmini kaldır
  static Future<Map<String, dynamic>> removeProfileImage() async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      final response = await http.delete(
        Uri.parse('$baseUrl/users/remove-profile-image'),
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
          'message': errorData['message'] ?? 'Profil resmi kaldırılamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Profil resmi kaldırılırken hata oluştu: $e',
      };
    }
  }

  // Kullanıcı bilgilerini güncelle
  static Future<Map<String, dynamic>> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? city,
    String? profession,
    String? bio,
    String? website,
    String? linkedin,
    String? instagram,
  }) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      // Kullanıcı ID'sini al
      final currentUser = await UserStorageService.getUserData();
      
      if (currentUser == null || currentUser['id'] == null) {
        return {
          'success': false,
          'message': 'Kullanıcı bilgisi bulunamadı',
        };
      }

      final updateData = <String, dynamic>{};
      if (name != null) updateData['name'] = name;
      if (email != null) updateData['email'] = email;
      if (phone != null) updateData['phone'] = phone;
      if (city != null) updateData['city'] = city;
      if (profession != null) updateData['profession'] = profession;
      if (bio != null) updateData['bio'] = bio;
      if (website != null) updateData['website'] = website;
      if (linkedin != null) updateData['linkedin'] = linkedin;
      if (instagram != null) updateData['instagram'] = instagram;

      final response = await http.put(
        Uri.parse('$baseUrl/users/${currentUser['id']}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(updateData),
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
          'message': errorData['message'] ?? 'Profil güncellenemedi',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Profil güncellenirken hata oluştu: $e',
      };
    }
  }

  // Profil resmi URL'sini tam formata dönüştür
  static String getFullProfileImageUrl(String? profileImagePath) {
    if (profileImagePath == null || profileImagePath.isEmpty) {
      return '';
    }

    // Eğer zaten tam URL ise olduğu gibi döndür
    if (profileImagePath.startsWith('http')) {
      return profileImagePath;
    }

    // Backend'den gelen dosya yolu ise tam URL'ye dönüştür
    final backendBaseUrl = dotenv.env['API_BASE_URL']?.replaceAll('/api', '') ?? (kIsWeb ? 'http://localhost:5000' : 'http://10.0.2.2:5000');
    return '$backendBaseUrl$profileImagePath';
  }

  // Admin: Tüm kullanıcıları getir
  static Future<Map<String, dynamic>> getAllUsers() async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/users'),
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
          'message': errorData['message'] ?? 'Kullanıcılar alınamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Sunucuya bağlanılamadı: $e',
      };
    }
  }

  // Admin: Bekleyen kullanıcıları getir
  static Future<Map<String, dynamic>> getPendingUsers() async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/users/pending'),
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
          'message': errorData['message'] ?? 'Bekleyen kullanıcılar alınamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Sunucuya bağlanılamadı: $e',
      };
    }
  }

  // Admin: Kullanıcıyı onayla
  static Future<Map<String, dynamic>> approveUser(String userId) async {
    print('DEBUG: approveUser başladı - userId: $userId');
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        print('DEBUG: Token bulunamadı');
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      print('DEBUG: Token var, istek gönderiliyor: $baseUrl/users/approve/$userId');
      final response = await http.put(
        Uri.parse('$baseUrl/users/approve/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('DEBUG: Response status: ${response.statusCode}');
      print('DEBUG: Response body: ${response.body}');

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
          'message': errorData['message'] ?? 'Kullanıcı onaylanamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Onaylama işlemi başarısız: $e',
      };
    }
  }

  // Admin: Kullanıcı durumunu değiştir (aktif/deaktif)
  static Future<Map<String, dynamic>> toggleUserStatus(String userId) async {
    print('DEBUG: toggleUserStatus başladı - userId: $userId');
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        print('DEBUG: Token bulunamadı');
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      print('DEBUG: Token var, istek gönderiliyor: $baseUrl/users/toggle-status/$userId');
      final response = await http.put(
        Uri.parse('$baseUrl/users/toggle-status/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('DEBUG: Response status: ${response.statusCode}');
      print('DEBUG: Response body: ${response.body}');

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
          'message': errorData['message'] ?? 'Kullanıcı durumu değiştirilemedi',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Durum değiştirme işlemi başarısız: $e',
      };
    }
  }

  // Admin: Kullanıcıya kısıtlama uygula
  static Future<Map<String, dynamic>> restrictUser(String userId, String reason, int days) async {
    print('DEBUG: restrictUser başladı - userId: $userId, reason: $reason, days: $days');
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        print('DEBUG: Token bulunamadı');
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      print('DEBUG: Token var, istek gönderiliyor: $baseUrl/users/restrict/$userId');
      final response = await http.put(
        Uri.parse('$baseUrl/users/restrict/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'canComment': false,
          'canCreatePost': false,
          'canUploadFile': false,
          'canSendMessage': false,
          'reason': reason,
          'expiresAt': DateTime.now().add(Duration(days: days)).toIso8601String(),
        }),
      );

      print('DEBUG: Response status: ${response.statusCode}');
      print('DEBUG: Response body: ${response.body}');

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
          'message': errorData['message'] ?? 'Kullanıcı kısıtlanamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Kısıtlama işlemi başarısız: $e',
      };
    }
  }

  // Admin: Kullanıcı kısıtlamalarını kaldır
  static Future<Map<String, dynamic>> removeRestrictions(String userId) async {
    print('DEBUG: removeRestrictions başladı - userId: $userId');
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        print('DEBUG: Token bulunamadı');
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      print('DEBUG: Token var, istek gönderiliyor: $baseUrl/users/remove-restrictions/$userId');
      final response = await http.put(
        Uri.parse('$baseUrl/users/remove-restrictions/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('DEBUG: Response status: ${response.statusCode}');
      print('DEBUG: Response body: ${response.body}');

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
          'message': errorData['message'] ?? 'Kısıtlamalar kaldırılamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Kısıtlama kaldırma işlemi başarısız: $e',
      };
    }
  }

  // Admin: Kullanıcı istatistikleri getir
  static Future<Map<String, dynamic>> getUserStats() async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/users/stats'),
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
          'message': errorData['message'] ?? 'İstatistikler alınamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Sunucuya bağlanılamadı: $e',
      };
    }
  }
}
