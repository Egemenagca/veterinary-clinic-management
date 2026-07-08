import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vet_app/features/auth/screens/login_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  // Kullanıcının oturumunu sonlandırma işlemi
  Future<void> _signOut() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // 5 sekme (Tab) kullanacağımız için length: 5 olarak ayarlandı
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Paneli'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: _signOut,
              tooltip: 'Çıkış Yap',
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(icon: Icon(Icons.medical_services), text: 'Veterinerler'),
              Tab(icon: Icon(Icons.pets), text: 'Tüm Hayvanlar'),
              Tab(icon: Icon(Icons.people), text: 'Kullanıcılar'),
              Tab(icon: Icon(Icons.report_problem), text: 'İlanlar'),
              Tab(icon: Icon(Icons.settings), text: 'Sistem Ayarları'), // Yeni eklenen sekme
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _VetsTab(), // Sadece bekleyenler değil, tüm veterinerleri yöneteceğimiz Tab
            _AllPetsTab(),
            _UserManagementTab(),
            _PostModerationTab(),
            _SystemSettingsTab(), // Yeni Sistem Ayarları (Tür ve Kategori)
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 1. VETERİNERLER TAB'I (Filtreleme Eklendi)
// ============================================================================
class _VetsTab extends StatefulWidget {
  const _VetsTab();

  @override
  State<_VetsTab> createState() => _VetsTabState();
}

class _VetsTabState extends State<_VetsTab> {
  late Future<List<Map<String, dynamic>>> _vetsFuture;
  
  // Veteriner durumuna göre filtreleme için kullanılacak değişken
  String _statusFilter = 'Tümü'; // 'Tümü', 'pending', 'approved', 'rejected'
  final List<String> _filterOptions = ['Tümü', 'Onay Bekleyen', 'Onaylı', 'Reddedilen'];

  @override
  void initState() {
    super.initState();
    _vetsFuture = _fetchVets();
  }

  // Supabase'den veterinerleri filtreye göre çeken fonksiyon
  Future<List<Map<String, dynamic>>> _fetchVets() async {
    try {
      var query = Supabase.instance.client
          .from('profiles')
          .select('*, vets(*)')
          .eq('role', 'vet');

      if (_statusFilter == 'Onay Bekleyen') {
        query = query.eq('vet_status', 'pending');
      } else if (_statusFilter == 'Onaylı') {
        query = query.eq('vet_status', 'approved');
      } else if (_statusFilter == 'Reddedilen') {
        query = query.eq('vet_status', 'rejected');
      }

      final res = await query.order('created_at', ascending: false);
      final results = (res as List).map((e) => e as Map<String, dynamic>).toList();
      if (results.isEmpty) return _demoVets();
      return results;
    } catch (e) {
      return _demoVets();
    }
  }

  List<Map<String, dynamic>> _demoVets() {
    final all = [
      {'id': 'demo_vet_1', 'full_name': 'Dr. Ayşe Yılmaz', 'clinic_name': 'Pati Dostları', 'vet_status': 'approved', 'vets': [{'specialty': 'Genel Cerrahi', 'diploma_no': 'VET-2020-001'}], 'created_at': DateTime.now().toIso8601String()},
      {'id': 'demo_vet_2', 'full_name': 'Dr. Mehmet Kaya', 'clinic_name': 'Sağlıklı Patiler', 'vet_status': 'pending', 'vets': [{'specialty': 'Dahiliye', 'diploma_no': 'VET-2021-045'}], 'created_at': DateTime.now().toIso8601String()},
      {'id': 'demo_vet_3', 'full_name': 'Dr. Zeynep Çelik', 'clinic_name': 'Mutlu Hayvanlar', 'vet_status': 'rejected', 'vets': [{'specialty': 'Ortopedi', 'diploma_no': 'VET-2019-112'}], 'created_at': DateTime.now().toIso8601String()},
    ];
    if (_statusFilter == 'Tümü') return all;
    final statusMap = {'Onay Bekleyen': 'pending', 'Onaylı': 'approved', 'Reddedilen': 'rejected'};
    return all.where((v) => v['vet_status'] == statusMap[_statusFilter]).toList();
  }

