import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
// import 'package:image_picker/image_picker.dart';  // Temporarily disabled
import '../services/blog_service.dart';

class CreateBlogPage extends StatefulWidget {
  final Map<String, dynamic>? blog; // Düzenlenecek blog (opsiyonel)
  
  const CreateBlogPage({Key? key, this.blog}) : super(key: key);
  
  @override
  _CreateBlogPageState createState() => _CreateBlogPageState();
}

class _CreateBlogPageState extends State<CreateBlogPage> {
  // XFile? _selectedFile; // Seçilen görsel dosyası - Temporarily disabled
  final BlogService _blogService = BlogService();
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _excerptController = TextEditingController();
  final _contentController = TextEditingController();
  final _urlController = TextEditingController();
  final _tagsController = TextEditingController();
  String? _selectedCategory = 'Haber';
  String? _selectedStatus = 'Taslak';
  bool _isLoading = false;
  String? _uploadedImageUrl;

  final List<String> _categories = ['Haber', 'Duyuru'];
  final List<String> _statusOptions = ['Taslak', 'Yayında'];

  @override
  void initState() {
    super.initState();
    if (widget.blog != null) {
      _populateFields();
    }
  }

  void _populateFields() {
    final blog = widget.blog!;
    _titleController.text = blog['title'] ?? '';
    _excerptController.text = blog['excerpt'] ?? '';
    _contentController.text = blog['content'] ?? '';
    _urlController.text = blog['featuredImage'] ?? '';
    _tagsController.text = (blog['tags'] as List?)?.join(', ') ?? '';
    _selectedCategory = blog['category'] ?? 'Haber';
    _selectedStatus = blog['status'] == 'published' ? 'Yayında' : 'Taslak';
    _uploadedImageUrl = blog['featuredImage'];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          widget.blog == null ? 'Blog Oluştur' : 'Blog Düzenle',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.grey[50],
        foregroundColor: Colors.black87,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black87),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Form başlığı
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue[600],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.article_outlined, color: Colors.white, size: 24),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.blog == null ? 'Yeni Blog Oluştur' : 'Blog Düzenle',
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Tüm alanları doldurun ve içeriğinizi paylaşın',
                            style: TextStyle(
                              color: Colors.black.withOpacity(0.7),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32),

              // Başlık
              _buildSectionTitle('📝 Başlık'),
              SizedBox(height: 8),
              _buildTextField(
                controller: _titleController,
                hintText: 'Çekici ve açıklayıcı bir başlık girin',
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Başlık gereklidir';
                  }
                  if (value.length < 5) {
                    return 'Başlık en az 5 karakter olmalı';
                  }
                  return null;
                },
              ),
              SizedBox(height: 24),

              // Kısa Özet
              _buildSectionTitle('📄 Kısa Özet'),
              SizedBox(height: 8),
              _buildTextField(
                controller: _excerptController,
                hintText: 'Blog içeriğinin kısa özetini yazın (150-200 karakter önerilir)',
                maxLines: 3,
                onChanged: (value) {
                  setState(() {}); // Karakter sayacını güncelle
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Özet gereklidir';
                  }
                  if (value.length < 20) {
                    return 'Özet en az 20 karakter olmalı';
                  }
                  return null;
                },
              ),
              SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_excerptController.text.length} karakter',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 12,
                    ),
                  ),
                  if (_excerptController.text.length > 200)
                    Text(
                      'Önerilen sınır aşıldı',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
              SizedBox(height: 24),

              // İçerik
              _buildSectionTitle('📖 İçerik'),
              SizedBox(height: 8),
              _buildTextField(
                controller: _contentController,
                hintText: 'Blog içeriğinizi buraya yazın. Detaylı ve bilgilendirici olmasına özen gösterin.',
                maxLines: 12,
                onChanged: (value) {
                  setState(() {}); // Karakter sayacını güncelle
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'İçerik gereklidir';
                  }
                  if (value.length < 50) {
                    return 'İçerik en az 50 karakter olmalı';
                  }
                  return null;
                },
              ),
              SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_contentController.text.length} karakter',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '${(_contentController.text.length / 250).ceil()} dakika okuma',
                    style: TextStyle(
                      color: Colors.blue[400],
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 32),

              // Kategori ve Durum seçimi
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('⚙️ Blog Ayarları'),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kategori',
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 8),
                              _buildDropdown(
                                value: _selectedCategory,
                                items: _categories,
                                onChanged: (value) {
                                  setState(() {
                                    _selectedCategory = value;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Durum',
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 8),
                              _buildDropdown(
                                value: _selectedStatus,
                                items: _statusOptions,
                                onChanged: (value) {
                                  setState(() {
                                    _selectedStatus = value;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue[400], size: 16),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Taslak olarak kaydettiğiniz bloglar sadece size görünür',
                            style: TextStyle(
                              color: Colors.black.withOpacity(0.6),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32),

              // Görsel Yükleme Bölümü
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('🖼️ Öne Çıkan Görsel'),
                    SizedBox(height: 8),
                    Text(
                      'Blog için bir kapak görseli seçin veya URL girin',
                      style: TextStyle(
                        color: Colors.black.withOpacity(0.7),
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(height: 16),
                    _buildFileUploadSection(),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: Divider(color: Colors.grey.withOpacity(0.3))),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'veya',
                            style: TextStyle(
                              color: Colors.black.withOpacity(0.5),
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: Colors.grey.withOpacity(0.3))),
                      ],
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Görsel URL\'i',
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 8),
                    _buildTextField(
                      controller: _urlController,
                      hintText: 'https://example.com/image.jpg',
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32),

              // Etiketler Bölümü
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('🏷️ Etiketler'),
                    SizedBox(height: 8),
                    Text(
                      'Blogunuzun keşfedilebilirliğini artırmak için etiketler ekleyin',
                      style: TextStyle(
                        color: Colors.black.withOpacity(0.7),
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(height: 16),
                    _buildTextField(
                      controller: _tagsController,
                      hintText: 'teknoloji, web geliştirme, flutter, mobil',
                    ),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.help_outline, color: Colors.orange[400], size: 16),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Etiketleri virgülle ayırın. Örnek: teknoloji, yazılım, flutter',
                            style: TextStyle(
                              color: Colors.black.withOpacity(0.6),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 40),

              // Kaydet Butonu
              Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    colors: [Colors.blue[600]!, Colors.blue[700]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue[600]!.withOpacity(0.3),
                      blurRadius: 20,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _saveBlog,
                  icon: _isLoading 
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(widget.blog == null ? Icons.publish : Icons.update, size: 20),
                  label: Text(
                    _isLoading 
                      ? 'İşlem yapılıyor...' 
                      : widget.blog == null ? 'Blog Yayınla' : 'Değişiklikleri Kaydet',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: Colors.black87,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    int maxLines = 1,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: TextStyle(color: Colors.black87),
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.black.withOpacity(0.5)),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.withOpacity(0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.withOpacity(0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue[600]!, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red, width: 2),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      validator: validator,
    );
  }

  Widget _buildDropdown({
    required String? value,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.3)),
      ),
      child: DropdownButtonFormField<String>(
        value: value,
        style: TextStyle(color: Colors.black87),
        dropdownColor: Colors.white,
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        items: items.map((String item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(
              item,
              style: TextStyle(color: Colors.black87),
            ),
          );
        }).toList(),
        onChanged: onChanged,
        icon: Icon(Icons.arrow_drop_down, color: Colors.black.withOpacity(0.7)),
      ),
    );
  }

  Widget _buildFileUploadSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.3)),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            if (_uploadedImageUrl != null && _uploadedImageUrl!.isNotEmpty)
              Container(
                margin: EdgeInsets.only(bottom: 16),
                height: 120,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  image: DecorationImage(
                    image: NetworkImage(_uploadedImageUrl!),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            Container(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: null, // _pickImage, // Temporarily disabled
                icon: Icon(Icons.cloud_upload_outlined, color: Colors.black.withOpacity(0.5)),
                label: Text(
                  'Dosya Yükleme (Geçici olarak devre dışı)',
                  style: TextStyle(
                    color: Colors.black.withOpacity(0.5),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.grey.withOpacity(0.3)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            // if (_selectedFile != null)
            //   Padding(
            //     padding: EdgeInsets.only(top: 8),
            //     child: Text(
            //       'Seçilen dosya: ${_selectedFile!.name}',
            //       style: TextStyle(
            //         color: Colors.green,
            //         fontSize: 12,
            //       ),
            //     ),
            //   ),
          ],
        ),
      ),
    );
  }

  // Future<void> _pickImage() async {
  //   try {
  //     final ImagePicker picker = ImagePicker();
  //     final XFile? image = await picker.pickImage(
  //       source: ImageSource.gallery,
  //       maxWidth: 1920,
  //       maxHeight: 1080,
  //       imageQuality: 85,
  //     );

  //     if (image != null) {
  //       setState(() {
  //         _selectedFile = image;
  //       });
        
  //       // Dosya seçildiğinde URL alanını temizle
  //       _urlController.clear();
        
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text('Görsel seçildi: ${image.name}'),
  //           backgroundColor: Colors.green,
  //           duration: Duration(seconds: 2),
  //         ),
  //       );
  //     }
  //   } catch (e) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text('Görsel seçilirken hata oluştu: $e'),
  //         backgroundColor: Colors.red,
  //       ),
  //     );
  //   }
  // }

  Future<void> _saveBlog() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Etiketleri parse et
      List<String> tags = _tagsController.text
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList();

      // Durum değerini backend formatına çevir
      String status = _selectedStatus == 'Yayında' ? 'published' : 'draft';

      // Blog URL'i belirle (yüklenen dosya varsa onu, yoksa manuel URL'i kullan)
      String? imageUrl = _uploadedImageUrl?.isNotEmpty == true 
          ? _uploadedImageUrl 
          : _urlController.text.isNotEmpty 
              ? _urlController.text 
              : null;

      Map<String, dynamic> response;
      
      if (widget.blog == null) {
        // Yeni blog oluştur
        response = await _blogService.createBlog(
          title: _titleController.text,
          content: _contentController.text,
          excerpt: _excerptController.text,
          category: _selectedCategory ?? 'Haber',
          status: status,
          tags: tags,
          featuredImage: imageUrl,
        );
      } else {
        // Blog güncelle
        response = await _blogService.updateBlog(
          widget.blog!['_id'],
          title: _titleController.text,
          content: _contentController.text,
          excerpt: _excerptController.text,
          category: _selectedCategory ?? 'Haber',
          status: status,
          tags: tags,
          featuredImage: imageUrl,
        );
      }

      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.blog == null 
                ? 'Blog başarıyla oluşturuldu' 
                : 'Blog başarıyla güncellendi'
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true); // true döndürerek refresh tetikle
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Hata oluştu'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _excerptController.dispose();
    _contentController.dispose();
    _urlController.dispose();
    _tagsController.dispose();
    super.dispose();
  }
}
