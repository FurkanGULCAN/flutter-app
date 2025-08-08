import 'package:flutter/material.dart';
import '../services/forum_category_service.dart';
import '../services/user_storage_service.dart';

class AdminForumCategoriesPage extends StatefulWidget {
  @override
  _AdminForumCategoriesPageState createState() => _AdminForumCategoriesPageState();
}

class _AdminForumCategoriesPageState extends State<AdminForumCategoriesPage> {
  final ForumCategoryService _service = ForumCategoryService();
  List<dynamic> _categories = [];
  bool _isLoading = true;
  bool _isAdmin = false;
  String? _editCategoryId;
  TextEditingController _nameController = TextEditingController();
  TextEditingController _descController = TextEditingController();
  TextEditingController _orderController = TextEditingController();
  bool _isActiveController = true;

  @override
  void initState() {
    super.initState();
    _checkAdminAndLoad();
  }

  Future<void> _checkAdminAndLoad() async {
    final user = UserStorageService.getCurrentUser();
    setState(() {
      _isAdmin = user != null && user['role'] == 'admin';
    });
    if (_isAdmin) {
      _loadCategories();
    }
  }

  Future<void> _loadCategories() async {
    setState(() { _isLoading = true; });
    try {
      final categories = await _service.getAllCategories();
      setState(() {
        _categories = categories;
        _isLoading = false;
      });
    } catch (e) {
      setState(() { _isLoading = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kategoriler alınamadı: $e'),
          backgroundColor: Colors.red[600],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdmin) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.admin_panel_settings, size: 80, color: Colors.grey[400]),
              SizedBox(height: 16),
              Text(
                'Yetkisiz Erişim',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey[700]),
              ),
              SizedBox(height: 8),
              Text(
                'Bu sayfayı sadece adminler görebilir.',
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );
    }

    List<dynamic> displayCategories = _categories;
    if (displayCategories.isEmpty && !_isLoading) {
      displayCategories = [
        {'name': 'Haber', 'description': 'Genel haberler'},
        {'name': 'Duyuru', 'description': 'Duyurular ve bilgilendirmeler'},
      ];
    }

