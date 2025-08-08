import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/blog_service.dart';

class CreateBlogPage extends StatefulWidget {
  final Map<String, dynamic>? blog; // Düzenlenecek blog (opsiyonel)
  
  const CreateBlogPage({Key?                           onPressed: () async {
                            // Image picker geçici olarak devre dışı
                            /*
                            final picked = await _picker.pickImage(source: ImageSource.gallery);
                            if (picked != null) {
                              setState(() {
                                if (kIsWeb) {
                                  _selectedFile = picked;
                                } else {
                                  _selectedFile = File(picked.path);
                                }
                              });
                            }
                            */log}) : super(key: key);
  
  @override
  _CreateBlogPageState createState() => _CreateBlogPageState();
}

class _CreateBlogPageState extends State<CreateBlogPage> {
  // final ImagePicker _picker = ImagePicker(); // Geçici olarak kaldırıldı
  dynamic _selectedFile; // File (mobil) veya XFile (web)
  final BlogService _blogService = BlogService();
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _excerptController = TextEditingController();
  final _contentController = TextEditingController();
  String? _selectedCategory;
  String? _selectedStatus;
  final _urlController = TextEditingController();
  String? _uploadedFileUrl;
  bool _isCreating = false;
  bool get _isEditing => widget.blog != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _loadBlogData();
    }
  }

  void _loadBlogData() {
    if (widget.blog != null) {
      _titleController.text = widget.blog!['title'] ?? '';
      _excerptController.text = widget.blog!['excerpt'] ?? '';
      _contentController.text = widget.blog!['content'] ?? '';
      _selectedCategory = widget.blog!['category'] ?? null;
      _selectedStatus = widget.blog!['status'] ?? 'draft';
      _urlController.text = widget.blog!['url'] ?? '';
      _uploadedFileUrl = widget.blog!['featuredImage'] ?? null;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _excerptController.dispose();
    _contentController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _saveBlog() async {
    if (_formKey.currentState!.validate()) {
      // Başlık ve içerik zorunlu alan kontrolü
      if (_titleController.text.trim().isEmpty || _contentController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Başlık ve içerik alanları zorunludur!'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        return;
      }
      setState(() { _isCreating = true; });
      try {
        Map<String, dynamic> response;
        if (_isEditing) {
          response = await _blogService.updateBlog(
            id: widget.blog!['id'],
            title: _titleController.text.trim(),
            content: _contentController.text.trim(),
            excerpt: _excerptController.text.trim(),
            category: _selectedCategory ?? 'Genel',
            status: _selectedStatus,
            featuredImage: _uploadedFileUrl,
          );
        } else {
          response = await _blogService.createBlog(
            title: _titleController.text.trim(),
            content: _contentController.text.trim(),
            excerpt: _excerptController.text.trim(),
            category: _selectedCategory ?? 'Genel',
            status: _selectedStatus,
            featuredImage: _uploadedFileUrl,
          );
        }

        if (response['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_isEditing 
                ? 'Blog yazısı başarıyla güncellendi!' 
                : 'Blog yazısı başarıyla oluşturuldu!'),
              backgroundColor: Colors.grey[600]!,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
          Navigator.pop(context, true); // Blog oluşturuldu/güncellendi bilgisi ile geri dön
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message'] ?? (_isEditing 
                ? 'Blog güncellenirken hata oluştu' 
                : 'Blog oluşturulurken hata oluştu')),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      } finally {
        setState(() {
          _isCreating = false;
        });
      }
    }
  }

  Future<void> _uploadFile() async {
    if (_selectedFile == null) return;
    Map<String, dynamic> response;
    if (kIsWeb) {
      response = await _blogService.uploadFileWeb(_selectedFile!);
    } else {
      response = await _blogService.uploadFile(_selectedFile!);
    }
    if (response['success'] == true && response['url'] != null) {
      setState(() {
        _uploadedFileUrl = response['url'];
        _selectedFile = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Dosya başarıyla yüklendi'), backgroundColor: Colors.green),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Dosya yüklenemedi'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Blog Yazısını Düzenle' : 'Blog Yazısı Oluştur'),
        backgroundColor: Colors.white,
        iconTheme: IconThemeData(color: Colors.grey[800]!),
        elevation: 2,
        surfaceTintColor: Colors.white,
      ),
      body: Container(
        color: Colors.white,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Başlık
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Başlık',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: Icon(Icons.title, color: Colors.grey[600]),
                  ),
                  validator: (value) => value == null || value.isEmpty ? 'Başlık zorunlu' : null,
                ),
                SizedBox(height: 16),
                // Kısa özet (opsiyonel)
                TextFormField(
                  controller: _excerptController,
                  decoration: InputDecoration(
                    labelText: 'Kısa Özet',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: Icon(Icons.short_text, color: Colors.grey[600]),
                  ),
                  maxLines: 2,
                  // validator kaldırıldı
                ),
                SizedBox(height: 16),
                // İçerik
                TextFormField(
                  controller: _contentController,
                  decoration: InputDecoration(
                    labelText: 'İçerik',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: Icon(Icons.article, color: Colors.grey[600]),
                  ),
                  maxLines: 8,
                  validator: (value) => value == null || value.isEmpty ? 'İçerik zorunlu' : null,
                ),
                SizedBox(height: 16),
                // Kategori
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  items: [
                    DropdownMenuItem<String>(
                      value: 'Haber',
                      child: Text('Haber'),
                    ),
                    DropdownMenuItem<String>(
                      value: 'Duyuru',
                      child: Text('Duyuru'),
                    ),
                  ],
                  onChanged: (val) => setState(() => _selectedCategory = val),
                  decoration: InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: Icon(Icons.category, color: Colors.grey[600]),
                  ),
                  // validator kaldırıldı, kategori opsiyonel
                ),
                SizedBox(height: 16),
                // Durum
                FutureBuilder<Map<String, dynamic>>(
                  future: _blogService.getBlogStatusOptions(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(child: CircularProgressIndicator());
                    }
                    List statusOptions = snapshot.data?['data'] ?? [
                      {'value': 'draft', 'label': 'Taslak'},
                      {'value': 'published', 'label': 'Yayında'},
                    ];
                    // Backend'den gelenlerde 'Yayınlandı' varsa 'Yayında' olarak değiştir
                    statusOptions = statusOptions.map((opt) {
                      if (opt['value'] == 'published') {
                        return {'value': 'published', 'label': 'Yayında'};
                      }
                      return opt;
                    }).toList();
                    return DropdownButtonFormField<String>(
                      value: _selectedStatus,
                      items: statusOptions.map<DropdownMenuItem<String>>((opt) {
                        return DropdownMenuItem<String>(
                          value: opt['value'],
                          child: Text(opt['label']),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedStatus = val),
                      decoration: InputDecoration(
                        labelText: 'Durum',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: Icon(Icons.check_circle, color: Colors.grey[600]),
                      ),
                      // validator kaldırıldı, durum opsiyonel
                    );
                  },
                ),
                SizedBox(height: 16),
                // Dosya yükle
                _uploadedFileUrl != null
                  ? Column(
                      children: [
                        Image.network(_uploadedFileUrl!, height: 120),
                        TextButton.icon(
                          icon: Icon(Icons.delete, color: Colors.red),
                          label: Text('Resmi Kaldır'),
                          onPressed: () => setState(() => _uploadedFileUrl = null),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        _selectedFile != null
                          ? (kIsWeb
                              ? Image.network(_selectedFile!.path, height: 120)
                              : Image.file(_selectedFile!, height: 120))
                          : SizedBox.shrink(),
                        ElevatedButton.icon(
                          icon: Icon(Icons.upload_file),
                          label: Text('Dosya Seç'),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey),
                          onPressed: () async {
                            final picked = await _picker.pickImage(source: ImageSource.gallery);
                            if (picked != null) {
                              setState(() {
                                if (kIsWeb) {
                                  _selectedFile = picked;
                                } else {
                                  _selectedFile = File(picked.path);
                                }
                              });
                              await _uploadFile();
                            }
                          },
                        ),
                      ],
                    ),
                SizedBox(height: 16),
                // URL
                TextFormField(
                  controller: _urlController,
                  decoration: InputDecoration(
                    labelText: 'URL',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: Icon(Icons.link, color: Colors.grey[600]),
                  ),
                  // validator kaldırıldı, url opsiyonel
                ),
                SizedBox(height: 30),
                // Kaydet Butonu
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isCreating ? null : _saveBlog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 3,
                    ),
                    child: _isCreating
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                _isEditing ? 'Güncelleniyor...' : 'Oluşturuluyor...',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.save, color: Colors.white),
                              SizedBox(width: 8),
                              Text(
                                _isEditing ? 'Blog Güncelle' : 'Blog Oluştur',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  // Dosya yükleme fonksiyonu placeholder olarak kaldırıldı
  }
}
