import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:vet_app/core/theme/app_theme.dart';
import 'package:vet_app/core/theme/theme_provider.dart';
import 'package:vet_app/features/auth/screens/login_screen.dart';
import 'package:vet_app/features/chat/screens/chat_list_screen.dart';
import 'package:vet_app/features/vets/screens/my_patients_screen.dart';
import 'package:vet_app/features/pets/screens/pet_detail_screen.dart';
import 'package:vet_app/features/lost_found/screens/lost_found_screen.dart';
import 'package:vet_app/features/shop/screens/vet_product_manage_screen.dart';
import 'package:vet_app/features/vets/screens/vet_analytics_screen.dart';
import 'package:vet_app/core/utils/error_handler.dart';

class VetHomeScreen extends StatefulWidget {
  const VetHomeScreen({super.key});

  @override
  State<VetHomeScreen> createState() => _VetHomeScreenState();
}

class _VetHomeScreenState extends State<VetHomeScreen> {
  int _currentIndex = 0;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    // 5 Tab Yapısı
    _pages = [
      const _AppointmentsTab(),
      const MyPatientsScreen(),
      const ChatListScreen(),
      const VetAnalyticsScreen(),
      const _VetMenuProfileTab(), // 5. Tab Menü ve Profil birleşimi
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
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Randevular',
          ),
          NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets_rounded),
            label: 'Hastalar',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Mesajlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_rounded),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Analitik',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_rounded),
            selectedIcon: Icon(Icons.menu_rounded),
            label: 'Menü',
          ),
        ],
      ),
    );
  }
}

// ==========================================
// SEKME 1: RANDEVULAR
// ==========================================
class _AppointmentsTab extends StatefulWidget {
  const _AppointmentsTab();

  @override
  State<_AppointmentsTab> createState() => _AppointmentsTabState();
}

class _AppointmentsTabState extends State<_AppointmentsTab> {
  late Future<List<Map<String, dynamic>>> _appointmentsFuture;

  @override
  void initState() {
    super.initState();
    _appointmentsFuture = _fetchAppointments();
  }

  Future<List<Map<String, dynamic>>> _fetchAppointments() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return _demoVetAppointments();
    final vetId = user.id;

