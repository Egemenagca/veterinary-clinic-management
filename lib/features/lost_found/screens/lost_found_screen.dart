// lib/features/lost_found/screens/lost_found_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:vet_app/features/lost_found/screens/lost_found_detail_screen.dart';

import 'package:vet_app/core/services/location_service.dart';
import 'package:vet_app/core/theme/app_theme.dart';
import 'package:vet_app/core/utils/error_handler.dart';

class LostFoundScreen extends StatefulWidget {
  const LostFoundScreen({super.key});

  @override
  State<LostFoundScreen> createState() => _LostFoundScreenState();
}

class _LostFoundScreenState extends State<LostFoundScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  String _currentFilter = 'all'; // 'all', 'lost', 'found'
  Position? _userPosition;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _currentFilter = ['all', 'lost', 'found'][_tabController.index];
        });
        _loadPosts();
      }
    });
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    _userPosition = await LocationService.getCurrentPosition();
    await _loadPosts();
  }

  Future<void> _loadPosts() async {
    setState(() => _isLoading = true);
    try {
      List<Map<String, dynamic>> response;

      var query = Supabase.instance.client
          .from('lost_found_posts')
          .select('*, profiles:user_id(full_name, phone)')
          .eq('status', 'active');

      if (_currentFilter != 'all') {
        query = query.eq('post_type', _currentFilter);
      }

      if (_searchQuery.isNotEmpty) {
        query = query.ilike('city', '%$_searchQuery%');
      }

      final raw = await query.order('created_at', ascending: false);
      response = (raw as List).map((e) => Map<String, dynamic>.from(e)).toList();

      if (response.isEmpty) {
        response = _demoLostFoundPosts();
        if (_searchQuery.isNotEmpty) {
          response = response.where((p) => p['city'].toString().toLowerCase().contains(_searchQuery.toLowerCase())).toList();
        }
      }

      // Mesafe Hesaplama
      if (_userPosition != null) {
        for (var post in response) {
          if (post['latitude'] != null && post['longitude'] != null) {
            post['distance'] = LocationService.calculateDistanceInKm(
              _userPosition!.latitude,
              _userPosition!.longitude,
              post['latitude'] as double,
              post['longitude'] as double,
            );
          } else {
            post['distance'] = double.infinity;
          }
        }
        
        // Mesafe hesaplandıktan sonra önce tarihe sonra mesafeye göre sıralayabiliriz
        // Şimdilik en yakınları üste koyalım
        response.sort((a, b) {
          double distA = a['distance'] as double? ?? double.infinity;
          double distB = b['distance'] as double? ?? double.infinity;
          return distA.compareTo(distB);
        });
      }

      if (mounted) {
        setState(() {
          _posts = response;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _posts = _demoLostFoundPosts();
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _demoLostFoundPosts() {
    final now = DateTime.now();
    final demoPosts = [
      {
        'id': 'demo_post_1',
        'user_id': 'demo_user_1',
        'post_type': 'lost',
        'title': 'Pamuk Kadıköy Moda\'da Kayboldu!',
        'description': 'Beyaz renkli, sağ gözü mavi sol gözü yeşil Van kedimiz kayboldu. Tasmasında isim etiketi var. Çok uysal, insanlara yaklaşır. Görenlerin arama yapması rica olunur.',
        'contact_phone': '0555 444 55 66',
        'city': 'İstanbul',
        'latitude': 40.9833,
        'longitude': 29.0249,
        'image_url': 'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba?w=400',
        'status': 'active',
        'created_at': now.subtract(const Duration(hours: 5)).toIso8601String(),
        'profiles': {'full_name': 'Ahmet Can', 'phone': '0555 444 55 66'},
      },
      {
        'id': 'demo_post_2',
        'user_id': 'demo_user_2',
        'post_type': 'found',
        'title': 'Bornova\'da Kırmızı Tasmalı Golden Retriever Bulundu',
        'description': 'Bornova parkında sahipsiz Golden Retriever cinsi köpek bulundu. Çok uysal ve terbiyeli. Veteriner kontrolünden geçirildi, sağlıklı. Sahibi varsa lütfen iletişime geçsin.',
        'contact_phone': '0555 666 77 88',
        'city': 'İzmir',
        'latitude': 38.4590,
        'longitude': 27.2234,
        'image_url': 'https://images.unsplash.com/photo-1552053831-71594a27632d?w=400',
        'status': 'active',
        'created_at': now.subtract(const Duration(days: 1)).toIso8601String(),
        'profiles': {'full_name': 'Mehmet Çelik', 'phone': '0555 666 77 88'},
      },
      {
        'id': 'demo_post_3',
        'user_id': 'demo_user_3',
        'post_type': 'lost',
        'title': 'Duman Çankaya\'da Görüldü Mü?',
        'description': 'Gri renkli, şişman İngiliz kısa tüylü kedimiz kayıp. Kısık sesi vardır. Görenlerin iletişime geçmesi rica olunur. Maddi ödül verilecektir.',
        'contact_phone': '0555 555 66 77',
        'city': 'Ankara',
        'latitude': 39.9208,
        'longitude': 32.8541,
        'image_url': 'https://images.unsplash.com/photo-1573865526739-10659fec78a5?w=400',
        'status': 'active',
        'created_at': now.subtract(const Duration(days: 2)).toIso8601String(),
        'profiles': {'full_name': 'Elif Tekin', 'phone': '0555 555 66 77'},
      },
      {
        'id': 'demo_post_4',
        'user_id': 'demo_user_4',
        'post_type': 'lost',
        'title': 'Şanslı Şişli Meydanı Civarında Kayboldu',
        'description': 'Siyam cinsi, mavi gözlü, krem-kahverengi renkli kedimiz balkondan atlayıp kaçtı. İsmine tepki verir. Çok sosyal bir kedi. Lütfen 7/24 aranabilir.',
        'contact_phone': '0555 777 88 99',
        'city': 'İstanbul',
        'latitude': 41.0603,
        'longitude': 28.9877,
        'image_url': 'https://images.unsplash.com/photo-1513245543132-31f507417b26?w=400',
        'status': 'active',
        'created_at': now.subtract(const Duration(days: 3)).toIso8601String(),
        'profiles': {'full_name': 'Zeynep Şahin', 'phone': '0555 777 88 99'},
      },
      {
        'id': 'demo_post_5',
        'user_id': 'demo_user_5',
        'post_type': 'found',
        'title': 'Beşiktaş\'ta Hasta Sokak Kedisi Bulundu',
        'description': 'Beşiktaş meydanında yaralı halde sokak kedisi bulundu. Veteriner kliniğine teslim edildi. Tedavisi devam ediyor. Sahiplenebilecek olan varsa iletişime geçsin.',
        'contact_phone': '0555 444 55 66',
        'city': 'İstanbul',
        'latitude': 41.0428,
        'longitude': 29.0069,
        'image_url': 'https://images.unsplash.com/photo-1513360371669-4adf3dd7dff8?w=400',
        'status': 'active',
        'created_at': now.subtract(const Duration(days: 4)).toIso8601String(),
        'profiles': {'full_name': 'Ahmet Can', 'phone': '0555 444 55 66'},
      },
    ];

    if (_currentFilter == 'all') return demoPosts;
    return demoPosts.where((p) => p['post_type'] == _currentFilter).toList();
  }

  Future<void> _deletePost(String postId, dynamic imageUrl) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Emin misiniz?'),
        content: const Text('Bu ilanı silmek istediğinizden emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true), 
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      if (imageUrl != null && imageUrl.toString().isNotEmpty) {
        try {
          final fileName = imageUrl.toString().split('/').last;
          await Supabase.instance.client.storage.from('lost_found_images').remove([fileName]);
        } catch (_) {}
      }
      
      await Supabase.instance.client.from('lost_found_posts').delete().eq('id', postId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('İlan silindi'), backgroundColor: AppColors.success));
        _loadPosts();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorHandler.getMessage(e)), backgroundColor: AppColors.error));
      }
    }
  }

  void _openNewPostDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const _AddLostFoundPostScreen()),
    ).then((_) => _loadData());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kayıp & Bulundu'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primaryTeal,
          labelColor: AppColors.primaryTeal,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(icon: Icon(Icons.list_alt_rounded), text: 'Tümü'),
            Tab(icon: Icon(Icons.search_off_rounded), text: 'Kayıp'),
            Tab(icon: Icon(Icons.check_circle_outline_rounded), text: 'Bulundu'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Şehir ile ara...',
                prefixIcon: const Icon(Icons.location_city_rounded),
                suffixIcon: _searchQuery.isNotEmpty 
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                          _loadPosts();
                        },
                      )
                    : IconButton(
                        icon: const Icon(Icons.search_rounded),
                        onPressed: () {
                          setState(() {
                            _searchQuery = _searchController.text.trim();
                          });
                          _loadPosts();
                        },
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onSubmitted: (value) {
                setState(() {
                  _searchQuery = value.trim();
                });
                _loadPosts();
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _posts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(color: Theme.of(context).cardColor, shape: BoxShape.circle),
                              child: Icon(Icons.pets_rounded, size: 72, color: Theme.of(context).dividerColor),
                            ),
                            const SizedBox(height: 16),
                            Text('Henüz ilan bulunmuyor', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 16)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadData,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _posts.length,
                    itemBuilder: (context, index) {
                      final post = _posts[index];
                      final isLost = post['post_type'] == 'lost';
                      final user = post['profiles'] as Map<String, dynamic>?;
                      final createdAt = DateTime.parse(post['created_at']).toLocal();
                      final dateStr = DateFormat('dd MMM yyyy', 'tr_TR').format(createdAt);
                      final distance = post['distance'] as double?;

                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => LostFoundDetailScreen(item: post),
                            ),
                          );
                        },
                        child: Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(color: Theme.of(context).dividerColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                            if (post['image_url'] != null && post['image_url'].toString().isNotEmpty)
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                child: Image.network(
                                  post['image_url'],
                                  height: 200,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsets.all(20.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: isLost ? AppColors.error.withValues(alpha: 0.1) : AppColors.success.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              isLost ? Icons.search_off_rounded : Icons.check_circle_rounded,
                                              size: 14,
                                              color: isLost ? AppColors.error : AppColors.success,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              isLost ? 'KAYIP' : 'BULUNDU',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: isLost ? AppColors.error : AppColors.success,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(dateStr, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 12)),
                                      if (post['user_id'] == Supabase.instance.client.auth.currentUser?.id) ...[
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () => _deletePost(post['id'].toString(), post['image_url']),
                                          child: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.error),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    post['title'],
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                                  ),
                                  if (post['description'] != null && post['description'].toString().isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      post['description'],
                                      style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  Divider(color: Theme.of(context).dividerColor),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      if (post['city'] != null) ...[
                                        Icon(Icons.location_on_rounded, size: 16, color: Theme.of(context).textTheme.bodySmall?.color),
                                        const SizedBox(width: 4),
                                        Text(post['city'], style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: 14)),
                                        const SizedBox(width: 16),
                                      ],
                                      Icon(Icons.person_rounded, size: 16, color: Theme.of(context).textTheme.bodySmall?.color),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          user?['full_name'] ?? 'Bilinmiyor', 
                                          style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: 14),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (distance != null && distance != double.infinity) ...[
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        const Icon(Icons.directions_walk_rounded, size: 16, color: AppColors.accentGold),
                                        const SizedBox(width: 4),
                                        Text('${distance.toStringAsFixed(1)} km uzakta', style: const TextStyle(color: AppColors.accentGold, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ],
                                  if (post['contact_phone'] != null) ...[
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        icon: const Icon(Icons.phone_rounded, size: 18),
                                        label: Text(post['contact_phone']),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: isLost ? AppColors.error : AppColors.success,
                                          side: BorderSide(color: isLost ? AppColors.error : AppColors.success),
                                          padding: const EdgeInsets.symmetric(vertical: 12),
                                        ),
                                        onPressed: () {},
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  ),
                ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewPostDialog,
        backgroundColor: AppColors.accentGold,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_alert_rounded),
        label: const Text('İlan Ver', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}

