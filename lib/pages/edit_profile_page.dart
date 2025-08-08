import 'package:flutter/material.dart';
import '../services/user_service.dart';
import '../services/user_storage_service.dart';

class EditProfilePage extends StatefulWidget {
  @override
  _EditProfilePageState createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _professionController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioController = TextEditingController();
  final _websiteController = TextEditingController();
  final _linkedinController = TextEditingController();
  final _instagramController = TextEditingController();

  final UserService _userService = UserService();
  bool _isLoading = true;
  bool _isSaving = false;
  Map<String, dynamic>? _currentUser;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final userData = await UserStorageService.getUserData();
      if (userData != null) {
        setState(() {
          _currentUser = userData;
          _nameController.text = userData['name'] ?? '';
          _emailController.text = userData['email'] ?? '';
          _phoneController.text = userData['phone'] ?? '';
          _cityController.text = userData['city'] ?? '';
          _professionController.text = userData['profession'] ?? '';
          _experienceController.text = userData['experience'] ?? '';
          _bioController.text = userData['bio'] ?? '';
          _websiteController.text = userData['website'] ?? '';
          _linkedinController.text = userData['linkedin'] ?? '';
          _instagramController.text = userData['instagram'] ?? '';
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kullanıcı bilgileri yüklenirken hata oluştu: $e'),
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
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _professionController.dispose();
    _experienceController.dispose();
    _bioController.dispose();
    _websiteController.dispose();
    _linkedinController.dispose();
    _instagramController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSaving = true;
      });

      try {
        final updateData = {
          'name': _nameController.text.trim(),
          'email': _emailController.text.trim(),
          'phone': _phoneController.text.trim(),
          'city': _cityController.text.trim(),
          'profession': _professionController.text.trim(),
          'experience': _experienceController.text.trim(),
          'bio': _bioController.text.trim(),
          'website': _websiteController.text.trim(),
          'linkedin': _linkedinController.text.trim(),
          'instagram': _instagramController.text.trim(),
        };

        // Gerçek API çağrısı
        if (_currentUser == null || _currentUser!['id'] == null) {
          throw Exception('Kullanıcı bilgileri bulunamadı');
        }

        final response = await UserService.updateProfile(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          city: _cityController.text.trim(),
          profession: _professionController.text.trim().isEmpty ? null : _professionController.text.trim(),
          bio: _bioController.text.trim().isEmpty ? null : _bioController.text.trim(),
          website: _websiteController.text.trim().isEmpty ? null : _websiteController.text.trim(),
          linkedin: _linkedinController.text.trim().isEmpty ? null : _linkedinController.text.trim(),
          instagram: _instagramController.text.trim().isEmpty ? null : _instagramController.text.trim(),
        );

        if (response['success'] == true) {
          // Başarılı güncelleme - local storage'ı da güncelle
          final updatedUserData = Map<String, dynamic>.from(_currentUser!);
          updatedUserData.addAll(updateData);
          await UserStorageService.saveUserData(updatedUserData);
          
          // Başarılı güncelleme mesajı
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Profil başarıyla güncellendi!'),
              backgroundColor: Colors.green[600]!,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
          
          // Profil sayfasına geri dön
          Navigator.pop(context, true); // true değeri profil güncellendiğini belirtir
        } else {
          throw Exception(response['message'] ?? 'Profil güncellenemedi');
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Profil güncellenirken hata oluştu: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      } finally {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: TextStyle(color: Colors.grey[700]),
          hintStyle: TextStyle(color: Colors.grey[500]),
          prefixIcon: Icon(icon, color: Colors.grey[600]!),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.green[600]!, width: 2),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Profili Düzenle',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        backgroundColor: Colors.white,
        iconTheme: IconThemeData(color: Colors.grey[700]!),
        elevation: 2,
        shadowColor: Colors.grey.withOpacity(0.1),
        actions: [
          IconButton(
            icon: Icon(Icons.save, color: Colors.green[600]),
            onPressed: _isSaving ? null : _saveProfile,
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: Colors.green[600]!,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Profil bilgileri yükleniyor...',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            )
          : Container(
        decoration: BoxDecoration(
          color: Colors.white,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profil Fotoğrafı Bölümü
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.grey[200],
                        child: Icon(
                          Icons.person,
                          size: 60,
                          color: Colors.grey[600],
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.green[600]!,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: IconButton(
                            icon: Icon(Icons.camera_alt, color: Colors.white, size: 20),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Fotoğraf seçme özelliği yakında eklenecek!'),
                                  backgroundColor: Colors.green[600]!,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                SizedBox(height: 30),
                
                // Kişisel Bilgiler Başlığı
                Text(
                  'Kişisel Bilgiler',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                SizedBox(height: 16),
                
                // İsim
                _buildTextField(
                  controller: _nameController,
                  label: 'İsim',
                  icon: Icons.person,
                  hint: 'Adınızı girin',
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'İsim boş bırakılamaz';
                    }
                    return null;
                  },
                ),
                
                // E-mail
                _buildTextField(
                  controller: _emailController,
                  label: 'E-mail',
                  icon: Icons.email,
                  hint: 'E-mail adresinizi girin',
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'E-mail boş bırakılamaz';
                    }
                    if (!value.contains('@')) {
                      return 'Geçerli bir e-mail adresi girin';
                    }
                    return null;
                  },
                ),
                
                // Telefon
                _buildTextField(
                  controller: _phoneController,
                  label: 'Telefon',
                  icon: Icons.phone,
                  hint: 'Telefon numaranızı girin',
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Telefon numarası boş bırakılamaz';
                    }
                    return null;
                  },
                ),
                
                // Şehir
                _buildTextField(
                  controller: _cityController,
                  label: 'Şehir',
                  icon: Icons.location_city,
                  hint: 'Şehrinizi girin',
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Şehir boş bırakılamaz';
                    }
                    return null;
                  },
                ),

                SizedBox(height: 20),
                
                // Profesyonel Bilgiler Başlığı
                Text(
                  'Profesyonel Bilgiler',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                SizedBox(height: 16),

                // Meslek
                _buildTextField(
                  controller: _professionController,
                  label: 'Meslek',
                  icon: Icons.work,
                  hint: 'Mesleğinizi girin',
                ),

                // Deneyim
                _buildTextField(
                  controller: _experienceController,
                  label: 'Deneyim',
                  icon: Icons.timeline,
                  hint: 'Deneyim sürenizi girin (örn: 5 yıl)',
                ),
                
                // Biyografi
                _buildTextField(
                  controller: _bioController,
                  label: 'Biyografi',
                  icon: Icons.info_outline,
                  hint: 'Kendinizi tanıtın',
                  maxLines: 3,
                ),
                
                SizedBox(height: 20),
                
                // Sosyal Medya Başlığı
                Text(
                  'Sosyal Medya',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                SizedBox(height: 16),
                
                // Website
                _buildTextField(
                  controller: _websiteController,
                  label: 'Website',
                  icon: Icons.web,
                  hint: 'Web sitenizi girin',
                  keyboardType: TextInputType.url,
                ),
                
                // LinkedIn
                _buildTextField(
                  controller: _linkedinController,
                  label: 'LinkedIn',
                  icon: Icons.work,
                  hint: 'LinkedIn profilinizi girin',
                ),

                // Instagram
                _buildTextField(
                  controller: _instagramController,
                  label: 'Instagram',
                  icon: Icons.camera_alt,
                  hint: 'Instagram profilinizi girin',
                ),
                
                SizedBox(height: 30),
                
                // Kaydet Butonu
                Container(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[600]!,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: _isSaving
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
                              SizedBox(width: 12),
                              Text(
                                'Kaydediliyor...',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            'Profili Kaydet',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                
                SizedBox(height: 20),
                
                // İptal Butonu
                Container(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.red[600]!),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'İptal',
                      style: TextStyle(
                        color: Colors.red[600]!,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                
                SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
