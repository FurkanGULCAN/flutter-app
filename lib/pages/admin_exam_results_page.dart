import 'package:flutter/material.dart';
import '../services/exam_service.dart';

class AdminExamResultsPage extends StatefulWidget {
  @override
  _AdminExamResultsPageState createState() => _AdminExamResultsPageState();
}

class _AdminExamResultsPageState extends State<AdminExamResultsPage> {
  List<Map<String, dynamic>> _allResults = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedExam = '';
  List<String> _availableExams = [];

  @override
  void initState() {
    super.initState();
    _loadAllResults();
  }

  Future<void> _loadAllResults() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final results = await ExamService.getAllResults();
      
      // Benzersiz sınav isimlerini çıkar
      Set<String> examTitles = {};
      for (var result in results) {
        if (result['exam'] != null && result['exam']['title'] != null) {
          examTitles.add(result['exam']['title']);
        }
      }
      
      setState(() {
        _allResults = results;
        _availableExams = examTitles.toList()..sort();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sonuçlar yüklenirken hata oluştu: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> _getFilteredResults() {
    List<Map<String, dynamic>> filtered = _allResults;
    
    // Sınav filtresi
    if (_selectedExam.isNotEmpty) {
      filtered = filtered.where((result) {
        return result['exam']?['title'] == _selectedExam;
      }).toList();
    }
    
    // Arama filtresi
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((result) {
        final userName = result['user']?['name']?.toString().toLowerCase() ?? '';
        final userEmail = result['user']?['email']?.toString().toLowerCase() ?? '';
        final examTitle = result['exam']?['title']?.toString().toLowerCase() ?? '';
        final query = _searchQuery.toLowerCase();
        
        return userName.contains(query) || userEmail.contains(query) || examTitle.contains(query);
      }).toList();
    }
    
    // Tarihe göre sırala (en yeni önce)
    filtered.sort((a, b) {
      final aDate = DateTime.tryParse(a['completedAt'] ?? '') ?? DateTime.now();
      final bDate = DateTime.tryParse(b['completedAt'] ?? '') ?? DateTime.now();
      return bDate.compareTo(aDate);
    });
    
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final filteredResults = _getFilteredResults();
    
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          'Sınav Sonuçları (Admin)',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.grey[50],
        foregroundColor: Colors.black87,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black87),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadAllResults,
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: Colors.blue[600],
                strokeWidth: 3,
              ),
            )
          : Column(
              children: [
                // Arama ve Filtre
                Container(
                  padding: EdgeInsets.all(16),
                  color: Colors.white,
                  child: Column(
                    children: [
                      // Arama
                      TextField(
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value;
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'Kullanıcı adı, email veya sınav ara...',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: Colors.blue[600]!),
                          ),
                        ),
                      ),
                      SizedBox(height: 12),
                      // Sınav Filtresi
                      DropdownButtonFormField<String>(
                        value: _selectedExam.isEmpty ? null : _selectedExam,
                        hint: Text('Sınav Seçin (Tümü)'),
                        onChanged: (value) {
                          setState(() {
                            _selectedExam = value ?? '';
                          });
                        },
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: Colors.blue[600]!),
                          ),
                        ),
                        items: [
                          DropdownMenuItem<String>(
                            value: '',
                            child: Text('Tüm Sınavlar'),
                          ),
                          ..._availableExams.map((exam) => DropdownMenuItem<String>(
                            value: exam,
                            child: Text(exam),
                          )).toList(),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // Sonuç Sayısı
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: Colors.blue[50],
                  width: double.infinity,
                  child: Text(
                    '${filteredResults.length} sonuç gösteriliyor',
                    style: TextStyle(
                      color: Colors.blue[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                
                // Sonuçlar Listesi
                Expanded(
                  child: filteredResults.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.assignment_outlined,
                                size: 80,
                                color: Colors.grey[400],
                              ),
                              SizedBox(height: 16),
                              Text(
                                'Sonuç bulunamadı',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadAllResults,
                          color: Colors.blue[600],
                          child: ListView.builder(
                            padding: EdgeInsets.all(16),
                            itemCount: filteredResults.length,
                            itemBuilder: (context, index) {
                              final result = filteredResults[index];
                              return _buildResultCard(result);
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildResultCard(Map<String, dynamic> result) {
    final user = result['user'];
    final exam = result['exam'];
    final score = result['score'] ?? 0;
    final duration = result['duration'] ?? 0;
    final completedAt = DateTime.tryParse(result['completedAt'] ?? '');
    
    // Başarı oranını hesapla
    final examQuestions = exam?['questions'] as List? ?? [];
    final totalQuestions = examQuestions.length;
    final successRate = totalQuestions > 0 ? (score / totalQuestions * 100).toInt() : 0;
    
    // Renk belirleme
    Color scoreColor = Colors.red[600]!;
    if (successRate >= 80) {
      scoreColor = Colors.green[600]!;
    } else if (successRate >= 60) {
      scoreColor = Colors.orange[600]!;
    }
    
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kullanıcı Bilgileri
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: scoreColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.person,
                    color: scoreColor,
                    size: 24,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?['name'] ?? 'Bilinmeyen Kullanıcı',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        user?['email'] ?? 'Email yok',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                // Puan Badge
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: scoreColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '%$successRate',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            
            SizedBox(height: 16),
            
            // Sınav Bilgileri
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exam?['title'] ?? 'Bilinmeyen Sınav',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      _buildInfoItem(Icons.quiz, 'Puan', '$score/$totalQuestions'),
                      SizedBox(width: 20),
                      _buildInfoItem(Icons.timer, 'Süre', '${duration ~/ 60}:${(duration % 60).toString().padLeft(2, '0')}'),
                      SizedBox(width: 20),
                      if (completedAt != null)
                        _buildInfoItem(Icons.calendar_today, 'Tarih', '${completedAt.day}/${completedAt.month}/${completedAt.year}'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        SizedBox(width: 4),
        Text(
          '$label: $value',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[700],
          ),
        ),
      ],
    );
  }
}
