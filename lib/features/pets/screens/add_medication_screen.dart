import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:vet_app/core/services/notification_service.dart';

class AddMedicationScreen extends StatefulWidget {
  final String petId;

  const AddMedicationScreen({
    super.key,
    required this.petId,
  });

  @override
  State<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  final _nameController = TextEditingController();
  DateTime? _date;
  String _frequency = 'Günde 1 Kez'; // Varsayılan sıklık
  bool _isLoading = false;

  final List<String> _frequencies = [
    'Günde 1 Kez',
    'Günde 2 Kez',
    'Haftada 1 Kez',
    'Ayda 1 Kez',
    'Gerektiğinde',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      locale: const Locale('tr', 'TR'),
    );
    if (picked != null) {
      setState(() {
        _date = picked;
      });
    }
  }

  Future<void> _saveMedication() async {
    final name = _nameController.text.trim();

    if (name.isEmpty || _date == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen tüm alanları doldurun.')),
      );
      return;
    }

    setState(() { _isLoading = true; });

    try {
      // 1. Mevcut veriyi çek
      final existingData = await Supabase.instance.client
          .from('pets')
          .select('medication_info')
          .eq('id', widget.petId)
          .single();

      // 2. Yeni ilaç objesi
      final newMedication = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'name': name,
        'start_date': _date!.toIso8601String(),
        'frequency': _frequency,
      };

      // 3. Listeye ekle
      List<dynamic> currentMeds = existingData['medication_info'] as List<dynamic>? ?? [];
      currentMeds.add(newMedication);

      // 4. Güncelle
      await Supabase.instance.client
          .from('pets')
          .update({'medication_info': currentMeds})
          .eq('id', widget.petId);

      // 5. Bildirim Planla (Başlangıç tarihinde sabah 09:00 için)
      if (_date != null) {
        final reminderDate = DateTime(
          _date!.year,
          _date!.month,
          _date!.day,
          9, // Saat 9
          0,
        );
        
        // Cihaz saatine göre ileri bir tarih/saat ise planla
        if (reminderDate.isAfter(DateTime.now())) {
          await NotificationService().scheduleNotification(
            id: DateTime.now().millisecond,
            title: 'İlaç Vakti! 💊',
            body: 'Tüylü dostunuzun "$name" ilacını verme zamanı geldi. Sıklık: $_frequency',
            scheduledDate: reminderDate,
          );
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('İlaç eklendi!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() { _isLoading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yeni İlaç Ekle')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'İlaç Adı (Örn: Antibiyotik)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.medication),
              ),
            ),
            const SizedBox(height: 24),

            // Sıklık Seçimi (Dropdown)
            DropdownButtonFormField<String>(
              initialValue: _frequency,
              decoration: const InputDecoration(
                labelText: 'Kullanım Sıklığı',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.repeat),
              ),
              items: _frequencies.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (newValue) {
                setState(() {
                  _frequency = newValue!;
                });
              },
            ),
            const SizedBox(height: 24),
            
            // Tarih Seçici
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade300),
              ),
              leading: const Icon(Icons.calendar_month, color: Colors.blueAccent),
              title: Text(
                _date == null
                    ? 'Başlangıç Tarihi Seçiniz'
                    : 'Başlangıç: ${DateFormat('d MMMM y', 'tr_TR').format(_date!)}',
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _selectDate(context),
            ),
            const SizedBox(height: 32),

            ElevatedButton(
              onPressed: _isLoading ? null : _saveMedication,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Kaydet', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}