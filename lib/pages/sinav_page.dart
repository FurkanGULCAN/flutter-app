import 'package:flutter/material.dart';
import '../services/forum_service.dart';

class SinavPage extends StatefulWidget {
  @override
  _SinavPageState createState() => _SinavPageState();
}

class _SinavPageState extends State<SinavPage> {
  List<dynamic> _quizzes = [];
  bool _isLoading = true;
  String? _error;
  int? _selectedOption;
  int _currentQuizIndex = 0;
  bool? _isCorrect;
  String? _explanation;

  @override
  void initState() {
    super.initState();
    _loadQuizzes();
  }

  Future<void> _loadQuizzes() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await ForumService().getAllQuizzes();
      setState(() {
        _quizzes = response ?? [];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Sorular yüklenemedi: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _checkAnswer(int selected) async {
    setState(() {
      _selectedOption = selected;
    });
    try {
      final quiz = _quizzes[_currentQuizIndex];
      final response = await ForumService().checkQuizAnswer(quiz['_id'], selected);
      setState(() {
        _isCorrect = response['correct'] == true;
        _explanation = response['explanation'] ?? '';
      });
    } catch (e) {
      setState(() {
        _isCorrect = null;
        _explanation = 'Cevap kontrol edilemedi: $e';
      });
    }
  }

  void _nextQuiz() {
    setState(() {
      _currentQuizIndex++;
      _selectedOption = null;
      _isCorrect = null;
      _explanation = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Sınav'),
        backgroundColor: Color(0xFF6366F1),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _quizzes.isEmpty
                  ? Center(child: Text('Hiç soru yok.'))
                  : _buildQuizContent(),
    );
  }

  Widget _buildQuizContent() {
    final quiz = _quizzes[_currentQuizIndex];
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Soru ${_currentQuizIndex + 1}/${_quizzes.length}',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF6366F1)),
          ),
          SizedBox(height: 18),
          Text(
            quiz['question'] ?? '',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 24),
          ...List.generate(quiz['options']?.length ?? 0, (i) {
            final option = quiz['options'][i];
            final isSelected = _selectedOption == i;
            return Card(
              color: isSelected ? ( _isCorrect == null ? Color(0xFF6366F1).withOpacity(0.12) : (_isCorrect! ? Colors.green[100] : Colors.red[100]) ) : Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                title: Text(option, style: TextStyle(fontSize: 16)),
                trailing: isSelected && _isCorrect != null
                    ? Icon(_isCorrect! ? Icons.check_circle : Icons.cancel, color: _isCorrect! ? Colors.green : Colors.red)
                    : null,
                onTap: _isCorrect == null ? () => _checkAnswer(i) : null,
              ),
            );
          }),
          SizedBox(height: 24),
          if (_explanation != null && _explanation!.isNotEmpty)
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Text(_explanation!, style: TextStyle(fontSize: 15, color: Colors.grey[700])),
            ),
          SizedBox(height: 24),
          if (_isCorrect != null && _currentQuizIndex < _quizzes.length - 1)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _nextQuiz,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('Sonraki Soru'),
              ),
            ),
          if (_isCorrect != null && _currentQuizIndex == _quizzes.length - 1)
            Center(
              child: Text('Sınav bitti!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green[700])),
            ),
        ],
      ),
    );
  }
}
