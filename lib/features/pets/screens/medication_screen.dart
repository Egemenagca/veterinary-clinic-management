// lib/features/pets/screens/medication_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:vet_app/features/pets/screens/add_medication_screen.dart';

class MedicationScreen extends StatefulWidget {
  final Map<String, dynamic> petData;

  const MedicationScreen({
    super.key,
    required this.petData,
  });

  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen> {
  /// İlaç listesi (her eleman bir Map)
  List<Map<String, dynamic>> _medications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMedications();
  }

  Future<void> _loadMedications() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final response = await Supabase.instance.client
          .from('pets')
          .select('medication_info')
          .eq('id', widget.petData['id'])
          .single();

      final rawList = response['medication_info'] as List<dynamic>? ?? [];

      final mapped = rawList
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      // Başlangıç tarihine göre sırala (en yeni en üstte)
      mapped.sort((a, b) {
        final da = DateTime.parse(a['start_date'] as String);
        final db = DateTime.parse(b['start_date'] as String);
        return db.compareTo(da);
      });

      if (!mounted) return;
      setState(() {
        _medications = mapped;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('İlaçlar yüklenirken hata oluştu: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteMedication(String id) async {
    final updatedList = List<Map<String, dynamic>>.from(_medications);
    updatedList.removeWhere((m) => m['id'] == id);

    try {
      await Supabase.instance.client
          .from('pets')
          .update({'medication_info': updatedList})
          .eq('id', widget.petData['id']);

      if (!mounted) return;
      setState(() {
        _medications = updatedList;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('İlaç başarıyla silindi.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      await _loadMedications();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Silinemedi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Silme onayı için modal (AlertDialog)
  void _confirmDelete(BuildContext context, String medId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("İlacı Sil"),
        content: const Text(
          "Bu ilaç kaydını silmek istediğinizden emin misiniz?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("İptal"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteMedication(medId);
            },
            child: const Text(
              "Sil",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToAddMedication() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddMedicationScreen(
          petId: widget.petData['id'],
        ),
      ),
    ).then((res) {
      // Ekleme ekranından dönüldüğünde listeyi yenile
      if (res == true) {
        _loadMedications();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final petName = widget.petData['name'] ?? 'Hayvan';

    return Scaffold(
      appBar: AppBar(
        title: Text('$petName - İlaç Takibi'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _medications.isEmpty
              ? _buildEmptyState(petName)
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _medications.length,
                  itemBuilder: (context, index) {
                    final med = _medications[index];

                    final startDate =
                        DateTime.parse(med['start_date'] as String);
                    final freq = med['frequency'] as String? ?? '-';

                    // Eğer son tarih varsa gösterelim
                    final endDateString = med['end_date'];
                    DateTime? endDate;
                    if (endDateString != null &&
                        (endDateString as String).isNotEmpty) {
                      endDate = DateTime.parse(endDateString);
                    }

                    final isActive = endDate == null ||
                        endDate.isAfter(DateTime.now());

                    return Card(
                      elevation: 3,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isActive
                              ? Colors.orangeAccent
                              : Colors.grey,
                          child: const Icon(
                            Icons.medication,
                            color: Colors.white,
                          ),
                        ),
                        title: Text(
                          med['name'] ?? 'İlaç',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text('Sıklık: $freq'),
                            Text(
                              'Başlangıç: ${DateFormat('d MMMM y', 'tr_TR').format(startDate)}',
                            ),
                            if (endDate != null)
                              Text(
                                'Bitiş: ${DateFormat('d MMMM y', 'tr_TR').format(endDate)}',
                              ),
                            const SizedBox(height: 4),
                            _buildStatusChip(isActive),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          onPressed: () =>
                              _confirmDelete(context, med['id'] as String),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddMedication,
        backgroundColor: Colors.orangeAccent,
        icon: const Icon(Icons.add),
        label: const Text('İlaç Ekle'),
      ),
    );
  }

  Widget _buildEmptyState(String petName) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.medication,
              size: 72,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              '$petName için kayıtlı ilaç bulunmuyor.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _navigateToAddMedication,
              icon: const Icon(Icons.add),
              label: const Text('İlk İlacı Ekle'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(bool isActive) {
    return Chip(
      label: Text(
        isActive ? 'Aktif' : 'Tamamlandı',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: isActive ? Colors.green : Colors.grey,
      padding: EdgeInsets.zero,
    );
  }
}
