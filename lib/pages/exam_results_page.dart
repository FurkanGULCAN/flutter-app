import 'package:flutter/material.dart';
import '../services/exam_service.dart';

class ExamResultsPage extends StatefulWidget {
  @override
  _ExamResultsPageState createState() => _ExamResultsPageState();
}

class _ExamResultsPageState extends State<ExamResultsPage> {
  List<Map<String, dynamic>> _results = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  Future<void> _loadResults() async {
    try {
      final results = await ExamService.getUserResults();
      setState(() {
        _results = results;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          'Sınav Sonuçlarım',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.grey[50],
        foregroundColor: Colors.black87,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black87),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: Colors.blue[600],
                strokeWidth: 3,
              ),
            )
          : _results.isEmpty
              ? _buildEmptyState()
              : _buildResultsList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.assessment_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          SizedBox(height: 16),
          Text(
            'Henüz sınav sonucunuz yok',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Sınavlara katıldığınızda sonuçlarınız burada görünecek',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildResultsList() {
    return RefreshIndicator(
      onRefresh: _loadResults,
      color: Colors.blue[600],
      child: ListView.builder(
        padding: EdgeInsets.all(20.0),
        itemCount: _results.length,
        itemBuilder: (context, index) {
          final result = _results[index];
          final exam = result['exam'];
          final score = result['score'] ?? 0;
          final duration = result['duration'] ?? 0;
          final completedAt = DateTime.tryParse(result['completedAt'] ?? '');
          final answers = result['answers'] as List? ?? [];
          
          // Toplam soru sayısını hesapla (answers listesinden)
          final totalQuestions = answers.length;
          final successRate = totalQuestions > 0 ? (score / totalQuestions * 100) : 0;
          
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
                  // Başlık ve Durum
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: successRate >= 50 ? Colors.green[100] : Colors.red[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          successRate >= 50 ? Icons.check_circle : Icons.cancel,
                          color: successRate >= 50 ? Colors.green[600] : Colors.red[600],
                          size: 24,
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              exam?['title'] ?? 'İsimsiz Sınav',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            SizedBox(height: 4),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: successRate >= 50 ? Colors.green[50] : Colors.red[50],
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                successRate >= 50 ? 'BAŞARILI' : 'BAŞARISIZ',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: successRate >= 50 ? Colors.green[600] : Colors.red[600],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$score/$totalQuestions',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: successRate >= 50 ? Colors.green[600] : Colors.red[600],
                            ),
                          ),
                          Text(
                            '%${successRate.toInt()}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  
                  SizedBox(height: 16),
                  
                  // İlerleme Çubuğu
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: successRate / 100,
                      child: Container(
                        decoration: BoxDecoration(
                          color: successRate >= 50 ? Colors.green[600] : Colors.red[600],
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  
                  SizedBox(height: 16),
                  
                  // Detaylar
                  Row(
                    children: [
                      Expanded(
                        child: _buildDetailItem(
                          Icons.timer,
                          'Süre',
                          '${duration ~/ 60}:${(duration % 60).toString().padLeft(2, '0')}',
                        ),
                      ),
                      Expanded(
                        child: _buildDetailItem(
                          Icons.help_outline,
                          'Soru',
                          '$totalQuestions adet',
                        ),
                      ),
                      Expanded(
                        child: _buildDetailItem(
                          Icons.calendar_today,
                          'Tarih',
                          completedAt != null 
                              ? '${completedAt.day}/${completedAt.month}/${completedAt.year}'
                              : 'Bilinmiyor',
                        ),
                      ),
                    ],
                  ),
                  
                  // Doğru/Yanlış Sayıları
                  if (totalQuestions > 0) ...[
                    SizedBox(height: 16),
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Icon(Icons.check_circle, color: Colors.green[600], size: 20),
                                SizedBox(width: 8),
                                Text(
                                  'Doğru: $score',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.green[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Row(
                              children: [
                                Icon(Icons.cancel, color: Colors.red[600], size: 20),
                                SizedBox(width: 8),
                                Text(
                                  'Yanlış: ${totalQuestions - score}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.red[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String title, String value) {
    return Column(
      children: [
        Icon(
          icon,
          color: Colors.grey[600],
          size: 20,
        ),
        SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}
