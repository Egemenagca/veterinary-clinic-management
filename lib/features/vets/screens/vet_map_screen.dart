// lib/features/vets/screens/vet_map_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:vet_app/features/appointments/screens/book_appointment_screen.dart';
import 'package:vet_app/core/services/location_service.dart';
import 'package:vet_app/core/theme/app_theme.dart';

class VetMapScreen extends StatefulWidget {
  const VetMapScreen({super.key});

  @override
  State<VetMapScreen> createState() => _VetMapScreenState();
}

class _VetMapScreenState extends State<VetMapScreen> {
  final MapController _mapController = MapController();
  List<Map<String, dynamic>> _vets = [];
  bool _isLoading = true;
  bool _showOnlyEmergency = false;

  // Varsayılan Türkiye Merkezi
  LatLng _mapCenter = const LatLng(39.92077, 32.85411); 
  double _currentZoom = 5.5;
  Position? _userPosition;

  @override
  void initState() {
    super.initState();
    _initializeMap();
  }

  Future<void> _initializeMap() async {
    // 1. Kullanıcı konumunu al (izin verirse)
    final position = await LocationService.getCurrentPosition();
    if (position != null && mounted) {
      setState(() {
        _userPosition = position;
        _mapCenter = LatLng(position.latitude, position.longitude);
        _currentZoom = 13.0; // Kullanıcı konumuna yaklaş
      });
    }

    // 2. Veterinerleri çek
    await _fetchVetsWithCoordinates();
  }

