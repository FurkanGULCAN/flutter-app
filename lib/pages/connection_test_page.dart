import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ConnectionTestPage extends StatefulWidget {
  @override
  _ConnectionTestPageState createState() => _ConnectionTestPageState();
}

class _ConnectionTestPageState extends State<ConnectionTestPage> {
  bool isConnected = false;
  bool isLoading = false;
  String connectionStatus = '';
  String backendUrl = 'http://localhost:3001/api';

  @override
  void initState() {
    super.initState();
    testConnection();
  }

  Future<void> testConnection() async {
    setState(() {
      isLoading = true;
      connectionStatus = 'Backend bağlantısı test ediliyor...';
    });

    try {
      final connected = await ApiService.testConnection();
      setState(() {
        isConnected = connected;
        connectionStatus = connected 
          ? '✅ Backend\'e başarıyla bağlanıldı!' 
          : '❌ Backend\'e bağlanılamadı. Backend çalışıyor mu?';
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isConnected = false;
        connectionStatus = '❌ Bağlantı hatası: $e';
        isLoading = false;
      });
    }
  }

  Future<void> testAPIs() async {
    if (!isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Önce backend bağlantısını test edin!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
      connectionStatus = 'API endpoint\'leri test ediliyor...';
    });

    // Test all APIs
    final results = <String, bool>{};
    
    try {
      // Test Popular Topics
      final topics = await ApiService.getPopularTopics();
      results['Popular Topics'] = topics.isNotEmpty;
      
      // Test Blogs
      final blogs = await ApiService.getBlogs();
      results['Blogs'] = blogs.isNotEmpty;
      
      // Test User Topics
      final userTopics = await ApiService.getUserTopics();
      results['User Topics'] = userTopics.isNotEmpty;
      
      String resultText = 'API Test Sonuçları:\n\n';
      results.forEach((key, value) {
        resultText += '${value ? '✅' : '❌'} $key\n';
      });
      
      setState(() {
        connectionStatus = resultText;
        isLoading = false;
      });
      
    } catch (e) {
      setState(() {
        connectionStatus = '❌ API test hatası: $e';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Backend Bağlantı Testi'),
        backgroundColor: Colors.grey[600]!,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Backend URL:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 8),
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[600]!,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        backendUrl,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          color: Colors.grey[600]!,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            SizedBox(height: 20),
            
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isLoading ? null : testConnection,
                    icon: isLoading 
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(Icons.wifi),
                    label: Text('Bağlantıyı Test Et'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[600]!,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isLoading ? null : testAPIs,
                    icon: Icon(Icons.api),
                    label: Text('API\'leri Test Et'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[600]!,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            
            SizedBox(height: 20),
            
            Text(
              'Durum:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isConnected ? Colors.grey[600]! : Colors.red[50],
                border: Border.all(
                  color: isConnected ? Colors.grey[600]! : Colors.red,
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                connectionStatus,
                style: TextStyle(
                  color: isConnected ? Colors.grey[600]! : Colors.red[800],
                  fontSize: 14,
                ),
              ),
            ),
            
            SizedBox(height: 20),
            
            if (!isConnected) ...[
              Card(
                color: Colors.grey[600]!,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.lightbulb, color: Colors.grey[600]!),
                          SizedBox(width: 8),
                          Text(
                            'Bağlantı Sorunları',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[600]!,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Text(
                        '• Node.js backend\'inizin çalıştığından emin olun\n'
                        '• CORS ayarlarının yapıldığından emin olun\n'
                        '• URL\'nin doğru olduğundan emin olun\n'
                        '• /api/health endpoint\'inin var olduğundan emin olun',
                        style: TextStyle(color: Colors.grey[600]!),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            
            Spacer(),
            
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Ana Sayfaya Dön'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[600]!,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
