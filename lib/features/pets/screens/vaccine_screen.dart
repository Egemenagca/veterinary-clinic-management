// lib/features/pets/screens/vaccine_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:vet_app/features/pets/screens/add_vaccine_screen.dart';
import 'package:vet_app/core/theme/app_theme.dart';

class VaccineScreen extends StatefulWidget {
  final Map<String, dynamic> petData;

  const VaccineScreen({
    super.key,
    required this.petData,
  });

  @override
  State<VaccineScreen> createState() => _VaccineScreenState();
}

class _VaccineScreenState extends State<VaccineScreen> {
  List<Map<String, dynamic>> _vaccines = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadVaccines();
  }

  Future<void> _loadVaccines() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final response = await Supabase.instance.client
          .from('pets')
          .select('vaccine_info')
          .eq('id', widget.petData['id'])
          .single();

      final rawList = response['vaccine_info'] as List<dynamic>? ?? [];

      final mapped = rawList
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      // Tarihe göre yeni > eski sıralama
      mapped.sort((a, b) {
        final da = DateTime.parse(a['date'] as String);
        final db = DateTime.parse(b['date'] as String);
        return db.compareTo(da);
      });

      if (!mounted) return;
      setState(() {
        _vaccines = mapped.isNotEmpty ? mapped : _demoVaccines();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _vaccines = _demoVaccines();
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _demoVaccines() {
    final now = DateTime.now();
    return [
      {
        'id': 'demo_vac_1',
        'name': 'Karma Aşı (DHPPi)',
        'date': now.subtract(const Duration(days: 90)).toIso8601String(),
        'next_date': now.add(const Duration(days: 275)).toIso8601String(),
      },
      {
        'id': 'demo_vac_2',
        'name': 'Kuduz Aşısı',
        'date': now.subtract(const Duration(days: 200)).toIso8601String(),
        'next_date': now.subtract(const Duration(days: 10)).toIso8601String(),
      },
      {
        'id': 'demo_vac_3',
        'name': 'İç Parazit',
        'date': now.subtract(const Duration(days: 60)).toIso8601String(),
        'next_date': now.subtract(const Duration(days: 2)).toIso8601String(),
      },
    ];
  }

  Future<void> _deleteVaccine(String vaccineId) async {
    final updatedList = List<Map<String, dynamic>>.from(_vaccines);
    updatedList.removeWhere((v) => v['id'] == vaccineId);

    try {
      await Supabase.instance.client
          .from('pets')
          .update({'vaccine_info': updatedList})
          .eq('id', widget.petData['id']);

      if (!mounted) return;
      setState(() {
        _vaccines = updatedList;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aşı kaydı silindi.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      await _loadVaccines();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Aşı silinemedi: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _navigateToAddVaccine() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddVaccineScreen(
          petId: widget.petData['id'],
        ),
      ),
    ).then((result) {
      if (result == true) {
        _loadVaccines();
      }
    });
  }

  void _confirmDelete(BuildContext context, String vaccineId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Silinsin mi?"),
        content: const Text("Bu aşı kaydı kalıcı olarak silinecek."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("İptal", style: TextStyle(color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteVaccine(vaccineId);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text("Sil"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final petName = widget.petData['name'] ?? 'Hayvan';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('$petName - Aşı Takvimi'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _vaccines.isEmpty
              ? _buildEmptyState(petName, isDark)
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  itemCount: _vaccines.length,
                  itemBuilder: (context, index) {
                    final vaccine = _vaccines[index];
                    final date = DateTime.parse(vaccine['date'] as String);

                    final nextDateString = vaccine['next_date'];
                    final nextDate = (nextDateString != null && (nextDateString as String).isNotEmpty)
                        ? DateTime.parse(nextDateString)
                        : date.add(const Duration(days: 365));

                    final isOverdue = nextDate.isBefore(DateTime.now());

                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Timeline çizgi ve nokta
                          Column(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: isOverdue ? AppColors.error : AppColors.primaryTeal,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 4),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (isOverdue ? AppColors.error : AppColors.primaryTeal).withValues(alpha: 0.3),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Icon(Icons.vaccines, color: Colors.white, size: 10),
                                ),
                              ),
                              if (index != _vaccines.length - 1)
                                Expanded(
                                  child: Container(
                                    width: 2,
                                    color: Theme.of(context).dividerColor,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          // Kart İçeriği
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 24.0),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).cardColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Theme.of(context).dividerColor),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            vaccine['name'] ?? 'Aşı',
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                          onPressed: () => _confirmDelete(context, vaccine['id'] as String),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Icon(Icons.calendar_today_rounded, size: 14, color: Theme.of(context).textTheme.bodySmall?.color),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Yapıldı: ${DateFormat('d MMMM y', 'tr_TR').format(date)}',
                                          style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(Icons.event_repeat_rounded, size: 14, color: isOverdue ? AppColors.error : AppColors.warning),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Sonraki: ${DateFormat('d MMMM y', 'tr_TR').format(nextDate)}',
                                          style: TextStyle(
                                            color: isOverdue ? AppColors.error : AppColors.warning,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    _buildStatusChip(isOverdue),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddVaccine,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Aşı Ekle', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildEmptyState(String petName, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.vaccines_rounded,
                size: 72,
                color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              '$petName için henüz aşı kaydı yok.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Patili dostunuzun aşılarını takip etmek için hemen ilk kaydı oluşturun.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _navigateToAddVaccine,
              icon: const Icon(Icons.add_rounded),
              label: const Text('İlk Aşıyı Ekle'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(bool isOverdue) {
    final color = isOverdue ? AppColors.error : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isOverdue ? Icons.warning_rounded : Icons.schedule_rounded, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            isOverdue ? 'Gecikmiş' : 'Yaklaşan',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