    try {
      final response = await Supabase.instance.client
          .from('appointments')
          .select('''
            id,
            appointment_date,
            status,
            pets ( * ),
            profiles:owner_id ( full_name, phone )
          ''')
          .eq('vet_id', vetId)
          .order('appointment_date', ascending: true);

      final results = response.map((item) => item).toList();
      if (results.isEmpty) return _demoVetAppointments();
      return results;
    } catch (e) {
      return _demoVetAppointments();
    }
  }

  List<Map<String, dynamic>> _demoVetAppointments() {
    final now = DateTime.now();
    return [
      {
        'id': 'demo_vappt_1',
        'appointment_date': now.add(const Duration(hours: 3)).toIso8601String(),
        'status': 'pending',
        'pets': {'id': 'demo_pet_1', 'name': 'Boncuk', 'type': 'Köpek', 'breed': 'Golden Retriever'},
        'profiles': {'full_name': 'Ali Demir', 'phone': '0555 123 4567'},
      },
      {
        'id': 'demo_vappt_2',
        'appointment_date': now.add(const Duration(days: 1)).toIso8601String(),
        'status': 'confirmed',
        'pets': {'id': 'demo_pet_2', 'name': 'Pamuk', 'type': 'Kedi', 'breed': 'British Shorthair'},
        'profiles': {'full_name': 'Elif Yıldız', 'phone': '0532 987 6543'},
      },
      {
        'id': 'demo_vappt_3',
        'appointment_date': now.add(const Duration(days: 3)).toIso8601String(),
        'status': 'pending',
        'pets': {'id': 'demo_pet_3', 'name': 'Karamel', 'type': 'Köpek', 'breed': 'Labrador'},
        'profiles': {'full_name': 'Mehmet Öz', 'phone': '0544 111 2233'},
      },
    ];
  }

  Future<void> _updateAppointmentStatus(String appointmentId, String newStatus) async {
    try {
      await Supabase.instance.client
          .from('appointments')
          .update({'status': newStatus})
          .eq('id', appointmentId);

      setState(() {
        _appointmentsFuture = _fetchAppointments();
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Randevu başarıyla '
            '${newStatus == 'confirmed' ? 'onaylandı' : 'reddedildi'}.',
          ),
          backgroundColor: newStatus == 'confirmed' ? AppColors.success : AppColors.error,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorHandler.getMessage(e)), backgroundColor: AppColors.error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gelen Randevular'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _appointmentsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(ErrorHandler.getMessage(snapshot.error)));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.event_busy_rounded, size: 64, color: Theme.of(context).dividerColor),
                  const SizedBox(height: 16),
                  Text(
                    'Henüz randevu talebiniz bulunmuyor.',
                    style: TextStyle(fontSize: 16, color: Theme.of(context).textTheme.bodySmall?.color),
                  ),
                ],
              ),
            );
          }

          final appointments = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: appointments.length,
            itemBuilder: (context, index) {
              final app = appointments[index];
              final petData = app['pets'] as Map<String, dynamic>?;
              final ownerData = app['profiles'] as Map<String, dynamic>?;

              final petName = petData?['name'] ?? 'Bilinmeyen Hayvan';
              final ownerName = ownerData?['full_name'] ?? 'Bilinmeyen Sahip';
              final date = DateTime.parse(app['appointment_date']).toLocal();
              final formattedDate = DateFormat('d MMMM y, HH:mm', 'tr_TR').format(date);
              final status = app['status'] as String;

              return Container(
                margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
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
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      if (petData != null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PetDetailScreen(
                              petData: petData,
                              isVetView: true,
                            ),
                          ),
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(formattedDate, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              _buildStatusLabel(status),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Divider(color: Theme.of(context).dividerColor, height: 1),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryTeal.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.person_rounded, size: 20, color: AppColors.primaryTeal),
                              ),
                              const SizedBox(width: 12),
                              Text('Sahip: ', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)),
                              Text(ownerName, style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.accentGold.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.pets_rounded, size: 20, color: AppColors.accentGold),
                              ),
                              const SizedBox(width: 12),
                              Text('Hayvan: ', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)),
                              Text(
                                petName, 
                                style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal),
                              ),
                            ],
                          ),
                          if (status == 'pending') ...[
                            const SizedBox(height: 24),
                            _buildPendingActions(app['id'] as String),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPendingActions(String appointmentId) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            icon: const Icon(Icons.close_rounded),
            label: const Text('Reddet'),
            onPressed: () => _updateAppointmentStatus(appointmentId, 'cancelled'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton.icon(
            icon: const Icon(Icons.check_rounded),
            label: const Text('Onayla'),
            onPressed: () => _updateAppointmentStatus(appointmentId, 'confirmed'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusLabel(String status) {
    Color color;
    String text;
    IconData icon;

    switch (status) {
      case 'confirmed':
        color = AppColors.success;
        text = 'ONAYLANDI';
        icon = Icons.check_circle_rounded;
        break;
      case 'cancelled':
        color = AppColors.error;
        text = 'REDDEDİLDİ';
        icon = Icons.cancel_rounded;
        break;
      default:
        color = AppColors.warning;
        text = 'BEKLEMEDE';
        icon = Icons.hourglass_empty_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
        ],
      ),
    );
  }
}

// ==========================================
// SEKME 5: VETERİNER MENÜ VE PROFİL
// ==========================================
class _VetMenuProfileTab extends StatefulWidget {
  const _VetMenuProfileTab();

  @override
  State<_VetMenuProfileTab> createState() => _VetMenuProfileTabState();
}

class _VetMenuProfileTabState extends State<_VetMenuProfileTab> {
  Future<void> _signOut(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final email = Supabase.instance.client.auth.currentUser?.email ?? 'Kullanıcı';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Menü & Profil'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          // Profil Kartı
          Container(
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryTeal.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.medical_services_rounded, size: 36, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Veteriner Hekim',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text('Araçlar & Keşfet', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),

          // Tools Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 1.1,
            children: [
              _buildMenuCard(
                context,
                title: 'Ürün Yönetimi',
                icon: Icons.store_mall_directory_rounded,
                color: AppColors.accentGold,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VetProductManageScreen())),
              ),
              _buildMenuCard(
                context,
                title: 'Kayıp İlanları',
                icon: Icons.pets_rounded,
                color: AppColors.error,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LostFoundScreen())),
              ),
            ],
          ),

          const SizedBox(height: 32),
          Text('Ayarlar', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),

          // Ayarlar Liste
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Column(
              children: [
                Consumer<ThemeProvider>(
                  builder: (context, themeProvider, child) {
                    return SwitchListTile(
                      secondary: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.accentPurple.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          themeProvider.isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                          color: isDark ? AppColors.accentPurpleLight : AppColors.accentPurple,
                        ),
                      ),
                      title: const Text('Karanlık Tema', style: TextStyle(fontWeight: FontWeight.w600)),
                      value: themeProvider.isDarkMode,
                      onChanged: (val) {
                        themeProvider.toggleTheme(val);
                      },
                    );
                  },
                ),
                Divider(height: 1, color: Theme.of(context).dividerColor),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.logout_rounded, color: AppColors.error),
                  ),
                  title: const Text('Çıkış Yap', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                  onTap: () => _signOut(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context, {required String title, required IconData icon, required Color color, required VoidCallback onTap}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).dividerColor),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: isDark ? 0.1 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
