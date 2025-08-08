import 'package:flutter/material.dart';
import 'dart:async';
import '../services/exam_service.dart';

class ExamDetailPage extends StatefulWidget {
  final String examId;

  const ExamDetailPage({Key? key, required this.examId}) : super(key: key);

  @override
  _ExamDetailPageState createState() => _ExamDetailPageState();
}

class _ExamDetailPageState extends State<ExamDetailPage> {
  Map<String, dynamic>? _exam;
  List<Map<String, dynamic>> _answers = [];
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _examStarted = true;
  bool _examFinished = false;
  Timer? _timer;
  int _remainingTimeInSeconds = 0;
  int _currentQuestionIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadExam();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadExam() async {
    try {
      final exam = await ExamService.getExamDetail(widget.examId);
      setState(() {
        _exam = exam;
        _isLoading = false;
        _remainingTimeInSeconds = (exam['duration'] ?? 0) * 60;
        _answers = List.generate(
          (exam['questions'] as List).length,
          (index) => {'questionId': exam['questions'][index]['_id'], 'answer': null},
        );
      });
      
      // Timer'ı otomatik başlat
      _startTimer();
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sınav yüklenirken hata oluştu: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_remainingTimeInSeconds > 0) {
        setState(() {
          _remainingTimeInSeconds--;
        });
      } else {
        _submitExam();
      }
    });
  }

  Future<bool> _showExitConfirmation() async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.warning, color: Colors.orange[600]),
                SizedBox(width: 8),
                Text(
                  'Sınav Çıkışı',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: Text(
              'Sınavı yarıda bırakmak istediğinize emin misiniz? Cevaplarınız kaydedilmeyecek.',
              style: TextStyle(
                fontSize: 16,
                height: 1.4,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  'İptal',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 16,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  _timer?.cancel(); // Timer'ı durdur
                  Navigator.of(context).pop(true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red[600],
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  'Çık',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _selectAnswer(String answer) {
    setState(() {
      _answers[_currentQuestionIndex]['answer'] = answer;
    });
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < (_exam!['questions'] as List).length - 1) {
      setState(() {
        _currentQuestionIndex++;
      });
    }
  }

  void _previousQuestion() {
    if (_currentQuestionIndex > 0) {
      setState(() {
        _currentQuestionIndex--;
      });
    }
  }

  Future<void> _submitExam() async {
    if (_isSubmitting) return;
    
    setState(() {
      _isSubmitting = true;
    });

    _timer?.cancel();

    try {
      final duration = (_exam!['duration'] * 60) - _remainingTimeInSeconds;
      final result = await ExamService.submitExam(widget.examId, _answers, duration);
      
      setState(() {
        _examFinished = true;
        _isSubmitting = false;
      });

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: Text('Sınav Tamamlandı!'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 60,
                ),
                SizedBox(height: 16),
                Text(
                  'Puanınız: ${result['score']} / ${result['total']}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Başarı oranınız: %${((result['score'] / result['total']) * 100).toInt()}',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                },
                child: Text('Tamam'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isSubmitting = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sınav gönderilirken hata oluştu: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          title: Text('Sınav Yükleniyor...'),
          backgroundColor: Colors.grey[50],
          foregroundColor: Colors.black87,
          elevation: 0,
        ),
        body: Center(
          child: CircularProgressIndicator(
            color: Colors.blue[600],
            strokeWidth: 3,
          ),
        ),
      );
    }

    if (_exam == null) {
      return Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          title: Text('Hata'),
          backgroundColor: Colors.grey[50],
          foregroundColor: Colors.black87,
          elevation: 0,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 80,
                color: Colors.red[400],
              ),
              SizedBox(height: 16),
              Text(
                'Sınav yüklenemedi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.red[600],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return WillPopScope(
      onWillPop: () async {
        if (_examStarted && !_examFinished && !_isSubmitting) {
          return await _showExitConfirmation();
        }
        return true; // Sınav bitmişse veya başlamamışsa normal çıkış
      },
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          title: Text(
            _exam!['title'] ?? 'Sınav',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
          ),
          backgroundColor: Colors.grey[50],
          foregroundColor: Colors.black87,
          elevation: 0,
          actions: _examStarted && !_examFinished
              ? [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Center(
                      child: Text(
                        _formatTime(_remainingTimeInSeconds),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _remainingTimeInSeconds < 300 ? Colors.red : Colors.black87,
                        ),
                      ),
                    ),
                  ),
                ]
              : null,
        ),
        body: _examFinished
            ? _buildExamFinished()
            : _buildExamQuestions(),
        bottomNavigationBar: _examStarted && !_examFinished
            ? _buildNavigationBar()
            : null,
      ),
    );
  }

  Widget _buildExamQuestions() {
    final questions = _exam!['questions'] as List;
    final currentQuestion = questions[_currentQuestionIndex];
    
    return Padding(
      padding: EdgeInsets.all(20.0),
      child: Column(
        children: [
          // Soru Numarası ve İlerleme
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Text(
                  'Soru ${_currentQuestionIndex + 1} / ${questions.length}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                Spacer(),
                Container(
                  width: 100,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (_currentQuestionIndex + 1) / questions.length,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue[600],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20),
          
          // Soru
          Expanded(
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(24),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currentQuestion['text'] ?? 'Soru metni yok',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: 24),
                  
                  // Seçenekler
                  Expanded(
                    child: ListView.builder(
                      itemCount: (currentQuestion['options'] as List? ?? []).length,
                      itemBuilder: (context, index) {
                        final option = currentQuestion['options'][index];
                        final isSelected = _answers[_currentQuestionIndex]['answer'] == option;
                        
                        return Container(
                          margin: EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.blue[50] : Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? Colors.blue[600]! : Colors.grey[300]!,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _selectAnswer(option),
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected ? Colors.blue[600] : Colors.transparent,
                                        border: Border.all(
                                          color: isSelected ? Colors.blue[600]! : Colors.grey[400]!,
                                          width: 2,
                                        ),
                                      ),
                                      child: isSelected
                                          ? Icon(
                                              Icons.check,
                                              color: Colors.white,
                                              size: 16,
                                            )
                                          : null,
                                    ),
                                    SizedBox(width: 16),
                                    Expanded(
                                      child: Text(
                                        option,
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationBar() {
    final questions = _exam!['questions'] as List;
    final isLastQuestion = _currentQuestionIndex == questions.length - 1;
    final hasAnswer = _answers[_currentQuestionIndex]['answer'] != null;
    
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentQuestionIndex > 0)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _previousQuestion,
                icon: Icon(Icons.arrow_back),
                label: Text('Önceki'),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(color: Colors.grey[400]!),
                ),
              ),
            ),
          
          if (_currentQuestionIndex > 0) SizedBox(width: 16),
          
          Expanded(
            child: ElevatedButton.icon(
              onPressed: isLastQuestion
                  ? (_isSubmitting ? null : _submitExam)
                  : _nextQuestion,
              icon: _isSubmitting
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(isLastQuestion ? Icons.send : Icons.arrow_forward),
              label: Text(
                _isSubmitting
                    ? 'Gönderiliyor...'
                    : isLastQuestion
                        ? 'Sınavı Bitir'
                        : 'Sonraki',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[600],
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExamFinished() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 80,
          ),
          SizedBox(height: 16),
          Text(
            'Sınav Tamamlandı!',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Sonucunuz kaydedildi',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}
