import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'user_storage_service.dart';

class ExamService {
  static String get baseUrl => kIsWeb ? 'http://localhost:5000/api' : 'http://10.0.2.2:5000/api'; // Platform kontrolü

  // Tüm sınavları getir
  static Future<List<Map<String, dynamic>>> getExams() async {
    try {
      final token = await UserStorageService.getAuthToken();
      print('ExamService - Token: ${token != null ? "var" : "yok"}'); // Debug
      
      if (token == null) {
        throw Exception('Giriş yapmanız gerekiyor');
      }

      print('ExamService - API çağrısı yapılıyor: $baseUrl/exams'); // Debug
      print('ExamService - Full URL: ${Uri.parse('$baseUrl/exams')}'); // Debug
      
      final response = await http.get(
        Uri.parse('$baseUrl/exams'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('ExamService - Response status: ${response.statusCode}'); // Debug
      print('ExamService - Response body: ${response.body}'); // Debug

      if (response.statusCode == 200) {
        final dynamic data = json.decode(response.body);
        if (data is List) {
          return data.cast<Map<String, dynamic>>();
        } else {
          print('ExamService - Beklenmeyen veri formatı: $data'); // Debug
          return [];
        }
      } else if (response.statusCode == 401) {
        throw Exception('Oturum süreniz dolmuş, lütfen tekrar giriş yapın');
      } else if (response.statusCode == 403) {
        throw Exception('Bu işlem için yetkiniz bulunmuyor');
      } else {
        throw Exception('Sınavlar alınamadı - HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('ExamService - getExams hatası: $e'); // Debug
      if (e.toString().contains('SocketException') || e.toString().contains('Connection')) {
        throw Exception('İnternet bağlantınızı kontrol edin');
      }
      throw Exception('Sınavlar alınamadı: $e');
    }
  }

  // Sınav detayını getir
  static Future<Map<String, dynamic>> getExamDetail(String examId) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) throw Exception('Token bulunamadı');

      final response = await http.get(
        Uri.parse('$baseUrl/exams/$examId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Sınav detayı alınamadı');
      }
    } catch (e) {
      throw Exception('Sınav detayı alınamadı: $e');
    }
  }

  // Sınavı gönder
  static Future<Map<String, dynamic>> submitExam(String examId, List<Map<String, dynamic>> answers, int duration) async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) throw Exception('Token bulunamadı');

      final response = await http.post(
        Uri.parse('$baseUrl/exams/$examId/submit'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'answers': answers,
          'duration': duration,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Sınav gönderilemedi');
      }
    } catch (e) {
      throw Exception('Sınav gönderilemedi: $e');
    }
  }

  // Kullanıcının sınav sonuçlarını getir
  static Future<List<Map<String, dynamic>>> getUserResults() async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) throw Exception('Token bulunamadı');

      final response = await http.get(
        Uri.parse('$baseUrl/exams/user/results'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Sonuçlar alınamadı');
      }
    } catch (e) {
      throw Exception('Sonuçlar alınamadı: $e');
    }
  }

  // Admin: Tüm kullanıcıların sınav sonuçlarını getir
  static Future<List<Map<String, dynamic>>> getAllResults() async {
    try {
      final token = await UserStorageService.getAuthToken();
      if (token == null) throw Exception('Token bulunamadı');

      print('ExamService - getAllResults API çağrısı: $baseUrl/exams/admin/results'); // Debug
      
      final response = await http.get(
        Uri.parse('$baseUrl/exams/admin/results'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('ExamService - getAllResults Response status: ${response.statusCode}'); // Debug
      print('ExamService - getAllResults Response body: ${response.body}'); // Debug

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else if (response.statusCode == 401) {
        throw Exception('Oturum süreniz dolmuş, lütfen tekrar giriş yapın');
      } else if (response.statusCode == 403) {
        throw Exception('Bu işlem için admin yetkisi gerekli');
      } else {
        throw Exception('Tüm sonuçlar alınamadı - HTTP ${response.statusCode}');
      }
    } catch (e) {
      print('ExamService - getAllResults hatası: $e'); // Debug
      throw Exception('Tüm sonuçlar alınamadı: $e');
    }
  }

  // Quiz servis metodları
  static Future<List<Map<String, dynamic>>> getQuizzes() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/quiz'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Quizler alınamadı');
      }
    } catch (e) {
      throw Exception('Quizler alınamadı: $e');
    }
  }

  // Quiz cevabını kontrol et
  static Future<Map<String, dynamic>> checkQuizAnswer(String quizId, String answer) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/quiz/$quizId/answer'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'answer': answer,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Cevap kontrol edilemedi');
      }
    } catch (e) {
      throw Exception('Cevap kontrol edilemedi: $e');
    }
  }
}
