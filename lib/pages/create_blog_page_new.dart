import 'package:flutter/material.dart';
import '../services/blog_service.dart';

class CreateBlogPage extends StatefulWidget {
  final Map<String, dynamic>? blog; // Düzenlenecek blog (opsiyonel)
  
  const CreateBlogPage({Key? key, this.blog}) : super(key: key);
  
  @override
  _CreateBlogPageState createState() => _CreateBlogPageState();
}

class _CreateBlogPageState extends State<CreateBlogPage> {
  final BlogService _blogService = BlogService();
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  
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
      _contentController.text = widget.blog!['content'] ?? '';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _saveBlog() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isCreating = true;
      });

      try {
        Map<String, dynamic> response;
        
        if (_isEditing) {
          // Blog güncelle
          response = await _blogService.updateBlog(
            id: widget.blog!['id'],
            title: _titleController.text.trim(),
            content: _contentController.text.trim(),
            tags: [],
          );
        } else {
          // Yeni blog oluştur
          response = await _blogService.createBlog(
            title: _titleController.text.trim(),
            content: _contentController.text.trim(),
            tags: [],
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Blog Yazısını Düzenle' : 'Blog Yazısı Oluştur',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey[800]!,
          ),
        ),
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
                // Başlık Alanı
                Text(
                  'Blog Başlığı',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600]!,
                  ),
                ),
                SizedBox(height: 8),
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    hintText: 'Blog yazınızın başlığını girin',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[600]!, width: 2),
                    ),
                    prefixIcon: Icon(Icons.title, color: Colors.grey[600]!),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Lütfen blog başlığı girin';
                    }
                    return null;
                  },
                ),
                
                SizedBox(height: 20),
                
                // İçerik Alanı
                Text(
                  'Blog İçeriği',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600]!,
                  ),
                ),
                SizedBox(height: 8),
                TextFormField(
                  controller: _contentController,
                  maxLines: 10,
                  decoration: InputDecoration(
                    hintText: 'Blog yazınızın içeriğini buraya yazın...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[600]!, width: 2),
                    ),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Lütfen blog içeriği girin';
                    }
                    if (value.length < 50) {
                      return 'Blog içeriği en az 50 karakter olmalı';
                    }
                    return null;
                  },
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
  }
}
