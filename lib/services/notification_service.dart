import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'user_storage_service.dart';

class NotificationService {
  static String get baseUrl {
    return kIsWeb ? 'http://localhost:5000/api' : 'http://10.0.2.2:5000/api'; // Platform kontrolü
  }
  
  // Bildirimleri getir
  static Future<Map<String, dynamic>> getNotifications({int limit = 15, int skip = 0}) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/notifications?limit=$limit&skip=$skip'),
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
          'message': errorData['message'] ?? 'Bildirimler alınamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Sunucuya bağlanılamadı: $e',
      };
    }
  }

  // Okunmamış bildirim sayısını getir
  static Future<Map<String, dynamic>> getUnreadCount() async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/notifications/unread-count'),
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
          'message': errorData['message'] ?? 'Okunmamış bildirim sayısı alınamadı',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Sunucuya bağlanılamadı: $e',
      };
    }
  }

  // Bildirimi okundu olarak işaretle
  static Future<Map<String, dynamic>> markAsRead(String notificationId) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      final response = await http.put(
        Uri.parse('$baseUrl/notifications/$notificationId/read'),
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
          'message': errorData['message'] ?? 'Bildirim işaretlenemedi',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Sunucuya bağlanılamadı: $e',
      };
    }
  }

  // Tüm bildirimleri okundu olarak işaretle
  static Future<Map<String, dynamic>> markAllAsRead() async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      final response = await http.put(
        Uri.parse('$baseUrl/notifications/mark-all-read'),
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
          'message': errorData['message'] ?? 'Bildirimler işaretlenemedi',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Sunucuya bağlanılamadı: $e',
      };
    }
  }

  // Bildirimi sil
  static Future<Map<String, dynamic>> deleteNotification(String notificationId) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      final response = await http.delete(
        Uri.parse('$baseUrl/notifications/$notificationId'),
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
          'message': errorData['message'] ?? 'Bildirim silinemedi',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Sunucuya bağlanılamadı: $e',
      };
    }
  }

  // Tüm bildirimleri sil
  static Future<Map<String, dynamic>> deleteAllNotifications() async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) {
        return {
          'success': false,
          'message': 'Token bulunamadı',
        };
      }

      final response = await http.delete(
        Uri.parse('$baseUrl/notifications/delete-all'),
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
          'message': errorData['message'] ?? 'Bildirimler silinemedi',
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
