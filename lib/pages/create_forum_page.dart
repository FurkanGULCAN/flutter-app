import 'package:flutter/material.dart';
import '../services/forum_service.dart';

class CreateForumPage extends StatefulWidget {
  final List<Map<String, String>>? categories;

  const CreateForumPage({Key? key, this.categories}) : super(key: key);

  @override
  State<CreateForumPage> createState() => _CreateForumPageState();
}

class _CreateForumPageState extends State<CreateForumPage> {
  final ForumService _forumService = ForumService();
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _tagController = TextEditingController();
  String? _selectedCategoryId;
  bool _isLoading = false;
  bool _categoriesLoading = false; // Debug için false yaptık
  List<String> _tags = [];
  List<Map<String, dynamic>> _categories = [];

  // Default kategoriler (fallback olarak)
  List<Map<String, dynamic>> get _defaultCategories => [
    {'_id': '1', 'name': 'Genel'},
    {'_id': '2', 'name': 'Teknoloji'},
    {'_id': '3', 'name': 'Programlama'},
    {'_id': '4', 'name': 'Mobil Geliştirme'},
    {'_id': '5', 'name': 'Web Geliştirme'},
    {'_id': '6', 'name': 'Oyun Geliştirme'},
    {'_id': '7', 'name': 'Veri Bilimi'},
    {'_id': '8', 'name': 'AI/ML'},
    {'_id': '9', 'name': 'DevOps'},
    {'_id': '10', 'name': 'Diğer'},
  ];

  @override
  void initState() {
    super.initState();
    print('CreateForumPage initState çağrıldı');
    
    // Test için kategorileri sabit ekleyelim
    _categories = [
      {'_id': '1', 'name': 'Test Kategori 1'},
      {'_id': '2', 'name': 'Test Kategori 2'},
      {'_id': '3', 'name': 'Test Kategori 3'},
    ];
    
    // İlk kategoriyi otomatik seç
    if (_categories.isNotEmpty) {
      _selectedCategoryId = _categories[0]['_id']?.toString();
      print('İlk test kategorisi seçildi: ${_categories[0]['name']}');
    }
    
    print('Test kategorileri eklendi: ${_categories.length} kategori');
    
    // Sonra backend'den kategorileri yükle
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    print('_loadCategories başladı, _categoriesLoading: $_categoriesLoading');
    try {
      print('Backend kategorileri yükleniyor...');
      final response = await _forumService.getCategories();
      print('Kategori servisi yanıtı: $response');
      
      if (response['success'] == true && response['data'] != null) {
        setState(() {
          _categories = List<Map<String, dynamic>>.from(response['data']);
          _categoriesLoading = false;
          
          // İlk kategoriyi otomatik seç
          if (_categories.isNotEmpty) {
            _selectedCategoryId = _categories[0]['_id']?.toString() ?? _categories[0]['id']?.toString();
            print('İlk kategori otomatik seçildi: ${_categories[0]['name']} (ID: $_selectedCategoryId)');
          }
        });
        print('Backend\'den ${_categories.length} kategori yüklendi: $_categories');
      } else {
        print('Backend kategorileri yüklenemedi, default kategoriler kullanılıyor');
      }
    } catch (e) {
      print('Kategori yükleme hatası: $e - default kategoriler kullanılıyor');
    }
    print('_loadCategories tamamlandı, kategori sayısı: ${_categories.length}');
  }

  // Kullanılacak kategoriler - artık dinamik
  List<Map<String, dynamic>> get _availableCategories {
    print('_availableCategories getter çağrıldı, _categories.length: ${_categories.length}');
    return _categories;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  void _addTag(String tag) {
    if (tag.trim().isNotEmpty && !_tags.contains(tag.trim()) && _tags.length < 5) {
      setState(() {
        _tags.add(tag.trim());
        _tagController.clear();
      });
    }
  }

  void _removeTag(String tag) {
    setState(() {
      _tags.remove(tag);
    });
  }

  Widget _buildTagsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Etiketler',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 8),
        TextFormField(
          controller: _tagController,
          decoration: InputDecoration(
            hintText: 'Etiket ekle (En fazla 5 etiket)',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onFieldSubmitted: _addTag,
          enabled: _tags.length < 5,
        ),
        SizedBox(height: 12),
        if (_tags.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _tags.map((tag) {
              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.grey[600]!, Colors.grey[700]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _removeTag(tag),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tag,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        SizedBox(height: 4),
        Text(
          '${_tags.length}/5 etiket',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  void _saveForum() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lütfen bir kategori seçiniz')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Backend'e gönderilecek veri
      final forumData = {
        'title': _titleController.text,
        'content': _contentController.text,
        'categoryId': _selectedCategoryId,
        'tags': _tags, // Etiketler array olarak gönderiliyor
      };

      print('Forum verisi gönderiliyor: $forumData');
      
      // Forum servisi ile konu oluştur
      final response = await _forumService.createTopic(forumData);
      
      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Forum konusu başarıyla oluşturuldu!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Konu oluşturulamadı'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hata: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    print('Build çağrıldı: _categoriesLoading=$_categoriesLoading, kategoriler=${_categories.length}');
    return Scaffold(
      appBar: AppBar(
        title: Text('Yeni Forum Konusu'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 1,
        shadowColor: Colors.grey.withOpacity(0.2),
      ),
      body: Container(
        color: Colors.white,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Başlık
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextFormField(
                        controller: _titleController,
                        decoration: InputDecoration(
                          labelText: 'Konu Başlığı',
                          prefixIcon: Icon(Icons.title, color: Colors.grey[600]),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.transparent,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Lütfen başlık giriniz';
                          }
                          return null;
                        },
                      ),
                    ),
                    SizedBox(height: 16),

                    // Kategori Seçimi
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: DropdownButtonFormField<String>(
                        value: _selectedCategoryId,
                        decoration: InputDecoration(
                          labelText: 'Kategori',
                          prefixIcon: Icon(Icons.category, color: Colors.grey[600]),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.transparent,
                        ),
                        items: _categories.isEmpty 
                          ? [
                              DropdownMenuItem<String>(
                                value: 'loading',
                                child: Text('Kategoriler yükleniyor...'),
                              )
                            ]
                          : _categories.map<DropdownMenuItem<String>>((category) {
                              print('Kategori item oluşturuluyor: ${category['name']}');
                              return DropdownMenuItem<String>(
                                value: category['_id']?.toString() ?? category['id']?.toString() ?? '${category['name']}',
                                child: Text(category['name'] ?? 'İsimsiz Kategori'),
                              );
                            }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedCategoryId = newValue;
                          });
                        },
                        validator: (value) {
                          if (value == null || value == 'loading') {
                            return 'Lütfen kategori seçiniz';
                          }
                          return null;
                        },
                      ),
                    ),
                    SizedBox(height: 16),

                    // İçerik
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextFormField(
                        controller: _contentController,
                        maxLines: 8,
                        decoration: InputDecoration(
                          labelText: 'İçerik',
                          prefixIcon: Padding(
                            padding: EdgeInsets.only(bottom: 100),
                            child: Icon(Icons.edit, color: Colors.grey[600]),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.transparent,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Lütfen içerik giriniz';
                          }
                          return null;
                        },
                      ),
                    ),
                    SizedBox(height: 16),

                    // Etiketler Bölümü
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      padding: EdgeInsets.all(16),
                      child: _buildTagsSection(),
                    ),
                    SizedBox(height: 24),

                    // Kaydet Butonu
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.green[600]!, Colors.green[700]!],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.withOpacity(0.3),
                            spreadRadius: 1,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _saveForum,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                'Forum Konusu Oluştur',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
