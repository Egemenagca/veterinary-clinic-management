// lib/features/pets/screens/add_weight_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

class AddWeightScreen extends StatefulWidget {
  final String petId;

  const AddWeightScreen({
    super.key,
    required this.petId,
  });

  @override
  State<AddWeightScreen> createState() => _AddWeightScreenState();
}

class _AddWeightScreenState extends State<AddWeightScreen> {
  final _formKey = GlobalKey<FormState>();

  DateTime _selectedDate = DateTime.now();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController(); // YENİ: Boy için
  final _notesController = TextEditingController();

  bool _isLoading = false;

  void _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      locale: const Locale('tr', 'TR'),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _saveWeight() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Mevcut weight_info verisini çek
      final petResponse = await Supabase.instance.client
          .from('pets')
          .select('weight_info')
          .eq('id', widget.petId)
          .single();

      List<dynamic> currentList = [];
      if (petResponse['weight_info'] != null) {
        currentList = List<dynamic>.from(petResponse['weight_info'] as List);
      }

      // 2. Yeni ölçümü oluştur
      final newMeasurement = {
        'id': const Uuid().v4(), // Benzersiz ID
        'date': _selectedDate.toIso8601String(),
        'weight_kg': double.tryParse(_weightController.text.replaceAll(',', '.')) ?? 0.0,
        'height_cm': double.tryParse(_heightController.text.replaceAll(',', '.')) ?? 0.0, // YENİ: Boy bilgisi eklendi
        'notes': _notesController.text.trim(),
      };

      currentList.add(newMeasurement);

      // 3. Veritabanını güncelle
      await Supabase.instance.client
          .from('pets')
          .update({'weight_info': currentList})
          .eq('id', widget.petId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kilo ölçümü eklendi!'),
          backgroundColor: Colors.green,
        ),
      );

      // Başarılı olursa önceki ekrana "true" dönerek geri git
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ölçüm eklenemedi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _heightController.dispose(); // Unutmayalım
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yeni Ölçüm Ekle'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // TARİH
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_month, color: Colors.blueAccent),
                title: const Text('Ölçüm Tarihi'),
                subtitle: Text(
                  DateFormat('d MMMM y', 'tr_TR').format(_selectedDate),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: TextButton(
                  onPressed: _pickDate,
                  child: const Text('Değiştir'),
                ),
              ),
              const SizedBox(height: 16),

              // KİLO
              TextFormField(
                controller: _weightController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Kilo (kg)',
                  hintText: 'Örn: 5.2',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.monitor_weight_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Lütfen kiloyu girin.';
                  }
                  if (double.tryParse(val.replaceAll(',', '.')) == null) {
                    return 'Lütfen geçerli bir sayı girin.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // BOY (YENİ EKLENDİ)
              TextFormField(
                controller: _heightController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Boy / Uzunluk (cm) - İsteğe Bağlı',
                  hintText: 'Örn: 45',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.height),
                ),
                validator: (val) {
                  if (val != null && val.trim().isNotEmpty) {
                    if (double.tryParse(val.replaceAll(',', '.')) == null) {
                      return 'Lütfen geçerli bir sayı girin.';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // NOTLAR
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notlar (İsteğe Bağlı)',
                  hintText: 'Örn: Gelişimi gayet sağlıklı.',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
              const SizedBox(height: 32),

              // KAYDET BUTONU
              ElevatedButton(
                onPressed: _isLoading ? null : _saveWeight,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Ölçümü Kaydet',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