    return Scaffold(
      backgroundColor: Color(0xFFF8F9FA),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF8F9FA), Color(0xFFFFFFFF)],
          ),
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  SizedBox(height: 20), // Status bar padding
                  Row(
                    children: [
                      Icon(Icons.category, size: 30, color: Colors.grey[600]),
                      SizedBox(width: 10),
                      Text(
                        'Forum Kategorileri Yönetimi',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  
                  // İstatistikler
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${_categories.length}',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              Text('Toplam Kategori', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${_categories.where((cat) => cat['isActive'] == true).length}',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
                              ),
                              Text('Aktif', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${_categories.where((cat) => cat['isActive'] == false).length}',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange),
                              ),
                              Text('Pasif', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${_categories.where((cat) => cat['topicCount'] != null && cat['topicCount'] > 0).length}',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
                              ),
                              Text('İçerikli', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Kategori listesi
            Expanded(
              child: _isLoading
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: Colors.grey[600]),
                          SizedBox(height: 16),
                          Text('Kategoriler yükleniyor...'),
                        ],
                      ),
                    )
                  : displayCategories.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.category_outlined, size: 64, color: Colors.grey[400]),
                              SizedBox(height: 16),
                              Text(
                                'Henüz kategori yok.',
                                style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: displayCategories.length,
                          itemBuilder: (context, index) {
                            final cat = displayCategories[index];
                            return _buildCategoryCard(cat, index);
                          },
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: () {
                _editCategoryId = null;
                _nameController.clear();
                _descController.clear();
                _orderController.clear();
                _isActiveController = true;
                showDialog(
                  context: context,
                  builder: (_) => _buildCategoryDialog(edit: false),
                );
              },
              backgroundColor: Color(0xFF6366F1),
              foregroundColor: Colors.white,
              icon: Icon(Icons.add, size: 24),
              label: Text('Yeni Kategori'),
            )
          : null,
    );
  }

  Widget _buildCategoryCard(Map<String, dynamic> cat, int index) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            // Kategori detayına gitme veya başka işlem
          },
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.grey[200],
                  child: Icon(Icons.category, color: Colors.grey[600]),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cat['name'] ?? 'İsimsiz Kategori',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (cat['description'] != null) ...[
                        SizedBox(height: 4),
                        Text(
                          cat['description'],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: (cat['isActive'] ?? true) ? Colors.green : Colors.orange,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              (cat['isActive'] ?? true) ? 'Aktif' : 'Pasif',
                              style: TextStyle(color: Colors.white, fontSize: 10),
                            ),
                          ),
                          SizedBox(width: 8),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${cat['topicCount'] ?? 0} konu',
                              style: TextStyle(color: Colors.white, fontSize: 10),
                            ),
                          ),
                          SizedBox(width: 8),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.purple,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Sıra: ${cat['order'] ?? 0}',
                              style: TextStyle(color: Colors.white, fontSize: 10),
                            ),
                          ),
                          Spacer(),
                          PopupMenuButton(
                            icon: Icon(Icons.more_vert, color: Colors.grey[600], size: 20),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit, color: Colors.grey[600], size: 18),
                                    SizedBox(width: 8),
                                    Text('Düzenle'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete, color: Colors.red[600], size: 18),
                                    SizedBox(width: 8),
                                    Text('Sil'),
                                  ],
                                ),
                              ),
                            ],
                            onSelected: (value) async {
                              if (value == 'edit') {
                                _editCategoryId = cat['_id'] ?? cat['id'];
                                _nameController.text = cat['name'] ?? '';
                                _descController.text = cat['description'] ?? '';
                                _orderController.text = (cat['order'] ?? 0).toString();
                                _isActiveController = cat['isActive'] ?? true;
                                showDialog(
                                  context: context,
                                  builder: (_) => _buildCategoryDialog(edit: true),
                                );
                              } else if (value == 'delete') {
                                final confirm = await _showDeleteConfirmation();
                                if (confirm == true) {
                                  await _deleteCategory(cat['_id'] ?? cat['id']);
                                }
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool?> _showDeleteConfirmation() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.orange[600]),
            SizedBox(width: 8),
            Text(
              'Kategori Sil',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(
          'Bu kategoriyi silmek istediğinize emin misiniz? Bu işlem geri alınamaz.',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('İptal'),
            style: TextButton.styleFrom(foregroundColor: Colors.grey[600]),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[600],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            child: Text('Sil'),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryDialog({required bool edit}) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        padding: const EdgeInsets.all(20.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.grey[200],
                    child: Icon(
                      edit ? Icons.edit : Icons.add,
                      color: Colors.grey[600],
                      size: 20,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          edit ? 'Kategori Düzenle' : 'Yeni Kategori',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                        Text(
                          edit ? 'Kategori bilgilerini güncelleyin' : 'Yeni bir forum kategorisi oluşturun',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),
              
              // Form Fields
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kategori Adı',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  SizedBox(height: 6),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: 'Kategori adını girin',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey[600]!, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Açıklama',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  SizedBox(height: 6),
                  TextField(
                    controller: _descController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Kategori açıklamasını girin',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey[600]!, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              
              // Sıra numarası alanı
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sıra Numarası',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  SizedBox(height: 6),
                  TextField(
                    controller: _orderController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Kategori sıra numarasını girin (örn: 1, 2, 3)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey[600]!, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              
              // Aktiflik checkbox'ı
              Row(
                children: [
                  Checkbox(
                    value: _isActiveController,
                    onChanged: (bool? value) {
                      setState(() {
                        _isActiveController = value ?? true;
                      });
                    },
                    activeColor: Colors.grey[600],
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Kategori aktif',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),
              
              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.grey[600],
                        padding: EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'İptal',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () async {
                        final name = _nameController.text.trim();
                        final desc = _descController.text.trim();
                        final order = int.tryParse(_orderController.text.trim()) ?? 0;
                        final isActive = _isActiveController;
                        if (name.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Kategori adı boş olamaz'),
                              backgroundColor: Colors.orange[600],
                            ),
                          );
                          return;
                        }
                        Navigator.pop(context);
                        if (edit && _editCategoryId != null) {
                          await _updateCategory(_editCategoryId!, name, desc, order, isActive);
                        } else {
                          await _addCategory(name, desc, order, isActive);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[600],
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 2,
                      ),
                      child: Text(
                        edit ? 'Güncelle' : 'Oluştur',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addCategory(String name, String desc, int order, bool isActive) async {
    setState(() { _isLoading = true; });
    try {
      await _service.createCategory({
        'name': name, 
        'description': desc,
        'order': order,
        'isActive': isActive,
      });
      await _loadCategories();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kategori başarıyla eklendi'),
          backgroundColor: Colors.green[600],
        ),
      );
    } catch (e) {
      setState(() { _isLoading = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kategori eklenemedi: $e'),
          backgroundColor: Colors.red[600],
        ),
      );
    }
  }

  Future<void> _updateCategory(String id, String name, String desc, int order, bool isActive) async {
    setState(() { _isLoading = true; });
    try {
      await _service.updateCategory(id, {
        'name': name, 
        'description': desc,
        'order': order,
        'isActive': isActive,
      });
      await _loadCategories();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kategori başarıyla güncellendi'),
          backgroundColor: Colors.green[600],
        ),
      );
    } catch (e) {
      setState(() { _isLoading = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kategori güncellenemedi: $e'),
          backgroundColor: Colors.red[600],
        ),
      );
    }
  }

  Future<void> _deleteCategory(String id) async {
    setState(() { _isLoading = true; });
    try {
      await _service.deleteCategory(id);
      await _loadCategories();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kategori başarıyla silindi'),
          backgroundColor: Colors.green[600],
        ),
      );
    } catch (e) {
      setState(() { _isLoading = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kategori silinemedi: $e'),
          backgroundColor: Colors.red[600],
        ),
      );
    }
  }
}
