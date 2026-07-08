// lib/features/vets/screens/vet_list_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:vet_app/features/appointments/screens/book_appointment_screen.dart';
import 'package:vet_app/features/vets/screens/vet_map_screen.dart';
import 'package:vet_app/features/chat/screens/chat_payment_screen.dart';
import 'package:vet_app/core/services/location_service.dart';
import 'package:vet_app/core/theme/app_theme.dart';
import 'package:vet_app/core/utils/error_handler.dart';

class VetListScreen extends StatefulWidget {
  final String? searchQuery;
  final Map<String, dynamic>? petData;
  const VetListScreen({super.key, this.searchQuery, this.petData});

  @override
  State<VetListScreen> createState() => _VetListScreenState();
}

class _VetListScreenState extends State<VetListScreen> {
  late final TextEditingController _searchController;
  late Future<List<Map<String, dynamic>>> _vetsFuture;
  List<Map<String, dynamic>> _allVets = [];
  List<Map<String, dynamic>> _filteredVets = [];
  bool _isSearching = false;
  Position? _userPosition;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchQuery);
    _isSearching = widget.searchQuery != null && widget.searchQuery!.isNotEmpty;
    
    _vetsFuture = _initializeData();
  }

  Future<List<Map<String, dynamic>>> _initializeData() async {
    // 1. Kullanıcı konumunu al (Eğer izin verirse)
    _userPosition = await LocationService.getCurrentPosition();
    
    // 2. Veterinerleri Çek
    final vets = await _fetchVets();
    
    // 3. Mesafeleri hesapla ve ekle
    if (_userPosition != null) {
      for (var vet in vets) {
        if (vet['lat'] != null && vet['lng'] != null) {
          final distance = LocationService.calculateDistanceInKm(
            _userPosition!.latitude,
            _userPosition!.longitude,
            vet['lat'] as double,
            vet['lng'] as double,
          );
          vet['distance'] = distance;
        } else {
          vet['distance'] = double.infinity; // Konumu olmayanlar en sona gitsin
        }
      }
      // Mesafeye göre sırala
      vets.sort((a, b) => (a['distance'] as double).compareTo(b['distance'] as double));
    }

    setState(() {
      _allVets = vets;
      _filterVets(_searchController.text);
    });

    return vets;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterVets(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredVets = List.from(_allVets);
      });
      return;
    }

    final lowerQuery = query.toLowerCase();
    setState(() {
      _filteredVets = _allVets.where((vet) {
        final clinicName = (vet['clinic_name'] ?? '').toString().toLowerCase();
        final fullName = (vet['full_name'] ?? '').toString().toLowerCase();
        final city = (vet['city'] ?? '').toString().toLowerCase();
        return clinicName.contains(lowerQuery) ||
            fullName.contains(lowerQuery) ||
            city.contains(lowerQuery);
      }).toList();
    });
  }

  Future<List<Map<String, dynamic>>> _fetchVets() async {
    try {
      final response = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('role', 'vet')
          .eq('vet_status', 'approved');

      final List<Map<String, dynamic>> fetchedVets = response.map((item) => Map<String, dynamic>.from(item)).toList();

      if (fetchedVets.isEmpty) {
        return _getDemoVets();
      }
      return fetchedVets;
    } catch (e) {
      return _getDemoVets();
    }
  }

  List<Map<String, dynamic>> _getDemoVets() {
    return [
      {
        'id': 'demo_vet_1',
        'full_name': 'Dr. Ayşe Yılmaz',
        'clinic_name': 'Pati Dostları Veteriner Kliniği',
        'city': 'Ankara',
        'lat': 39.92077,
        'lng': 32.85411,
        'is_emergency': true,
        'consultation_fee': 350.0,
      },
      {
        'id': 'demo_vet_2',
        'full_name': 'Dr. Mehmet Kaya',
        'clinic_name': 'Sağlıklı Patiler',
        'city': 'İstanbul',
        'lat': 41.0082,
        'lng': 28.9784,
        'is_emergency': false,
        'consultation_fee': 400.0,
      },
      {
        'id': 'demo_vet_3',
        'full_name': 'Dr. Zeynep Çelik',
        'clinic_name': 'Mutlu Hayvanlar Kliniği',
        'city': 'İzmir',
        'lat': 38.4192,
        'lng': 27.1287,
        'is_emergency': true,
        'consultation_fee': 300.0,
      }
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Klinik, veteriner veya şehir ara...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                ),
                style: const TextStyle(fontSize: 16),
                onChanged: _filterVets,
              )
            : const Text('Veterinerler', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: !_isSearching,
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close_rounded : Icons.search_rounded),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchController.clear();
                  _filterVets('');
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _vetsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && _allVets.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError && _allVets.isEmpty) {
            return Center(child: Text(ErrorHandler.getMessage(snapshot.error)));
          }

          if (_filteredVets.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.search_off_rounded, size: 64, color: Theme.of(context).dividerColor),
                  const SizedBox(height: 16),
                  Text(
                    'Aradığınız kriterlere uygun veteriner bulunamadı.',
                    style: TextStyle(fontSize: 16, color: Theme.of(context).textTheme.bodySmall?.color),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _filteredVets.length,
            itemBuilder: (context, index) {
              final vet = _filteredVets[index];
              final clinicName = vet['clinic_name'] ?? 'Klinik Adı Yok';
              final vetName = vet['full_name'] ?? 'İsimsiz';
              final city = vet['city'] ?? 'Şehir Yok';
              final isEmergency = vet['is_emergency'] == true;
              final distance = vet['distance'] as double?;

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Theme.of(context).dividerColor),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _showVetOptions(context, vet),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTeal.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.local_hospital_rounded, color: AppColors.primaryTeal, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                clinicName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                vetName,
                                style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: 15),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.location_on_rounded, size: 14, color: Theme.of(context).textTheme.bodySmall?.color),
                                  const SizedBox(width: 4),
                                  Text(city, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13)),
                                  
                                  if (distance != null && distance != double.infinity) ...[
                                    const SizedBox(width: 12),
                                    Icon(Icons.directions_walk_rounded, size: 14, color: AppColors.accentGold),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${distance.toStringAsFixed(1)} km', 
                                      style: const TextStyle(color: AppColors.accentGold, fontSize: 13, fontWeight: FontWeight.bold)
                                    ),
                                  ]
                                ],
                              ),
                              if (isEmergency) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.error.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.warning_rounded, color: AppColors.error, size: 12),
                                      SizedBox(width: 4),
                                      Text('Acil Müdahale', style: TextStyle(color: AppColors.error, fontSize: 11, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                              ]
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const VetMapScreen(),
            ),
          );
        },
        backgroundColor: AppColors.primaryTeal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.map_rounded),
        label: const Text('Haritada Gör', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  void _showVetOptions(BuildContext context, Map<String, dynamic> vet) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Wrap(
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                  child: Text(vet['clinic_name'] ?? 'Klinik', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppColors.primaryTeal.withValues(alpha: 0.1), shape: BoxShape.circle),
                    child: const Icon(Icons.calendar_month_rounded, color: AppColors.primaryTeal),
                  ),
                  title: const Text('Klinik Randevusu Al'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => BookAppointmentScreen(vetData: vet, petData: widget.petData)),
                    );
                  },
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppColors.accentPurple.withValues(alpha: 0.1), shape: BoxShape.circle),
                    child: const Icon(Icons.chat_bubble_rounded, color: AppColors.accentPurple),
                  ),
                  title: const Text('Online Danışmanlık Al'),
                  subtitle: Text('Sohbet Ücreti: ${vet['consultation_fee'] ?? '0.00'} TL'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => ChatPaymentScreen(vetData: vet, petData: widget.petData)),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
