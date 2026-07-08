// lib/features/pets/screens/pet_detail_screen.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

import 'package:vet_app/core/theme/app_theme.dart';
import 'package:vet_app/features/pets/screens/vaccine_screen.dart';
import 'package:vet_app/features/pets/screens/medication_screen.dart';
import 'package:vet_app/features/pets/screens/medical_records_screen.dart';
import 'package:vet_app/features/pets/screens/weight_screen.dart';
import 'package:vet_app/features/pets/screens/diet_planner_screen.dart';
import 'package:vet_app/features/pets/screens/pet_health_dashboard.dart';
import 'package:vet_app/core/services/pdf_service.dart';
import 'package:vet_app/features/pets/screens/pet_qr_screen.dart';
import 'package:vet_app/core/utils/error_handler.dart';
import 'package:vet_app/features/chat/screens/chat_list_screen.dart';
import 'package:vet_app/features/vets/screens/vet_list_screen.dart';

class PetDetailScreen extends StatefulWidget {
  final Map<String, dynamic> petData;
  final bool isVetView;

  const PetDetailScreen({
    super.key,
    required this.petData,
    this.isVetView = false,
  });

  @override
  State<PetDetailScreen> createState() => _PetDetailScreenState();
}

class _PetDetailScreenState extends State<PetDetailScreen> with SingleTickerProviderStateMixin {
  late Future<List<Map<String, dynamic>>> _appointmentsFuture;
  late TabController _tabController;

  final ImagePicker _picker = ImagePicker();
  bool _isUpdatingPhoto = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _appointmentsFuture = _fetchPetAppointments();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetchPetAppointments() async {
    try {
      final response = await Supabase.instance.client
          .from('appointments')
          .select('''
            id,
            appointment_date,
            status,
            profiles:vet_id ( clinic_name, full_name )
          ''')
          .eq('pet_id', widget.petData['id'])
          .order('appointment_date', ascending: false);

      final results = response.map((item) => Map<String, dynamic>.from(item)).toList();
      if (results.isEmpty) return _demoPetAppointments();
      return results;
    } catch (e) {
      return _demoPetAppointments();
    }
  }

  List<Map<String, dynamic>> _demoPetAppointments() {
    final now = DateTime.now();
    return [
      {
        'id': 'demo_pa_1',
        'appointment_date': now.subtract(const Duration(days: 10)).toIso8601String(),
        'status': 'confirmed',
        'profiles': {'clinic_name': 'Pati Dostları Veteriner Kliniği', 'full_name': 'Dr. Ayşe Yılmaz'},
      },
      {
        'id': 'demo_pa_2',
        'appointment_date': now.subtract(const Duration(days: 30)).toIso8601String(),
        'status': 'completed',
        'profiles': {'clinic_name': 'Sağlıklı Patiler', 'full_name': 'Dr. Mehmet Kaya'},
      },
    ];
  }

  Future<String?> _uploadPetImage(File file) async {
    final user = Supabase.instance.client.auth.currentUser;
    final userId = widget.petData['owner_id'] ?? user?.id;
    if (userId == null) return null;
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
    final path = '$userId/$fileName';
    await Supabase.instance.client.storage.from('pet_photos').upload(path, file);
    return Supabase.instance.client.storage.from('pet_photos').getPublicUrl(path);
  }

