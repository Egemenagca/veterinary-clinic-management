import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;
import 'package:vet_app/core/utils/error_handler.dart';

class DietPlannerScreen extends StatefulWidget {
  final Map<String, dynamic> petData;

  const DietPlannerScreen({super.key, required this.petData});

  @override
  State<DietPlannerScreen> createState() => _DietPlannerScreenState();
}

class _DietPlannerScreenState extends State<DietPlannerScreen> {
  List<Map<String, dynamic>> _diets = [];
  bool _isLoading = true;

  // Kalori hesaplama için sabitler (türe göre)
  double get _recommendedCalories {
    final type = (widget.petData['type'] ?? '').toString().toLowerCase();
    final weightList = widget.petData['weight_info'] as List<dynamic>? ?? [];
    double weightKg = 0;
    if (weightList.isNotEmpty) {
      final sorted = List.from(weightList)..sort((a, b) {
        final da = DateTime.parse(a['date'] as String);
        final db = DateTime.parse(b['date'] as String);
        return db.compareTo(da);
      });
      weightKg = (sorted.first['weight_kg'] as num?)?.toDouble() ?? 0;
    }
    if (weightKg <= 0) weightKg = 5.0; // default

    if (type.contains('köpek') || type.contains('dog')) {
      // RER = 70 * (kg^0.75), ME = RER * 1.6 (aktif yetişkin)
      return 70 * math.pow(weightKg, 0.75) * 1.6;
    } else if (type.contains('kedi') || type.contains('cat')) {
      return 70 * math.pow(weightKg, 0.75) * 1.4;
    } else {
      return 70 * math.pow(weightKg, 0.75) * 1.2;
    }
  }

  double get _totalDailyCalories {
    double total = 0;
    for (final d in _diets) {
      if (d['is_active'] == true) {
        final grams = (d['daily_amount_grams'] as num?)?.toDouble() ?? 0;
        final kcalPer100 = (d['calories_per_100g'] as num?)?.toDouble() ?? 0;
        total += (grams * kcalPer100) / 100;
      }
    }
    return total;
  }

  @override
  void initState() {
    super.initState();
    _loadDiets();
  }

