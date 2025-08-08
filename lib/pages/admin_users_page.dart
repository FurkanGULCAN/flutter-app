import 'package:flutter/material.dart';
import '../services/user_service.dart';

class AdminUsersPage extends StatefulWidget {
  @override
  _AdminUsersPageState createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  List<dynamic> _users = [];
  List<dynamic> _filteredUsers = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  String _selectedFilter = 'all'; // all, active, inactive, restricted, pending

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await UserService.getAllUsers();
      if (response['success'] == true) {
        setState(() {
          _users = response['data'] ?? [];
          _applyFilters();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['message'] ?? 'Kullanıcılar yüklenirken hata oluştu';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Ağ hatası: $e';
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    List<dynamic> filtered = List.from(_users);

    // Arama filtresi
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((user) {
        final name = user['name']?.toString().toLowerCase() ?? '';
        final email = user['email']?.toString().toLowerCase() ?? '';
        final query = _searchQuery.toLowerCase();
        return name.contains(query) || email.contains(query);
      }).toList();
    }

    // Durum filtresi
    switch (_selectedFilter) {
      case 'active':
        filtered = filtered.where((user) => user['isActive'] == true && user['approved'] == true).toList();
        break;
      case 'inactive':
        filtered = filtered.where((user) => user['isActive'] == false).toList();
        break;
      case 'restricted':
        filtered = filtered.where((user) {
          final restrictions = user['restrictions'];
          if (restrictions == null) return false;
          if (restrictions is List) {
            return restrictions.isNotEmpty;
          } else if (restrictions is Map) {
            // Kısıtlama aktif mi kontrol et - herhangi bir izin false ise kısıtlı demektir
            final canComment = restrictions['canComment'] ?? true;
            final canCreatePost = restrictions['canCreatePost'] ?? true;
            final canUploadFile = restrictions['canUploadFile'] ?? true;
            final canSendMessage = restrictions['canSendMessage'] ?? true;
            
            return !canComment || !canCreatePost || !canUploadFile || !canSendMessage;
          }
          return false;
        }).toList();
        break;
      case 'pending':
        filtered = filtered.where((user) => user['approved'] == false).toList();
        break;
    }

    setState(() {
      _filteredUsers = filtered;
    });
  }

  Future<void> _toggleUserStatus(String userId) async {
    print('DEBUG: _toggleUserStatus çağrıldı - userId: $userId');
    try {
      final response = await UserService.toggleUserStatus(userId);
      print('DEBUG: toggleUserStatus response: $response');
      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kullanıcı durumu başarıyla değiştirildi'),
            backgroundColor: Colors.green,
          ),
        );
        _loadUsers(); // Listeyi yenile
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'İşlem başarısız'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('DEBUG: _toggleUserStatus hata: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _approveUser(String userId) async {
    print('DEBUG: _approveUser çağrıldı - userId: $userId');
    try {
      final response = await UserService.approveUser(userId);
      print('DEBUG: approveUser response: $response');
      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kullanıcı başarıyla onaylandı'),
            backgroundColor: Colors.green,
          ),
        );
        _loadUsers(); // Listeyi yenile
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Onaylama başarısız'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('DEBUG: _approveUser hata: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showRestrictDialog(String userId, String userName) async {
    final reasonController = TextEditingController();
    int selectedDays = 7;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('$userName Kullanıcısını Kısıtla'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: reasonController,
                    decoration: InputDecoration(
                      labelText: 'Kısıtlama Nedeni',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: selectedDays,
                    decoration: InputDecoration(
                      labelText: 'Kısıtlama Süresi',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem(value: 1, child: Text('1 Gün')),
                      DropdownMenuItem(value: 3, child: Text('3 Gün')),
                      DropdownMenuItem(value: 7, child: Text('1 Hafta')),
                      DropdownMenuItem(value: 14, child: Text('2 Hafta')),
                      DropdownMenuItem(value: 30, child: Text('1 Ay')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        selectedDays = value!;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (reasonController.text.trim().isNotEmpty) {
                      Navigator.of(context).pop({
                        'reason': reasonController.text.trim(),
                        'days': selectedDays,
                      });
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  child: Text('Kısıtla', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      print('DEBUG: Restrict dialog result: $result');
      try {
        final response = await UserService.restrictUser(
          userId, 
          result['reason'], 
          result['days']
        );
        print('DEBUG: restrictUser response: $response');
        if (response['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Kullanıcı başarıyla kısıtlandı'),
              backgroundColor: Colors.orange,
            ),
          );
          _loadUsers(); // Listeyi yenile
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message'] ?? 'Kısıtlama başarısız'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        print('DEBUG: restrictUser hata: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _removeRestrictions(String userId) async {
    print('DEBUG: _removeRestrictions çağrıldı - userId: $userId');
    try {
      final response = await UserService.removeRestrictions(userId);
      print('DEBUG: removeRestrictions response: $response');
      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kullanıcı kısıtlaması başarıyla kaldırıldı'),
            backgroundColor: Colors.green,
          ),
        );
        _loadUsers(); // Listeyi yenile
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Kısıtlama kaldırma başarısız'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('DEBUG: _removeRestrictions hata: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final isActive = user['isActive'] ?? false;
    final isApproved = user['approved'] ?? false;
    final restrictions = user['restrictions'];
    bool hasRestrictions = false;
    String restrictionReason = 'Neden belirtilmemiş';
    
    print('DEBUG: User ${user['name']} - restrictions: $restrictions'); // Debug
    
    // restrictions veri tipini kontrol et
    if (restrictions != null) {
      if (restrictions is List) {
        hasRestrictions = restrictions.isNotEmpty;
        if (hasRestrictions && restrictions.first is Map) {
          restrictionReason = restrictions.first['reason'] ?? 'Neden belirtilmemiş';
        }
      } else if (restrictions is Map) {
        // Kısıtlama aktif mi kontrol et - herhangi bir izin false ise kısıtlı demektir
        final canComment = restrictions['canComment'] ?? true;
        final canCreatePost = restrictions['canCreatePost'] ?? true;
        final canUploadFile = restrictions['canUploadFile'] ?? true;
        final canSendMessage = restrictions['canSendMessage'] ?? true;
        
        hasRestrictions = !canComment || !canCreatePost || !canUploadFile || !canSendMessage;
        
        if (hasRestrictions) {
          restrictionReason = restrictions['reason'] ?? 'Neden belirtilmemiş';
        }
      }
    }
    
    print('DEBUG: User ${user['name']} - hasRestrictions: $hasRestrictions'); // Debug

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: user['profileImage'] != null
                      ? NetworkImage(UserService.getFullProfileImageUrl(user['profileImage']))
                      : null,
                  child: user['profileImage'] == null
                      ? Icon(Icons.person, color: Colors.grey[600])
                      : null,
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user['name'] ?? 'İsimsiz',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        user['email'] ?? 'Email yok',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          // Durum badgeleri
                          if (!isApproved)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.orange,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Beklemede',
                                style: TextStyle(color: Colors.white, fontSize: 12),
                              ),
                            ),
                          if (isApproved) ...[
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isActive ? Colors.green : Colors.red,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                isActive ? 'Aktif' : 'Deaktif',
                                style: TextStyle(color: Colors.white, fontSize: 12),
                              ),
                            ),
                            SizedBox(width: 8),
                          ],
                          if (hasRestrictions)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.orange,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Kısıtlı',
                                style: TextStyle(color: Colors.white, fontSize: 12),
                              ),
                            ),
                          Spacer(),
                          Text(
                            user['role']?.toString().toUpperCase() ?? 'USER',
                            style: TextStyle(
                              color: user['role'] == 'admin' ? Colors.purple : Colors.blue,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (user['city'] != null || user['profession'] != null) ...[
              SizedBox(height: 12),
              Row(
                children: [
                  if (user['city'] != null) ...[
                    Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                    SizedBox(width: 4),
                    Text(
                      user['city'],
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                  if (user['city'] != null && user['profession'] != null)
                    Text(' • ', style: TextStyle(color: Colors.grey[600])),
                  if (user['profession'] != null) ...[
                    Icon(Icons.work, size: 16, color: Colors.grey[600]),
                    SizedBox(width: 4),
                    Text(
                      user['profession'],
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ],
              ),
            ],

            if (hasRestrictions) ...[
              SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kısıtlama Nedeni:',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    Text(
                      restrictionReason,
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],

            SizedBox(height: 16),
            
            // Aksiyon butonları
            Row(
              children: [
                if (!isApproved)
                  ElevatedButton.icon(
                    onPressed: () {
                      print('DEBUG: Onayla butonu tıklandı - userId: ${user['_id']}');
                      _approveUser(user['_id']);
                    },
                    icon: Icon(Icons.check, size: 16),
                    label: Text('Onayla'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                
                if (isApproved) ...[
                  ElevatedButton.icon(
                    onPressed: () {
                      print('DEBUG: Toggle status butonu tıklandı - userId: ${user['_id']}, isActive: $isActive');
                      _toggleUserStatus(user['_id']);
                    },
                    icon: Icon(isActive ? Icons.block : Icons.check_circle, size: 16),
                    label: Text(isActive ? 'Deaktif Et' : 'Aktif Et'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isActive ? Colors.red : Colors.green,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                  SizedBox(width: 8),
                  
                  if (hasRestrictions)
                    ElevatedButton.icon(
                      onPressed: () {
                        print('DEBUG: Kısıtlamayı Kaldır butonu tıklandı - userId: ${user['_id']}');
                        _removeRestrictions(user['_id']);
                      },
                      icon: Icon(Icons.lock_open, size: 16),
                      label: Text('Kısıtlamayı Kaldır'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () {
                        print('DEBUG: Kısıtla butonu tıklandı - userId: ${user['_id']}');
                        _showRestrictDialog(user['_id'], user['name'] ?? 'Kullanıcı');
                      },
                      icon: Icon(Icons.block, size: 16),
                      label: Text('Kısıtla'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
                Row(
                  children: [
                    Icon(Icons.people, size: 30, color: Colors.grey[600]),
                    SizedBox(width: 10),
                    Text(
                      'Kullanıcı Yönetimi',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                
                // Arama ve filtre
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Kullanıcı ara...',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value;
                          });
                          _applyFilters();
                        },
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedFilter,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        items: [
                          DropdownMenuItem(value: 'all', child: Text('Tümü')),
                          DropdownMenuItem(value: 'active', child: Text('Aktif')),
                          DropdownMenuItem(value: 'inactive', child: Text('Deaktif')),
                          DropdownMenuItem(value: 'restricted', child: Text('Kısıtlı')),
                          DropdownMenuItem(value: 'pending', child: Text('Beklemede')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedFilter = value!;
                          });
                          _applyFilters();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // İstatistikler
          Container(
            margin: EdgeInsets.symmetric(horizontal: 16),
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
                        '${_users.length}',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text('Toplam', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '${_users.where((u) => u['isActive'] == true && u['approved'] == true).length}',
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
                        '${_users.where((u) => u['approved'] == false).length}',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange),
                      ),
                      Text('Beklemede', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '${_users.where((u) {
                          final restrictions = u['restrictions'];
                          if (restrictions == null || restrictions is! Map) return false;
                          
                          // Kısıtlama aktif mi kontrol et - herhangi bir izin false ise kısıtlı demektir
                          bool canComment = restrictions['canComment'] ?? true;
                          bool canCreatePost = restrictions['canCreatePost'] ?? true;
                          bool canUploadFile = restrictions['canUploadFile'] ?? true;
                          bool canSendMessage = restrictions['canSendMessage'] ?? true;
                          
                          return !canComment || !canCreatePost || !canUploadFile || !canSendMessage;
                        }).length}',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red),
                      ),
                      Text('Kısıtlı', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                    ],
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 16),

          // Kullanıcı listesi
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: Colors.grey[600]),
                        SizedBox(height: 16),
                        Text('Kullanıcılar yükleniyor...'),
                      ],
                    ),
                  )
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, size: 64, color: Colors.red),
                            SizedBox(height: 16),
                            Text(
                              'Hata',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 8),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                            SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _loadUsers,
                              icon: Icon(Icons.refresh),
                              label: Text('Tekrar Dene'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.grey[600],
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      )
                    : _filteredUsers.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.people_outline, size: 64, color: Colors.grey),
                                SizedBox(height: 16),
                                Text(
                                  'Kullanıcı bulunamadı',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Arama kriterlerinize uygun kullanıcı yok.',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadUsers,
                            child: ListView.builder(
                              itemCount: _filteredUsers.length,
                              itemBuilder: (context, index) {
                                return _buildUserCard(_filteredUsers[index]);
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