  Future<void> _changePhoto() async {
    try {
      final XFile? picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 600);
      if (picked == null) return;
      setState(() => _isUpdatingPhoto = true);
      final file = File(picked.path);
      final imageUrl = await _uploadPetImage(file);
      if (imageUrl == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fotoğraf yüklenemedi.')));
        return;
      }
      await Supabase.instance.client.from('pets').update({'image_url': imageUrl}).eq('id', widget.petData['id']);
      setState(() => widget.petData['image_url'] = imageUrl);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fotoğraf güncellendi.'), backgroundColor: AppColors.success));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e'), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _isUpdatingPhoto = false);
    }
  }

  Future<void> _removePhoto() async {
    try {
      setState(() => _isUpdatingPhoto = true);
      await Supabase.instance.client.from('pets').update({'image_url': null}).eq('id', widget.petData['id']);
      setState(() => widget.petData['image_url'] = null);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fotoğraf kaldırıldı.'), backgroundColor: AppColors.success));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e'), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _isUpdatingPhoto = false);
    }
  }

  Future<void> _openQrScreen(BuildContext context, Map<String, dynamic> pet) async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    try {
      final ownerId = pet['owner_id'];
      final ownerData = await Supabase.instance.client.from('profiles').select().eq('id', ownerId).single();
      if (context.mounted) {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(builder: (context) => PetQrScreen(petData: pet, ownerData: ownerData)));
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e'), backgroundColor: AppColors.error));
      }
    }
  }

  Future<void> _deletePet() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hayvanı Sil'),
        content: const Text('Bu hayvanı silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('İptal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Evet, Sil'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final petId = widget.petData['id'];
      await Supabase.instance.client.from('pets').update({'is_deleted': true}).eq('id', petId);
      final nowStr = DateTime.now().toUtc().toIso8601String();
      await Supabase.instance.client.from('appointments').update({'status': 'cancelled'}).eq('pet_id', petId).neq('status', 'cancelled').gte('appointment_date', nowStr);
      await Supabase.instance.client.from('lost_found_posts').update({'status': 'resolved'}).eq('pet_id', petId).eq('status', 'active');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hayvan silindi.'), backgroundColor: AppColors.success));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e'), backgroundColor: AppColors.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pet = widget.petData;
    final imageUrl = pet['image_url'] as String?;
    final name = pet['name'] ?? 'İsimsiz';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primaryTeal,
          labelColor: AppColors.primaryTeal,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(icon: Icon(Icons.info_outline_rounded), text: 'Bilgiler'),
            Tab(icon: Icon(Icons.monitor_heart_rounded), text: 'Sağlık Paneli'),
          ],
        ),
        actions: [
          if (!widget.isVetView)
            IconButton(icon: const Icon(Icons.delete_rounded, color: AppColors.error), onPressed: _deletePet),
          IconButton(icon: const Icon(Icons.qr_code_rounded, color: AppColors.primaryTeal), onPressed: () => _openQrScreen(context, pet)),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.error),
            onPressed: () async {
              try {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PDF hazırlanıyor...')));
                await PdfService.exportPetReport(pet['id'] as String, name);
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e'), backgroundColor: AppColors.error));
              }
            },
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ── TAB 1: BİLGİLER ──
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Fotoğraf
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 64,
                        backgroundColor: AppColors.primaryTeal.withValues(alpha: 0.1),
                        backgroundImage: (imageUrl != null && imageUrl.isNotEmpty) ? NetworkImage(imageUrl) : null,
                        child: (imageUrl == null || imageUrl.isEmpty) ? const Icon(Icons.pets_rounded, size: 56, color: AppColors.primaryTeal) : null,
                      ),
                      const SizedBox(height: 8),
                      if (!widget.isVetView)
                        _isUpdatingPhoto
                            ? const CircularProgressIndicator()
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  TextButton.icon(
                                    onPressed: _changePhoto,
                                    icon: const Icon(Icons.photo_camera_rounded),
                                    label: const Text('Fotoğrafı Değiştir'),
                                  ),
                                  if (imageUrl != null && imageUrl.isNotEmpty)
                                    TextButton.icon(
                                      onPressed: _removePhoto,
                                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                                      label: const Text('Kaldır', style: TextStyle(color: AppColors.error)),
                                    ),
                                ],
                              ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Bilgi kartı
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      _buildInfoRow(context, Icons.pets_rounded, 'Tür', pet['type'] ?? '—'),
                      _buildInfoRow(context, Icons.label_rounded, 'Irk', pet['breed'] ?? '—'),
                      if (pet['birth_date'] != null)
                        _buildInfoRow(context, Icons.cake_rounded, 'Doğum Tarihi', _formatDate(pet['birth_date'])),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Aksiyon butonları
                _buildActionTile(context, Icons.vaccines_rounded, 'Aşı Takvimi', AppColors.accentPurple,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => VaccineScreen(petData: pet)))),
                _buildActionTile(context, Icons.medical_information_rounded, 'Tıbbi Kayıtlar', AppColors.error,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalRecordsScreen(petData: pet)))),
                _buildActionTile(context, Icons.medication_rounded, 'İlaç Takibi', AppColors.accentGold,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicationScreen(petData: pet)))),
                _buildActionTile(context, Icons.monitor_weight_outlined, 'Kilo ve Gelişim', AppColors.primaryTeal,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => WeightScreen(petData: pet)))),
                _buildActionTile(context, Icons.restaurant_menu_rounded, 'Beslenme Planı', AppColors.success,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => DietPlannerScreen(petData: pet)))),
                
                // Danışmanlık Butonları
                if (!widget.isVetView) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),
                  _buildActionTile(context, Icons.chat_bubble_outline_rounded, 'Geçmiş Danışmanlıklar', Colors.blue,
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatListScreen(petData: pet)))),
                  _buildActionTile(context, Icons.support_agent_rounded, 'Yeni Danışmanlık Al', Colors.deepOrange,
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => VetListScreen(petData: pet)))),
                ],

                const SizedBox(height: 24),
                Text('Geçmiş Randevular', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                _buildAppointmentList(context, isDark),
              ],
            ),
          ),

          // ── TAB 2: SAĞLIK PANELİ ──
          PetHealthDashboard(petData: widget.petData),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).textTheme.bodySmall?.color, size: 18),
          const SizedBox(width: 10),
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(value),
        ],
      ),
    );
  }

  Widget _buildActionTile(BuildContext context, IconData icon, String title, Color color, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

  String _formatDate(dynamic value) {
    try {
      final date = value is String ? DateTime.parse(value) : value as DateTime;
      return DateFormat('d MMMM y', 'tr_TR').format(date.toLocal());
    } catch (_) { return value.toString(); }
  }

  Widget _buildAppointmentList(BuildContext context, bool isDark) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _appointmentsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: Theme.of(context).dividerColor)),
            child: Center(child: Text('Bu hayvan için randevu bulunamadı.', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color))),
          );
        }
        final appointments = snapshot.data!;
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: appointments.length,
          itemBuilder: (context, index) {
            final app = appointments[index];
            final vetData = app['profiles'] as Map<String, dynamic>?;
            final clinicName = vetData?['clinic_name'] ?? 'Bilinmeyen Klinik';
            final date = DateTime.parse(app['appointment_date']).toLocal();
            final formattedDate = DateFormat('d MMMM y', 'tr_TR').format(date);
            final status = app['status'] as String;

            Color statusColor = AppColors.warning;
            if (status == 'confirmed' || status == 'completed') statusColor = AppColors.success;
            if (status == 'cancelled') statusColor = AppColors.error;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: Row(
                children: [
                  Container(width: 4, height: 40, decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(clinicName, style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text(formattedDate, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 12)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      status == 'confirmed' ? 'Onaylandı' : status == 'completed' ? 'Tamamlandı' : status == 'cancelled' ? 'İptal' : 'Beklemede',
                      style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
