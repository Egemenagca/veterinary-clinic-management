import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';

import 'package:vet_app/core/theme/app_theme.dart';
import 'package:vet_app/core/theme/theme_provider.dart';
import 'package:vet_app/features/appointments/screens/my_appointments_screen.dart';
import 'package:vet_app/features/auth/screens/login_screen.dart';
import 'package:vet_app/features/pets/screens/add_pet_screen.dart';
import 'package:vet_app/features/pets/screens/pet_detail_screen.dart';
import 'package:vet_app/features/vets/screens/vet_list_screen.dart';
import 'package:vet_app/features/chat/screens/chat_list_screen.dart';
import 'package:vet_app/features/home/screens/owner_menu_screen.dart';
import 'package:vet_app/features/vets/screens/vet_map_screen.dart';
import 'package:vet_app/core/utils/error_handler.dart';

class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  int _currentIndex = 0;

  // Tüm Ana Sekmeler
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const _DashboardTab(),
      const MyAppointmentsScreen(),
      const ChatListScreen(),
      const OwnerMenuScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Anasayfa',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Randevularım',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Mesajlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_outlined),
            selectedIcon: Icon(Icons.menu_rounded),
            label: 'Menü',
          ),
        ],
      ),
    );
  }
}

// ==========================================
// SEKME 1: PANELİM (Eski Ana Gövde)
class _DashboardTab extends StatefulWidget {
  const _DashboardTab();

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> {
  late Future<Map<String, dynamic>> _dashboardFuture;

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _fetchDashboardData();
  }