  Future<void> _fetchVetsWithCoordinates() async {
    try {
      final response = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('role', 'vet')
          .eq('vet_status', 'approved');

      final List<Map<String, dynamic>> allVets = response.map((e) => Map<String, dynamic>.from(e)).toList();
      
      final validVets = allVets.where((vet) => vet['lat'] != null && vet['lng'] != null).toList();

      if (validVets.isEmpty) {
        validVets.addAll(_getDemoVets());
      }

      if (mounted) {
        setState(() {
          _vets = validVets;
          _isLoading = false;
        });

        // Eğer kullanıcı konumu izni vermediyse ve veterinerler varsa ilk veterinere odaklan
        if (_userPosition == null && validVets.isNotEmpty) {
          final firstLat = validVets.first['lat'] as double;
          final firstLng = validVets.first['lng'] as double;
          _mapController.move(LatLng(firstLat, firstLng), 10.0);
        } else if (_userPosition != null) {
          _mapController.move(_mapCenter, _currentZoom);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _vets = _getDemoVets();
          _isLoading = false;
        });

        if (_userPosition == null && _vets.isNotEmpty) {
          final firstLat = _vets.first['lat'] as double;
          final firstLng = _vets.first['lng'] as double;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _mapController.move(LatLng(firstLat, firstLng), 10.0);
            }
          });
        }
      }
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
      },

      // ── GAZİANTEP ──
      {
        'id': 'demo_vet_4',
        'full_name': 'Dr. Kemal Arslan',
        'clinic_name': 'Gaziantep Pati Veteriner Kliniği',
        'city': 'Gaziantep',
        'lat': 37.0662,
        'lng': 37.3833,
        'is_emergency': true,
        'consultation_fee': 280.0,
      },
      {
        'id': 'demo_vet_5',
        'full_name': 'Dr. Fatma Şahin',
        'clinic_name': 'Şahinbey Veteriner Kliniği',
        'city': 'Gaziantep',
        'lat': 37.0760,
        'lng': 37.3624,
        'is_emergency': false,
        'consultation_fee': 250.0,
      },
      {
        'id': 'demo_vet_6',
        'full_name': 'Dr. Hasan Yıldız',
        'clinic_name': 'Yıldız Hayvan Hastanesi',
        'city': 'Gaziantep',
        'lat': 37.0512,
        'lng': 37.3761,
        'is_emergency': true,
        'consultation_fee': 320.0,
      },
      {
        'id': 'demo_vet_7',
        'full_name': 'Dr. Selin Öztürk',
        'clinic_name': 'Selin Veteriner Kliniği',
        'city': 'Gaziantep',
        'lat': 37.0855,
        'lng': 37.4012,
        'is_emergency': false,
        'consultation_fee': 200.0,
      },
    ];
  }

  void _showVetDetailsModal(Map<String, dynamic> vet) {
    final clinicName = vet['clinic_name'] ?? 'Klinik Adı Yok';
    final vetName = vet['full_name'] ?? 'İsimsiz Hekim';
    final city = vet['city'] ?? 'Şehir Bilinmiyor';
    final lat = vet['lat'] as double;
    final lng = vet['lng'] as double;
    
    double? distance;
    if (_userPosition != null) {
      distance = LocationService.calculateDistanceInKm(
        _userPosition!.latitude,
        _userPosition!.longitude,
        lat,
        lng,
      );
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTeal.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.local_hospital_rounded, color: AppColors.primaryTeal, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          clinicName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$vetName - $city',
                          style: TextStyle(
                            fontSize: 15,
                            color: Theme.of(context).textTheme.bodyMedium?.color,
                          ),
                        ),
                        if (distance != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.directions_walk_rounded, color: AppColors.accentGold, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                '${distance.toStringAsFixed(1)} km uzakta',
                                style: const TextStyle(color: AppColors.accentGold, fontWeight: FontWeight.bold),
                              )
                            ],
                          ),
                        ]
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final encodedName = Uri.encodeComponent(clinicName);
                        final googleMapsAppUrl =
                            'google.navigation:q=$lat,$lng&mode=d';

                        final appUri = Uri.parse(googleMapsAppUrl);
                        final webUri = Uri.parse(
                            'https://www.google.com/maps/dir/?api=1'
                            '&destination=$lat,$lng'
                            '&destination_place_name=$encodedName'
                            '&travelmode=driving');

                        // Önce Google Maps uygulamasını aç, açılamazsa web'e git
                        if (await canLaunchUrl(appUri)) {
                          await launchUrl(
                            appUri,
                            mode: LaunchMode.externalApplication,
                          );
                        } else {
                          await launchUrl(
                            webUri,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.directions_rounded),
                      label: const Text('Yol Tarifi'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BookAppointmentScreen(
                              vetData: vet,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryTeal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.calendar_month_rounded),
                      label: const Text('Randevu Al'),
                    ),
                  ),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredVets = _showOnlyEmergency
        ? _vets.where((vet) => vet['is_emergency'] == true).toList()
        : _vets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Haritada Veterinerler'),
        actions: [
          Row(
            children: [
              const Text('7/24 Acil', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              Switch(
                value: _showOnlyEmergency,
                activeTrackColor: AppColors.error,
                activeThumbColor: Colors.white,
                onChanged: (val) {
                  setState(() {
                    _showOnlyEmergency = val;
                  });
                },
              ),
            ],
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _mapCenter,
                    initialZoom: _currentZoom,
                    maxZoom: 18.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.vetapp.googlemaps',
                    ),
                    MarkerLayer(
                      markers: [
                        // Kullanıcı konumu markeri
                        if (_userPosition != null)
                          Marker(
                            point: LatLng(_userPosition!.latitude, _userPosition!.longitude),
                            width: 60,
                            height: 60,
                            child: const Column(
                              children: [
                                Icon(Icons.person_pin_circle_rounded, color: AppColors.accentPurple, size: 48),
                              ],
                            ),
                          ),
                        
                        // Veteriner markerları
                        ...filteredVets.map((vet) {
                          final lat = vet['lat'] as double;
                          final lng = vet['lng'] as double;
                          final isEmergency = vet['is_emergency'] == true;

                          return Marker(
                            point: LatLng(lat, lng),
                            width: 50,
                            height: 50,
                            child: GestureDetector(
                              onTap: () => _showVetDetailsModal(vet),
                              child: Column(
                                children: [
                                  Icon(
                                    isEmergency ? Icons.local_hospital_rounded : Icons.location_on_rounded,
                                    color: isEmergency ? AppColors.error : AppColors.primaryTeal,
                                    size: 40,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ],
                ),
                
                if (filteredVets.isEmpty)
                  Positioned(
                    bottom: 40,
                    left: 20,
                    right: 20,
                    child: Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: AppColors.error),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Harita üzerinde konumu girilmiş hiçbir "veteriner" bulunamadı.',
                              style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
              ],
            ),
      floatingActionButton: _userPosition != null
          ? FloatingActionButton(
              onPressed: () {
                _mapController.move(LatLng(_userPosition!.latitude, _userPosition!.longitude), 14.0);
              },
              backgroundColor: Theme.of(context).cardColor,
              child: const Icon(Icons.my_location_rounded, color: AppColors.primaryTeal),
            )
          : null,
    );
  }
}