// ============================================
// YENİ İLAN EKLEME EKRANI
// ============================================
class _AddLostFoundPostScreen extends StatefulWidget {
  const _AddLostFoundPostScreen();

  @override
  State<_AddLostFoundPostScreen> createState() => _AddLostFoundPostScreenState();
}

class _AddLostFoundPostScreenState extends State<_AddLostFoundPostScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  String _postType = 'lost';
  File? _pickedImage;
  bool _isLoading = false;
  final _picker = ImagePicker();
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _fetchLocation();
  }

  Future<void> _fetchLocation() async {
    _currentPosition = await LocationService.getCurrentPosition();
  }

  Future<void> _pickImage() async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (picked != null) {
      setState(() => _pickedImage = File(picked.path));
    }
  }

  Future<String?> _uploadImage(File file) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return null;
    final fileName = '${user.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await Supabase.instance.client.storage.from('lost_found_images').upload(fileName, file);
    return Supabase.instance.client.storage.from('lost_found_images').getPublicUrl(fileName);
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Başlık zorunludur.')));
      return;
    }

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      String? imageUrl;
      if (_pickedImage != null) {
        imageUrl = await _uploadImage(_pickedImage!);
      }

      await Supabase.instance.client.from('lost_found_posts').insert({
        'user_id': user.id,
        'post_type': _postType,
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'contact_phone': _phoneCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'image_url': imageUrl,
        'latitude': _currentPosition?.latitude,
        'longitude': _currentPosition?.longitude,
        'status': 'active',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('İlanınız yayınlandı!'), backgroundColor: AppColors.success),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorHandler.getMessage(e)), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yeni İlan Ver')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Kaybolan Hayvan'),
                    selected: _postType == 'lost',
                    selectedColor: AppColors.error.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _postType = 'lost'),
                    avatar: const Icon(Icons.search_off_rounded, color: AppColors.error),
                    showCheckmark: false,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Bulduğum Hayvan'),
                    selected: _postType == 'found',
                    selectedColor: AppColors.success.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _postType = 'found'),
                    avatar: const Icon(Icons.pets_rounded, color: AppColors.success),
                    showCheckmark: false,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 180,
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: _pickedImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.file(_pickedImage!, fit: BoxFit.cover),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_rounded, size: 48, color: Theme.of(context).dividerColor),
                          const SizedBox(height: 12),
                          Text('Fotoğraf Ekle', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 24),

            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Başlık (Örn: Kayıp Altın Retriver)',
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
                prefixIcon: Icon(Icons.title_rounded),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Açıklama (Özellikler, bulunduğu yer...)',
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
                prefixIcon: Icon(Icons.description_rounded),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cityCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Şehir / Semt',
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
                      prefixIcon: Icon(Icons.location_on_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'İletişim Numarası',
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
                      prefixIcon: Icon(Icons.phone_rounded),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            ElevatedButton.icon(
              onPressed: _isLoading ? null : _submit,
              icon: _isLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.publish_rounded),
              label: const Text('İlanı Yayınla', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentGold,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
