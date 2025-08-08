import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class AuthService {
  // Platform kontrolü ile backend URL belirleme
  static String get baseUrl {
    // Web için localhost, mobil/emulatör için 10.0.2.2
    final url = kIsWeb ? 'http://localhost:5000/api' : 'http://10.0.2.2:5000/api';
    print('DEBUG: AuthService baseUrl = $url'); // Debug
    print('DEBUG: dotenv.env[API_BASE_URL] = ${dotenv.env['API_BASE_URL']}'); // Debug
    print('DEBUG: kIsWeb = $kIsWeb'); // Debug
    return url;
  }
  
  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      print('DEBUG: Login attempt for $email');
      print('DEBUG: Using baseUrl: $baseUrl');
      
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'email': email,
          'password': password,
        }),
      );

      print('DEBUG: Response status: ${response.statusCode}');
      print('DEBUG: Response body: ${response.body}');

      if (response.statusCode == 200) {
        // Başarılı login
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        // Hata durumu
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['message'] ?? 'Giriş başarısız',
          'code': errorData['code'],
        };
      }
    } catch (e) {
      // Bağlantı hatası
      print('DEBUG: Login error: $e');
      return {
        'success': false,
        'message': 'Sunucuya bağlanılamadı: $e',
      };
    }
  }
  
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String city,
    required String profession,
    required String experience,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'name': name,
          'email': email,
          'phone': phone,
          'password': password,
          'city': city,
          'profession': profession,
          'experience': experience,
        }),
      );

      if (response.statusCode == 201) {
        // Başarılı kayıt
        final data = json.decode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Kayıt başarılı',
        };
      } else {
        // Hata durumu - detaylı hata bilgisi
        print('Register Error - Status Code: ${response.statusCode}');
        print('Register Error - Response Body: ${response.body}');
        
        try {
          final errorData = json.decode(response.body);
          return {
            'success': false,
            'message': errorData['message'] ?? 'Kayıt başarısız',
            'statusCode': response.statusCode,
          };
        } catch (e) {
          return {
            'success': false,
            'message': 'Sunucu hatası (${response.statusCode}): ${response.body}',
            'statusCode': response.statusCode,
          };
        }
      }
    } catch (e) {
      // Bağlantı hatası - daha detaylı
      print('Register Connection Error: $e');
      return {
        'success': false,
        'message': 'Sunucuya bağlanılamadı. Backend çalışıyor mu kontrol edin. Hata: $e',
      };
    }
  }
  
  // Backend bağlantısını test et
  static Future<Map<String, dynamic>> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/test'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Backend bağlantısı başarılı',
        };
      } else {
        return {
          'success': false,
          'message': 'Backend yanıt verdi ama hata döndü (${response.statusCode})',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Backend\'e bağlanılamadı: $e',
      };
    }
  }
}