  Future<void> _loadDiets() async {
    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client
          .from('pet_diets')
          .select()
          .eq('pet_id', widget.petData['id'])
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          _diets = (response as List).map((e) => e as Map<String, dynamic>).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorHandler.getMessage(e)), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteDiet(String id) async {
    try {
      await Supabase.instance.client.from('pet_diets').delete().eq('id', id);
      _loadDiets();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorHandler.getMessage(e)), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showAddDietDialog({Map<String, dynamic>? existing}) {
    final nameCtrl = TextEditingController(text: existing?['food_name'] ?? '');
    final amountCtrl = TextEditingController(text: existing?['daily_amount_grams']?.toString() ?? '');
    final caloriesCtrl = TextEditingController(text: existing?['calories_per_100g']?.toString() ?? '');
    final notesCtrl = TextEditingController(text: existing?['notes'] ?? '');
    String selectedType = existing?['food_type'] ?? 'Kuru Mama';

    final foodTypes = ['Kuru Mama', 'Yaş Mama', 'Ev Yapımı', 'Takviye'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      existing == null ? 'Yeni Mama Ekle' : 'Mama Güncelle',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Mama / Yemek Adı',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.fastfood),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Mama Türü',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.category),
                  ),
                  items: foodTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (v) => setModalState(() => selectedType = v ?? 'Kuru Mama'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Günlük Miktar (gram)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.scale),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: caloriesCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Kalori (kcal/100g)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.local_fire_department),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notlar (İsteğe bağlı)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.notes),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.save),
                    label: Text(existing == null ? 'Ekle' : 'Güncelle'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      if (nameCtrl.text.trim().isEmpty) return;
                      final data = {
                        'pet_id': widget.petData['id'],
                        'food_name': nameCtrl.text.trim(),
                        'food_type': selectedType,
                        'daily_amount_grams': double.tryParse(amountCtrl.text),
                        'calories_per_100g': double.tryParse(caloriesCtrl.text),
                        'notes': notesCtrl.text.trim(),
                        'is_active': true,
                      };
                      try {
                        if (existing == null) {
                          await Supabase.instance.client.from('pet_diets').insert(data);
                        } else {
                          await Supabase.instance.client
                              .from('pet_diets')
                              .update(data)
                              .eq('id', existing['id']);
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                        _loadDiets();
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text(ErrorHandler.getMessage(e)), backgroundColor: Colors.red),
                          );
                        }
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final petName = widget.petData['name'] ?? 'Hayvan';
    final recommended = _recommendedCalories;
    final total = _totalDailyCalories;
    final ratio = recommended > 0 ? (total / recommended).clamp(0.0, 2.0) : 0.0;

    Color calorieColor;
    String calorieStatus;
    if (ratio < 0.8) {
      calorieColor = Colors.orange;
      calorieStatus = 'Az Besleniyor';
    } else if (ratio <= 1.15) {
      calorieColor = Colors.green;
      calorieStatus = 'İdeal Beslenme ✓';
    } else {
      calorieColor = Colors.red;
      calorieStatus = 'Fazla Besleniyor';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('$petName - Beslenme Planı'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDiets,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Kalori özet kartı
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [calorieColor.withValues(alpha: 0.8), calorieColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: calorieColor.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Günlük Kalori', style: TextStyle(color: Colors.white70, fontSize: 13)),
                              Text(
                                '${total.toStringAsFixed(0)} kcal',
                                style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Önerilen', style: TextStyle(color: Colors.white70, fontSize: 13)),
                              Text(
                                '${recommended.toStringAsFixed(0)} kcal',
                                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: ratio.clamp(0.0, 1.0),
                          minHeight: 10,
                          backgroundColor: Colors.white.withValues(alpha: 0.3),
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.info_outline, color: Colors.white70, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            calorieStatus,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Su ihtiyacı bilgi kartı
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(child: _buildInfoChip(Icons.water_drop, 'Su İhtiyacı', '${(recommended * 0.04).toStringAsFixed(0)} ml/gün', Colors.blue)),
                      const SizedBox(width: 12),
                      Expanded(child: _buildInfoChip(Icons.restaurant, 'Aktif Mama', '${_diets.where((d) => d['is_active'] == true).length} Çeşit', Colors.deepPurple)),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Text('Mama Listesi', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => _showAddDietDialog(),
                        icon: const Icon(Icons.add),
                        label: const Text('Ekle'),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: _diets.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.no_food, size: 64, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              const Text('Henüz mama eklenmemiş', style: TextStyle(color: Colors.grey, fontSize: 16)),
                              const SizedBox(height: 8),
                              ElevatedButton.icon(
                                onPressed: () => _showAddDietDialog(),
                                icon: const Icon(Icons.add),
                                label: const Text('İlk Mamayı Ekle'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          itemCount: _diets.length,
                          itemBuilder: (context, index) {
                            final diet = _diets[index];
                            final grams = (diet['daily_amount_grams'] as num?)?.toDouble() ?? 0;
                            final kcalPer100 = (diet['calories_per_100g'] as num?)?.toDouble() ?? 0;
                            final dietCalories = (grams * kcalPer100) / 100;
                            final isActive = diet['is_active'] == true;

                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                leading: CircleAvatar(
                                  backgroundColor: isActive ? Colors.green[100] : Colors.grey[200],
                                  child: Icon(
                                    Icons.fastfood,
                                    color: isActive ? Colors.green : Colors.grey,
                                  ),
                                ),
                                title: Text(
                                  diet['food_name'],
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    decoration: isActive ? null : TextDecoration.lineThrough,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${diet['food_type']} · ${grams.toStringAsFixed(0)}g/gün'),
                                    if (dietCalories > 0)
                                      Text(
                                        '${dietCalories.toStringAsFixed(0)} kcal/gün',
                                        style: TextStyle(color: Colors.orange[700], fontWeight: FontWeight.w600),
                                      ),
                                  ],
                                ),
                                isThreeLine: true,
                                trailing: PopupMenuButton<String>(
                                  onSelected: (val) {
                                    if (val == 'edit') _showAddDietDialog(existing: diet);
                                    if (val == 'delete') _deleteDiet(diet['id']);
                                  },
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 16), SizedBox(width: 8), Text('Düzenle')])),
                                    const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 16, color: Colors.red), SizedBox(width: 8), Text('Sil', style: TextStyle(color: Colors.red))])),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDietDialog(),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Mama Ekle'),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
              Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
        ],
      ),
    );
  }
}

// (dart:math kullanılıyor, ekstra extension gerekmez)
