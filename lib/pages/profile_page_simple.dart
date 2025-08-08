import 'package:flutter/material.dart';
import 'login_page.dart';
import '../services/user_storage_service.dart';

class ProfilePage extends StatefulWidget {
  @override
  _ProfilePageState createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Map<String, dynamic>? currentUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final userData = await UserStorageService.getCurrentUser();
      setState(() {
        currentUser = userData;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _logout() async {
    await UserStorageService.clearUser();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Profil'),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.0),
        child: Column(
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.grey[300],
                    child: Icon(
                      Icons.person,
                      size: 60,
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    currentUser?['username'] ?? 'Kullanıcı',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    currentUser?['email'] ?? 'E-posta bulunamadı',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 32),
            Card(
              child: ListTile(
                leading: Icon(Icons.person, color: Colors.blue[600]),
                title: Text('Kullanıcı Adı'),
                subtitle: Text(currentUser?['username'] ?? 'Bulunamadı'),
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(Icons.email, color: Colors.blue[600]),
                title: Text('E-posta'),
                subtitle: Text(currentUser?['email'] ?? 'Bulunamadı'),
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(Icons.calendar_today, color: Colors.blue[600]),
                title: Text('Kayıt Tarihi'),
                subtitle: Text(currentUser?['createdAt'] ?? 'Bulunamadı'),
              ),
            ),
            SizedBox(height: 32),
            ElevatedButton(
              onPressed: _logout,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                minimumSize: Size(double.infinity, 50),
              ),
              child: Text('Çıkış Yap'),
            ),
          ],
        ),
      ),
    );
  }
}
