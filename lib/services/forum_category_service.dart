import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'user_storage_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ForumCategoryService {
  final String baseUrl;
    ForumCategoryService({String? baseUrl}) : baseUrl = baseUrl ?? (kIsWeb ? 'http://localhost:5000/api' : 'http://10.0.2.2:5000/api'); // Platform kontrolü

  // Tüm kategorileri getir
  Future<List<dynamic>> getCategories() async {
    final response = await http.get(Uri.parse('$baseUrl/forum/categories'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Kategoriler alınamadı');
    }
  }

  // Admin: Tüm kategorileri getir
  Future<List<dynamic>> getAllCategories() async {
    final token = await UserStorageService.getAuthToken();
    final response = await http.get(
      Uri.parse('$baseUrl/forum/admin/categories'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Admin kategoriler alınamadı');
    }
  }

  // Admin: Yeni kategori oluştur
  Future<Map<String, dynamic>> createCategory(Map<String, dynamic> data) async {
    final token = await UserStorageService.getAuthToken();
    final response = await http.post(
      Uri.parse('$baseUrl/forum/admin/categories'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    );
    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Kategori oluşturulamadı');
    }
  }

  // Admin: Kategori güncelle
  Future<Map<String, dynamic>> updateCategory(String id, Map<String, dynamic> data) async {
    final token = await UserStorageService.getAuthToken();
    final response = await http.put(
      Uri.parse('$baseUrl/forum/admin/categories/$id'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Kategori güncellenemedi');
    }
  }

  // Admin: Kategori sil
  Future<Map<String, dynamic>> deleteCategory(String id) async {
    final token = await UserStorageService.getAuthToken();
    final response = await http.delete(
      Uri.parse('$baseUrl/forum/admin/categories/$id'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Kategori silinemedi');
    }
  }
}