  Future<Map<String, dynamic>> _fetchDashboardData() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      return _demoDashboardData();
    }
    final userId = user.id;

    try {
      // 1. Fetch Profile Name
      String ownerName = '';
      try {
        final profileRes = await Supabase.instance.client
            .from('profiles')
            .select('full_name')
            .eq('id', userId)
            .maybeSingle();
        if (profileRes != null) {
          ownerName = profileRes['full_name'] ?? '';
        }
      } catch (_) {}

      // 2. Fetch Pets
      final response = await Supabase.instance.client
          .from('pets')
          .select()
          .eq('owner_id', userId)
          .eq('is_deleted', false);
          
      final pets = (response as List).map((item) => item as Map<String, dynamic>).toList();

      // 3. Fetch Vaccines in 7 days
      int upcomingVaccines = 0;
      final now = DateTime.now();
      final in7Days = now.add(const Duration(days: 7));

      for (var pet in pets) {
        final vaccines = pet['vaccine_info'] as List<dynamic>? ?? [];
        for (var v in vaccines) {
          if (v['next_date'] != null) {
            try {
              final nextDate = DateTime.parse(v['next_date']);
              if (nextDate.isAfter(now) && nextDate.isBefore(in7Days)) {
                upcomingVaccines++;
              }
            } catch (_) {}
          }
        }
      }

      // 4. Fetch Upcoming Appointments
      List<Map<String, dynamic>> upcomingAppointmentsList = [];
      try {
        final apptResponse = await Supabase.instance.client
            .from('appointments')
            .select('''
              id,
              appointment_date,
              status,
              pets ( name ),
              profiles:vet_id ( clinic_name, full_name )
            ''')
            .eq('owner_id', userId)
            .gte('appointment_date', now.toIso8601String())
            .order('appointment_date', ascending: true);

        upcomingAppointmentsList = (apptResponse as List)
            .map((item) => item as Map<String, dynamic>)
            .where((item) => item['status'] == 'confirmed' || item['status'] == 'pending')
            .toList();
      } catch (_) {}

      return {
        'ownerName': ownerName.isEmpty ? 'Kullanıcı' : ownerName,
        'pets': pets,
        'upcomingVaccines': upcomingVaccines,
        'upcomingAppointments': upcomingAppointmentsList.length,
        'upcomingAppointmentsList': upcomingAppointmentsList,
      };
    } catch (e) {
      return _demoDashboardData();
    }
  }

  Map<String, dynamic> _demoDashboardData() {
    final now = DateTime.now();
    return {
      'ownerName': 'Misafir',
      'pets': <Map<String, dynamic>>[
        {
          'id': 'demo_pet_1',
          'name': 'Boncuk',
          'type': 'Köpek',
          'breed': 'Golden Retriever',
          'image_url': null,
          'vaccine_info': [],
        },
        {
          'id': 'demo_pet_2',
          'name': 'Pamuk',
          'type': 'Kedi',
          'breed': 'British Shorthair',
          'image_url': null,
          'vaccine_info': [],
        },
      ],
      'upcomingVaccines': 2,
      'upcomingAppointments': 1,
      'upcomingAppointmentsList': <Map<String, dynamic>>[
        {
          'id': 'demo_appt_1',
          'appointment_date': now.add(const Duration(days: 2)).toIso8601String(),
          'status': 'confirmed',
          'pets': {'name': 'Boncuk'},
          'profiles': {'clinic_name': 'Pati Dostları Veteriner Kliniği', 'full_name': 'Dr. Ayşe Yılmaz'},
        }
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>>(
          future: _dashboardFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text(ErrorHandler.getMessage(snapshot.error)));
            }

            final data = snapshot.data!;
            final pets = data['pets'] as List<Map<String, dynamic>>;
            final ownerName = data['ownerName'] as String? ?? 'Kullanıcı';
            final upcomingAppointmentsList = data['upcomingAppointmentsList'] as List<Map<String, dynamic>>? ?? [];

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. TOP HEADER (BRAND SECTION)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Circular emblem and Text
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.error.withValues(alpha: 0.3), width: 1.5),
                            ),
                            child: const Center(
                              child: Icon(Icons.pets_rounded, color: AppColors.error, size: 22),
                            ),
                          ),
                          const SizedBox(width: 12),
                          RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13,
                                height: 1.25,
                                color: Theme.of(context).textTheme.bodyLarge?.color,
                              ),
                              children: [
                                const TextSpan(text: 'Merkezi ', style: TextStyle(fontWeight: FontWeight.bold)),
                                const TextSpan(text: 'Veteriner\n', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                                TextSpan(text: 'Randevu ', style: TextStyle(color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal, fontWeight: FontWeight.bold)),
                                const TextSpan(text: 'Sistemi', style: TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      // Notification Bell
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Theme.of(context).cardColor,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: IconButton(
                          icon: Icon(
                            Icons.notifications_none_rounded,
                            color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                            size: 24,
                          ),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Bildiriminiz bulunmamaktadır.')),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // 2. WELCOME / GREETING SECTION
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hoş Geldiniz,',
                              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                              ),
                            ),
                            Text(
                              ownerName,
                              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal).withValues(alpha: 0.1),
                          border: Border.all(
                            color: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal).withValues(alpha: 0.3), 
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.favorite_rounded,
                          color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                          size: 26,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 3. SEARCH BAR
                  GestureDetector(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const VetListScreen()));
                    },
                    child: Container(
                      height: 54,
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(color: Theme.of(context).dividerColor),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.accentGold.withValues(alpha: 0.1),
                              border: Border.all(color: AppColors.accentGold, width: 1.5),
                            ),
                            child: const Icon(Icons.search_rounded, color: AppColors.accentGold, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Poliklinik, Hastane veya Hekim Ara...',
                              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 4. ACTION CARDS (THE BIG BUTTONS)
                  _buildBigActionCard(
                    context,
                    color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                    icon: Icons.medical_services_rounded,
                    title: 'Aile Veteriner Hekimi Randevusu Al',
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const VetListScreen()));
                    },
                  ),
                  const SizedBox(height: 12),

                  _buildBigActionCard(
                    context,
                    color: AppColors.error,
                    icon: Icons.local_hospital_rounded,
                    title: 'Hastane / Klinik Randevusu Al (Harita)',
                    titleColor: AppColors.error,
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const VetMapScreen()));
                    },
                  ),
                  const SizedBox(height: 12),


                  // 5. UPCOMING APPOINTMENTS SECTION
                  Text(
                    'Yaklaşan Randevularım',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),

                  if (upcomingAppointmentsList.isEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 32.0),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                Icon(Icons.calendar_month_outlined, size: 54, color: Theme.of(context).dividerColor),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).cardColor,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(Icons.favorite_rounded, size: 16, color: Theme.of(context).dividerColor),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Yaklaşan randevunuz bulunmamaktadır',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Sağlıklı günler dileriz',
                              style: TextStyle(
                                color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: upcomingAppointmentsList.length,
                      itemBuilder: (context, index) {
                        final appt = upcomingAppointmentsList[index];
                        final vetData = appt['profiles'] as Map<String, dynamic>?;
                        final petData = appt['pets'] as Map<String, dynamic>?;
                        final clinicName = vetData?['clinic_name'] ?? 'Bilinmeyen Klinik';
                        final vetName = vetData?['full_name'] ?? 'Bilinmeyen Hekim';
                        final petName = petData?['name'] ?? 'Bilinmeyen Hayvan';
                        final date = DateTime.parse(appt['appointment_date']).toLocal();
                        final formattedDate = '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

                        final isConfirmed = appt['status'] == 'confirmed';
                        final statusColor = isConfirmed ? AppColors.success : AppColors.warning;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Theme.of(context).dividerColor),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: IntrinsicHeight(
                            child: Row(
                              children: [
                                Container(
                                  width: 6,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal).withValues(alpha: 0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(Icons.calendar_today_rounded, color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal, size: 24),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(clinicName, style: Theme.of(context).textTheme.titleMedium),
                                              const SizedBox(height: 4),
                                              Text('$vetName - $petName için', style: Theme.of(context).textTheme.bodySmall),
                                              const SizedBox(height: 6),
                                              Text(
                                                formattedDate,
                                                style: TextStyle(
                                                  color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: statusColor.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: statusColor.withValues(alpha: 0.2)),
                                          ),
                                          child: Text(
                                            isConfirmed ? 'Onaylandı' : 'Beklemede',
                                            style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 28),

                  // 6. EVCİL HAYVANLARIM SECTION
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Evcil Hayvanlarım', style: Theme.of(context).textTheme.titleLarge),
                      IconButton(
                        icon: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal).withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.add_rounded, color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal, size: 24),
                        ),
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const AddPetScreen())).then((_) {
                            setState(() {
                              _dashboardFuture = _fetchDashboardData();
                            });
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (pets.isEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(24.0),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Center(
                        child: Text(
                          'Henüz hiç hayvan eklemediniz.\nSağ üstteki (+) butonuna dokunun!',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ),
                  ] else ...[
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: pets.length,
                      itemBuilder: (context, index) {
                        final pet = pets[index];
                        final imageUrl = pet['image_url'];

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Theme.of(context).dividerColor),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(builder: (context) => PetDetailScreen(petData: pet))).then((_) {
                                setState(() {
                                  _dashboardFuture = _fetchDashboardData();
                                });
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 28,
                                    backgroundColor: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal).withValues(alpha: 0.1),
                                    backgroundImage: imageUrl != null && imageUrl.toString().isNotEmpty ? NetworkImage(imageUrl) : null,
                                    child: imageUrl == null || imageUrl.toString().isEmpty
                                        ? Icon(Icons.pets, color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal, size: 28)
                                        : null,
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(pet['name'] ?? 'İsimsiz', style: Theme.of(context).textTheme.titleMedium),
                                        const SizedBox(height: 4),
                                        Text('${pet['type'] ?? 'Tür'} - ${pet['breed'] ?? 'Irk'}', style: Theme.of(context).textTheme.bodySmall),
                                      ],
                                    ),
                                  ),
                                  Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Theme.of(context).dividerColor),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // BIG ACTION CARD BUILDER
  Widget _buildBigActionCard(
    BuildContext context, {
    required Color color,
    required IconData icon,
    required String title,
    Color? titleColor,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isDark ? 0.1 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Container(
                  width: 8,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20.0),
                    child: Text(
                      title,
                      style: TextStyle(
                        color: titleColor ?? color,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Theme.of(context).dividerColor),
                const SizedBox(width: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}