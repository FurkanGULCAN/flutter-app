
import 'dart:convert';

class UserStorageService {
  static Map<String, dynamic>? _currentUser;
  static String? _authToken;

  // Kullanıcı bilgilerini kaydet (in-memory only)
  static void saveUser(Map<String, dynamic> userData, String token) {
    if (userData['_id'] != null && userData['id'] == null) {
      userData['id'] = userData['_id'];
    }
    _currentUser = userData;
    _authToken = token;
  }

  // Mevcut kullanıcıyı al
  static Map<String, dynamic>? getCurrentUser() {
    print('UserStorageService - getCurrentUser çağrıldı: $_currentUser'); // Debug
    return _currentUser;
  }

  // Auth token'ı al
  static Future<String?> getAuthToken() async {
    print('UserStorageService - getAuthToken çağrıldı, token: ${_authToken != null ? _authToken!.substring(0, 20) + "..." : "null"}');
    return _authToken;
  }

  // Kullanıcı giriş yapmış mı kontrol et
  static bool isLoggedIn() {
    return _currentUser != null && _authToken != null;
  }

  // Çıkış yap
  static void logout() {
    print('UserStorageService - Logout çağrıldı, veriler temizleniyor'); // Debug
    _currentUser = null;
    _authToken = null;
    print('UserStorageService - Logout tamamlandı: _currentUser=$_currentUser, _authToken=$_authToken'); // Debug
  }

  // Kullanıcı verilerini al (async olarak)
  static Future<Map<String, dynamic>?> getUserData() async {
    print('UserStorageService - getUserData çağrıldı: $_currentUser'); // Debug
    return _currentUser;
  }

  // Kullanıcı verilerini güncelle/kaydet
  static Future<void> saveUserData(Map<String, dynamic> userData) async {
    if (userData['_id'] != null && userData['id'] == null) {
      userData['id'] = userData['_id'];
    }
    _currentUser = userData;
  }
}