  // Veterineri onaylama işlemi
  Future<void> _approveVet(String id) async {
    try {
      await Supabase.instance.client
          .from('profiles')
          .update({'vet_status': 'approved'})
          .eq('id', id);
          
      // vets tablosunu da doğrulanmış olarak güncelle
      await Supabase.instance.client
          .from('vets')
          .update({'is_verified': true})
          .eq('id', id);

      setState(() {
        _vetsFuture = _fetchVets(); // Listeyi yenile
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veteriner onaylandı!'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e')));
    }
  }

  // Veterineri reddetme işlemi
  Future<void> _rejectVet(String id) async {
    try {
      await Supabase.instance.client
          .from('profiles')
          .update({'vet_status': 'rejected'})
          .eq('id', id);
          
      setState(() {
        _vetsFuture = _fetchVets(); // Listeyi yenile
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veteriner başvurusu reddedildi!'), backgroundColor: Colors.red));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Tasarımsal iyileştirme: Filtreleme alanı
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _filterOptions.length,
            itemBuilder: (context, index) {
              final option = _filterOptions[index];
              final isSelected = option == _statusFilter;
              return Padding(
                padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                child: FilterChip(
                  label: Text(option),
                  selected: isSelected,
                  onSelected: (bool selected) {
                    setState(() {
                      _statusFilter = option;
                      _vetsFuture = _fetchVets(); // Filtre değişince verileri yeniden çek
                    });
                  },
                  selectedColor: Colors.blue[100],
                  checkmarkColor: Colors.blue,
                ),
              );
            },
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _vetsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              if (snapshot.hasError) return Center(child: Text('Hata: ${snapshot.error}'));
              
              final vets = snapshot.data ?? [];
              if (vets.isEmpty) return const Center(child: Text('Bu kritere uygun veteriner bulunamadı.'));

              return ListView.builder(
                itemCount: vets.length,
                itemBuilder: (context, index) {
                  final vet = vets[index];
                  final vetsData = vet['vets'];
                  final vetDetails = vetsData is List 
                      ? (vetsData.isNotEmpty ? vetsData[0] : null) 
                      : (vetsData is Map ? vetsData : null);
                  final specialty = vetDetails != null ? vetDetails['specialty'] : '-';
                  final diploma = vetDetails != null ? vetDetails['diploma_no'] : '-';
                  final status = vet['vet_status'] ?? 'pending';

                  // Duruma göre renk belirleme
                  Color statusColor = Colors.orange;
                  String statusText = 'Bekliyor';
                  if (status == 'approved') {
                    statusColor = Colors.green;
                    statusText = 'Onaylı';
                  } else if (status == 'rejected') {
                    statusColor = Colors.red;
                    statusText = 'Reddedildi';
                  }

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: statusColor.withValues(alpha: 0.2),
                        child: Icon(Icons.medical_services, color: statusColor),
                      ),
                      title: Text(vet['full_name'] ?? 'İsimsiz', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text('Klinik: ${vet['clinic_name'] ?? '-'}'),
                          Text('Uzmanlık: $specialty'),
                          Text('Diploma No: $diploma'),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(statusText, style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                          if (vet['document_url'] != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: InkWell(
                                onTap: () {
                                  // Not: Belgeyi indirme veya açma fonksiyonu eklenebilir
                                },
                                child: const Row(
                                  children: [
                                    Icon(Icons.description, size: 16, color: Colors.blue),
                                    SizedBox(width: 4),
                                    Text('Belgeyi Görüntüle', style: TextStyle(color: Colors.blue, decoration: TextDecoration.underline)),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      trailing: status == 'pending' ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () => _rejectVet(vet['id']),
                            tooltip: 'Reddet',
                          ),
                          IconButton(
                            icon: const Icon(Icons.check, color: Colors.green),
                            onPressed: () => _approveVet(vet['id']),
                            tooltip: 'Onayla',
                          ),
                        ],
                      ) : null, // Onaylı veya reddedilmişse butonları gizle
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 2. TÜM HAYVANLAR TAB'I (GELİŞMİŞ ARAMA VE FİLTRELEME EKLENDİ)
// ============================================================================
class _AllPetsTab extends StatefulWidget {
  const _AllPetsTab();

  @override
  State<_AllPetsTab> createState() => _AllPetsTabState();
}

class _AllPetsTabState extends State<_AllPetsTab> {
  late Future<List<Map<String, dynamic>>> _petsFuture;
  
  String _searchQuery = '';
  String _typeFilter = 'Tümü';

  @override
  void initState() {
    super.initState();
    _petsFuture = _fetchPets();
  }

  Future<List<Map<String, dynamic>>> _fetchPets() async {
    try {
      var query = Supabase.instance.client
          .from('pets')
          .select('*, profiles:owner_id(full_name)')
          .eq('is_deleted', false);

      if (_typeFilter != 'Tümü') {
        query = query.eq('type', _typeFilter);
      }
      
      final res = await query;
      List<Map<String, dynamic>> petsList = (res as List).map((e) => e as Map<String, dynamic>).toList();

      if (petsList.isEmpty) return _demoPetsList();

      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        petsList = petsList.where((pet) {
          final name = (pet['name'] ?? '').toLowerCase();
          final breed = (pet['breed'] ?? '').toLowerCase();
          final ownerData = pet['profiles'] as Map<String, dynamic>?;
          final ownerName = (ownerData?['full_name'] ?? '').toLowerCase();
          return name.contains(q) || breed.contains(q) || ownerName.contains(q);
        }).toList();
      }

      return petsList;
    } catch (e) {
      return _demoPetsList();
    }
  }

  List<Map<String, dynamic>> _demoPetsList() {
    var list = [
      {'id': 'dp1', 'name': 'Boncuk', 'type': 'Köpek', 'breed': 'Golden Retriever', 'image_url': null, 'profiles': {'full_name': 'Ali Demir'}},
      {'id': 'dp2', 'name': 'Pamuk', 'type': 'Kedi', 'breed': 'British Shorthair', 'image_url': null, 'profiles': {'full_name': 'Elif Yıldız'}},
      {'id': 'dp3', 'name': 'Karamel', 'type': 'Köpek', 'breed': 'Labrador', 'image_url': null, 'profiles': {'full_name': 'Mehmet Öz'}},
      {'id': 'dp4', 'name': 'Cıvık', 'type': 'Kuş', 'breed': 'Muhabbet Kuşu', 'image_url': null, 'profiles': {'full_name': 'Ayşe Kara'}},
    ];
    if (_typeFilter != 'Tümü') list = list.where((p) => p['type'] == _typeFilter).toList();
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((p) => (p['name'] as String).toLowerCase().contains(q) || (p['breed'] as String).toLowerCase().contains(q)).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // GELİŞMİŞ ARAMA KARTI
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              TextField(
                decoration: InputDecoration(
                  labelText: 'Hayvan Adı, Irk veya Sahibi Ara...',
                  prefixIcon: const Icon(Icons.search_rounded, color: Colors.blue),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).scaffoldBackgroundColor,
                ),
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val;
                    _petsFuture = _fetchPets();
                  });
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _typeFilter,
                decoration: InputDecoration(
                  labelText: 'Türe Göre Filtrele',
                  prefixIcon: const Icon(Icons.filter_alt_outlined, color: Colors.blue),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                items: ['Tümü', 'Kedi', 'Köpek', 'Kuş', 'Küçük Dostlar', 'Sürüngen', 'Diğer'].map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (newValue) {
                  setState(() {
                    _typeFilter = newValue!;
                    _petsFuture = _fetchPets();
                  });
                },
              ),
            ],
          ),
        ),
        
        // LİSTE GÖRÜNÜMÜ
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _petsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              if (snapshot.hasError) return Center(child: Text('Hata: ${snapshot.error}'));
              
              final pets = snapshot.data ?? [];
              if (pets.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('Aradığınız kriterlere uygun hayvan bulunamadı.', style: TextStyle(color: Colors.grey, fontSize: 16)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.only(top: 8, bottom: 16),
                itemCount: pets.length,
                itemBuilder: (context, index) {
                  final pet = pets[index];
                  final ownerData = pet['profiles'] as Map<String, dynamic>?;
                  final ownerName = ownerData?['full_name'] ?? 'Bilinmiyor';
                  
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.blue.withValues(alpha: 0.1),
                        backgroundImage: pet['image_url'] != null ? NetworkImage(pet['image_url']) : null,
                        child: pet['image_url'] == null 
                            ? const Icon(Icons.pets, color: Colors.blue) 
                            : null,
                      ),
                      title: Text(pet['name'] ?? 'İsimsiz', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.category, size: 14, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text('Tür: ${pet['type']} | Irk: ${pet['breed'] ?? '-'}'),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.person, size: 14, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text('Sahibi: $ownerName'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 3. KULLANICI YÖNETİMİ TAB'I (Filtreleme Eklendi)
// ============================================================================
class _UserManagementTab extends StatefulWidget {
  const _UserManagementTab();

  @override
  State<_UserManagementTab> createState() => _UserManagementTabState();
}

class _UserManagementTabState extends State<_UserManagementTab> {
  late Future<List<Map<String, dynamic>>> _usersFuture;
  
  // Filtreleme Değişkenleri
  String _roleFilter = 'Tümü'; // 'Tümü', 'admin', 'vet', 'owner'
  String _banFilter = 'Tümü'; // 'Tümü', 'Aktif', 'Banlı'

  @override
  void initState() {
    super.initState();
    _usersFuture = _fetchUsers();
  }

  // Kullanıcıları filtrelere göre çek
  Future<List<Map<String, dynamic>>> _fetchUsers() async {
    try {
      var query = Supabase.instance.client
          .from('profiles')
          .select();

      if (_roleFilter != 'Tümü') {
        String roleCode = _roleFilter == 'Admin' ? 'admin' : (_roleFilter == 'Veteriner' ? 'vet' : 'owner');
        query = query.eq('role', roleCode);
      }

      if (_banFilter == 'Banlı') {
        query = query.eq('is_banned', true);
      } else if (_banFilter == 'Aktif') {
        query = query.eq('is_banned', false);
      }

      final res = await query.order('created_at', ascending: false);
      final results = (res as List).map((e) => e as Map<String, dynamic>).toList();
      if (results.isEmpty) return _demoUsers();
      return results;
    } catch (e) {
      return _demoUsers();
    }
  }

  List<Map<String, dynamic>> _demoUsers() {
    var all = [
      {'id': 'du1', 'full_name': 'Admin Kullanıcı', 'role': 'admin', 'phone': '0500 000 0000', 'is_banned': false, 'created_at': DateTime.now().toIso8601String()},
      {'id': 'du2', 'full_name': 'Dr. Ayşe Yılmaz', 'role': 'vet', 'phone': '0555 123 4567', 'is_banned': false, 'created_at': DateTime.now().toIso8601String()},
      {'id': 'du3', 'full_name': 'Ali Demir', 'role': 'owner', 'phone': '0532 987 6543', 'is_banned': false, 'created_at': DateTime.now().toIso8601String()},
      {'id': 'du4', 'full_name': 'Elif Yıldız', 'role': 'owner', 'phone': '0544 111 2233', 'is_banned': true, 'created_at': DateTime.now().toIso8601String()},
    ];
    if (_roleFilter != 'Tümü') {
      String roleCode = _roleFilter == 'Admin' ? 'admin' : (_roleFilter == 'Veteriner' ? 'vet' : 'owner');
      all = all.where((u) => u['role'] == roleCode).toList();
    }
    if (_banFilter == 'Banlı') all = all.where((u) => u['is_banned'] == true).toList();
    if (_banFilter == 'Aktif') all = all.where((u) => u['is_banned'] == false).toList();
    return all;
  }

  // Kullanıcıyı banlama / ban kaldırma fonksiyonu
  Future<void> _toggleBan(String id, bool currentStatus) async {
    try {
      await Supabase.instance.client
          .from('profiles')
          .update({'is_banned': !currentStatus})
          .eq('id', id);

      setState(() {
        _usersFuture = _fetchUsers(); // Veriyi yenile
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(!currentStatus ? 'Kullanıcı banlandı.' : 'Kullanıcının banı kaldırıldı.'),
            backgroundColor: !currentStatus ? Colors.red : Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Tasarımsal İyileştirme: İki Satırlı Filtre Alanı
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _roleFilter,
                  decoration: const InputDecoration(labelText: 'Rol', border: OutlineInputBorder()),
                  items: ['Tümü', 'Admin', 'Veteriner', 'Kullanıcı'].map((String value) {
                    return DropdownMenuItem<String>(value: value, child: Text(value));
                  }).toList(),
                  onChanged: (newValue) {
                    setState(() {
                      _roleFilter = newValue!;
                      _usersFuture = _fetchUsers();
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _banFilter,
                  decoration: const InputDecoration(labelText: 'Durum', border: OutlineInputBorder()),
                  items: ['Tümü', 'Aktif', 'Banlı'].map((String value) {
                    return DropdownMenuItem<String>(value: value, child: Text(value));
                  }).toList(),
                  onChanged: (newValue) {
                    setState(() {
                      _banFilter = newValue!;
                      _usersFuture = _fetchUsers();
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _usersFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              if (snapshot.hasError) return Center(child: Text('Hata: ${snapshot.error}'));
              
              final users = snapshot.data ?? [];
              if (users.isEmpty) return const Center(child: Text('Kriterlere uygun kullanıcı bulunamadı.'));

              return ListView.builder(
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  final bool isBanned = user['is_banned'] == true;
                  final String role = user['role'] ?? 'Bilinmiyor';
                  final bool isAdmin = role == 'admin';

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isAdmin ? Colors.purple : (role == 'vet' ? Colors.green : Colors.blue),
                        child: Icon(
                          isAdmin ? Icons.admin_panel_settings : (role == 'vet' ? Icons.medical_services : Icons.person),
                          color: Colors.white,
                        ),
                      ),
                      title: Text(user['full_name'] ?? 'İsimsiz', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text('Rol: ${role.toUpperCase()}'),
                          if (user['phone'] != null && user['phone'].toString().isNotEmpty)
                            Text('Tel: ${user['phone']}'),
                          if (isBanned)
                            const Text('DURUM: BANLI', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      trailing: isAdmin 
                          ? const SizedBox.shrink() 
                          : ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isBanned ? Colors.green : Colors.red,
                              ),
                              onPressed: () => _toggleBan(user['id'], isBanned),
                              icon: Icon(isBanned ? Icons.check_circle : Icons.block, color: Colors.white, size: 18),
                              label: Text(
                                isBanned ? 'Ban Kaldır' : 'Banla',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 4. İLAN MODERASYONU TAB'I (Soft Delete Eklendi)
// ============================================================================
class _PostModerationTab extends StatefulWidget {
  const _PostModerationTab();

  @override
  State<_PostModerationTab> createState() => _PostModerationTabState();
}

class _PostModerationTabState extends State<_PostModerationTab> {
  late Future<List<Map<String, dynamic>>> _postsFuture;

  String _searchQuery = '';
  String _typeFilter = 'Tümü'; // 'Tümü', 'Kayıp', 'Bulunan'

  @override
  void initState() {
    super.initState();
    _postsFuture = _fetchPosts();
  }

  // İlanları çek, soft delete (is_deleted = true) olanları gizle
  Future<List<Map<String, dynamic>>> _fetchPosts() async {
    try {
      var query = Supabase.instance.client
          .from('lost_found_posts')
          .select('*, profiles(full_name)')
          .eq('is_deleted', false);

      if (_typeFilter != 'Tümü') {
        String postType = _typeFilter == 'Kayıp' ? 'lost' : 'found';
        query = query.eq('post_type', postType);
      }

      final res = await query.order('created_at', ascending: false);
      List<Map<String, dynamic>> results = (res as List).map((e) => e as Map<String, dynamic>).toList();

      if (results.isEmpty) return _demoAdminPosts();

      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        results = results.where((post) {
          final title = (post['title'] ?? '').toLowerCase();
          final city = (post['city'] ?? '').toLowerCase();
          final ownerData = post['profiles'] as Map<String, dynamic>?;
          final ownerName = (ownerData?['full_name'] ?? '').toLowerCase();
          return title.contains(q) || city.contains(q) || ownerName.contains(q);
        }).toList();
      }

      return results;
    } catch (e) {
      return _demoAdminPosts();
    }
  }

  List<Map<String, dynamic>> _demoAdminPosts() {
    var list = [
      {'id': 'dap1', 'title': 'Kayıp Golden Retriever - Çankaya', 'post_type': 'lost', 'city': 'Ankara', 'image_url': null, 'is_deleted': false, 'created_at': DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(), 'profiles': {'full_name': 'Ali Demir'}},
      {'id': 'dap2', 'title': 'Bulunan Tekir Kedi - Kadıköy', 'post_type': 'found', 'city': 'İstanbul', 'image_url': null, 'is_deleted': false, 'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(), 'profiles': {'full_name': 'Elif Yıldız'}},
    ];

    if (_typeFilter != 'Tümü') {
      String postType = _typeFilter == 'Kayıp' ? 'lost' : 'found';
      list = list.where((p) => p['post_type'] == postType).toList();
    }

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((post) {
        final title = (post['title'] as String).toLowerCase();
        final city = (post['city'] as String).toLowerCase();
        final ownerName = ((post['profiles'] as Map)['full_name'] as String).toLowerCase();
        return title.contains(q) || city.contains(q) || ownerName.contains(q);
      }).toList();
    }

    return list;
  }

  // İlanı soft delete yöntemi ile sil
  Future<void> _deletePost(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('İlanı Sil'),
        content: const Text('Bu ilanı sistemden silmek istediğinize emin misiniz? (İlan tamamen silinmez, gizlenir)'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('İptal')),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text('Sil', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // Veritabanından kalıcı olarak silmek (delete) yerine güncelliyoruz (soft delete)
      await Supabase.instance.client
          .from('lost_found_posts')
          .update({'is_deleted': true}) // is_deleted bayrağını işaretle
          .eq('id', id);

      setState(() {
        _postsFuture = _fetchPosts();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('İlan silindi (Soft Delete).'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ARAMA VE FİLTRELEME ALANI
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              TextField(
                decoration: InputDecoration(
                  labelText: 'İlan Başlığı, Şehir veya Sahibi Ara...',
                  prefixIcon: const Icon(Icons.search_rounded, color: Colors.red),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).scaffoldBackgroundColor,
                ),
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val;
                    _postsFuture = _fetchPosts();
                  });
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _typeFilter,
                decoration: InputDecoration(
                  labelText: 'İlan Türü',
                  prefixIcon: const Icon(Icons.filter_list_rounded, color: Colors.red),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                items: ['Tümü', 'Kayıp', 'Bulunan'].map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (newValue) {
                  setState(() {
                    _typeFilter = newValue!;
                    _postsFuture = _fetchPosts();
                  });
                },
              ),
            ],
          ),
        ),

        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _postsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              if (snapshot.hasError) return Center(child: Text('Hata: ${snapshot.error}'));
              
              final posts = snapshot.data ?? [];
              if (posts.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('Aradığınız kriterlere uygun ilan bulunamadı.', style: TextStyle(color: Colors.grey, fontSize: 16)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: posts.length,
                itemBuilder: (context, index) {
                  final post = posts[index];
                  final isLost = post['post_type'] == 'lost';
                  final profile = post['profiles'] as Map<String, dynamic>?;
                  final ownerName = profile != null ? profile['full_name'] : 'Bilinmiyor';
                  final city = post['city'] ?? 'Şehir Belirtilmemiş';

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: isLost ? Colors.red[100] : Colors.green[100],
                          borderRadius: BorderRadius.circular(8),
                          image: post['image_url'] != null
                              ? DecorationImage(
                                  image: NetworkImage(post['image_url']),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: post['image_url'] == null
                            ? Icon(isLost ? Icons.search : Icons.check_circle, 
                                color: isLost ? Colors.red : Colors.green)
                            : null,
                      ),
                      title: Text(post['title'] ?? 'Başlıksız', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text('Ekleyen: $ownerName | $city'),
                          Text('Tarih: ${post['created_at'].toString().split('T')[0]}'),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deletePost(post['id']),
                        tooltip: 'İlanı Sil',
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 5. SİSTEM AYARLARI TAB'I (Yeni Eklenen Tür/Kategori Yönetimi)
// ============================================================================
class _SystemSettingsTab extends StatefulWidget {
  const _SystemSettingsTab();

  @override
  State<_SystemSettingsTab> createState() => _SystemSettingsTabState();
}

class _SystemSettingsTabState extends State<_SystemSettingsTab> {
  late Future<List<Map<String, dynamic>>> _speciesFuture;
  late Future<List<Map<String, dynamic>>> _categoriesFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _speciesFuture = _fetchSpecies();
      _categoriesFuture = _fetchCategories();
    });
  }

  // Hayvan türlerini çek
  Future<List<Map<String, dynamic>>> _fetchSpecies() async {
    try {
      final res = await Supabase.instance.client.from('pet_species').select().order('name');
      final results = (res as List).map((e) => e as Map<String, dynamic>).toList();
      if (results.isEmpty) return [{'id': 1, 'name': 'Köpek'}, {'id': 2, 'name': 'Kedi'}, {'id': 3, 'name': 'Kuş'}, {'id': 4, 'name': 'Küçük Dostlar'}, {'id': 5, 'name': 'Sürüngen'}];
      return results;
    } catch (e) {
      return [{'id': 1, 'name': 'Köpek'}, {'id': 2, 'name': 'Kedi'}, {'id': 3, 'name': 'Kuş'}, {'id': 4, 'name': 'Küçük Dostlar'}, {'id': 5, 'name': 'Sürüngen'}];
    }
  }

  // Ürün kategorilerini çek
  Future<List<Map<String, dynamic>>> _fetchCategories() async {
    try {
      final res = await Supabase.instance.client.from('shop_categories').select().order('name');
      final results = (res as List).map((e) => e as Map<String, dynamic>).toList();
      if (results.isEmpty) return [{'id': 1, 'name': 'Mama'}, {'id': 2, 'name': 'Aksesuar'}, {'id': 3, 'name': 'Sağlık'}, {'id': 4, 'name': 'Bakım'}, {'id': 5, 'name': 'Takviye'}];
      return results;
    } catch (e) {
      return [{'id': 1, 'name': 'Mama'}, {'id': 2, 'name': 'Aksesuar'}, {'id': 3, 'name': 'Sağlık'}, {'id': 4, 'name': 'Bakım'}, {'id': 5, 'name': 'Takviye'}];
    }
  }

  // Yeni tür veya kategori eklemek için diyalog penceresi
  Future<void> _showAddDialog(String title, String table) async {
    String newValue = '';
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Yeni $title Ekle'),
        content: TextField(
          autofocus: true,
          decoration: InputDecoration(hintText: '$title adı girin'),
          onChanged: (val) => newValue = val,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text('Ekle'),
          ),
        ],
      ),
    );

    if (result == true && newValue.trim().isNotEmpty) {
      try {
        await Supabase.instance.client.from(table).insert({'name': newValue.trim()});
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Eklendi!'), backgroundColor: Colors.green));
        _loadData(); // Verileri yenile
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e')));
      }
    }
  }

  // Tür veya kategori silme işlemi
  Future<void> _deleteItem(String table, int id) async {
    try {
      await Supabase.instance.client.from(table).delete().eq('id', id);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Silindi!'), backgroundColor: Colors.red));
      _loadData(); // Verileri yenile
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: Bu kayıt kullanılıyor olabilir, silinemedi.')));
    }
  }

  Widget _buildListSection(String title, Future<List<Map<String, dynamic>>> futureData, String table) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)),
                IconButton(
                  icon: const Icon(Icons.add_circle, color: Colors.blue),
                  onPressed: () => _showAddDialog(title, table),
                  tooltip: 'Yeni Ekle',
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: futureData,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (snapshot.hasError) return const Center(child: Text('Veri çekilemedi. (Tablo eksik olabilir)'));
                
                final items = snapshot.data ?? [];
                if (items.isEmpty) return const Center(child: Text('Kayıt yok.'));

                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      title: Text(item['name']),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _deleteItem(table, item['id']),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _buildListSection('Hayvan Türleri', _speciesFuture, 'pet_species'),
        const VerticalDivider(width: 1),
        _buildListSection('Mağaza Kategorileri', _categoriesFuture, 'shop_categories'),
      ],
    );
  }
}
