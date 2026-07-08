import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:vet_app/core/services/notification_service.dart';

class AddVaccineScreen extends StatefulWidget {
  final String petId;

  const AddVaccineScreen({
    super.key,
    required this.petId,
  });

  @override
  State<AddVaccineScreen> createState() => _AddVaccineScreenState();
}

class _AddVaccineScreenState extends State<AddVaccineScreen> {
  final _nameController = TextEditingController();
  DateTime? _date; // Yapıldığı tarih
  DateTime? _nextDate; // Sonraki aşı tarihi
  bool _isLoading = false;

  // Tarih seçiciyi açar (Hangi tarih için çağrıldığını 'isNextDate' belirler)
  Future<void> _selectDate(BuildContext context, bool isNextDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)), // 5 yıl sonrasına kadar
      locale: const Locale('tr', 'TR'), // Türkçe takvim
    );
    if (picked != null) {
      setState(() {
        if (isNextDate) {
          _nextDate = picked;
        } else {
          _date = picked;
          // Kolaylık olsun diye, yapıldığı tarihi seçince sonrakini otomatik 1 yıl ileri atabiliriz
          // (Ama kullanıcı değiştirebilir)
          _nextDate ??= picked.add(const Duration(days: 365));
        }
      });
    }
  }

  Future<void> _saveVaccine() async {
    final name = _nameController.text.trim();

    if (name.isEmpty || _date == null || _nextDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen tüm alanları doldurun.')),
      );
      return;
    }

    setState(() { _isLoading = true; });

    try {
      // 1. Mevcut aşı listesini çek
      final existingData = await Supabase.instance.client
          .from('pets')
          .select('vaccine_info')
          .eq('id', widget.petId)
          .single();

      // 2. Yeni aşı objesi (Artık 'next_date' de içeriyor)
      final newVaccine = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'name': name,
        'date': _date!.toIso8601String(),
        'next_date': _nextDate!.toIso8601String(), // YENİ ALAN
      };

      // 3. Listeye ekle
      List<dynamic> currentVaccines = existingData['vaccine_info'] as List<dynamic>? ?? [];
      currentVaccines.add(newVaccine);

      // 4. Veritabanını güncelle
      await Supabase.instance.client
          .from('pets')
          .update({'vaccine_info': currentVaccines})
          .eq('id', widget.petId);

      // 5. Bildirim Planla (Sonraki aşı tarihinden 1 gün önce sabah 10'da hatırlat)
      if (_nextDate != null) {
        // Hedef tarih ve saati belirliyoruz: Bir gün öncesi saat 10:00
        final reminderDate = DateTime(
          _nextDate!.year,
          _nextDate!.month,
          _nextDate!.day,
          10, // Saat 10
          0,  // Dakika 0
        ).subtract(const Duration(days: 1));
        
        // Eğer hatırlatma tarihi bugünden ileriyse ayarlayalım
        if (reminderDate.isAfter(DateTime.now())) {
          await NotificationService().scheduleNotification(
            id: DateTime.now().millisecond, // Benzersiz ID
            title: 'Aşı Hatırlatması! 🐾',
            body: 'Yarın tüylü dostunuzun "$name" aşısı var. Veterinerinizle iletişime geçmeyi unutmayın.',
            scheduledDate: reminderDate,
          );
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aşı eklendi!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true); // Başarılı dön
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
      appBar: AppBar(title: const Text('Yeni Aşı Ekle')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Aşı Adı (Örn: Karma, Kuduz)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.vaccines),
              ),
            ),
            const SizedBox(height: 24),
            
            // 1. TARİH SEÇİCİ: YAPILDIĞI TARİH
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade300),
              ),
              leading: const Icon(Icons.calendar_today, color: Colors.blueAccent),
              title: const Text('Yapıldığı Tarih', style: TextStyle(fontSize: 14, color: Colors.grey)),
              subtitle: Text(
                _date == null
                    ? 'Seçiniz'
                    : DateFormat('d MMMM y', 'tr_TR').format(_date!),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _selectDate(context, false), // isNextDate = false
            ),
            const SizedBox(height: 16),

            // 2. TARİH SEÇİCİ: SONRAKİ AŞI TARİHİ (YENİ)
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade300),
              ),
              leading: const Icon(Icons.event_repeat, color: Colors.orange),
              title: const Text('Sonraki Aşı Tarihi', style: TextStyle(fontSize: 14, color: Colors.grey)),
              subtitle: Text(
                _nextDate == null
                    ? 'Seçiniz'
                    : DateFormat('d MMMM y', 'tr_TR').format(_nextDate!),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _selectDate(context, true), // isNextDate = true
            ),

            const SizedBox(height: 32),

            ElevatedButton(
              onPressed: _isLoading ? null : _saveVaccine,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20, width: 20, 
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                    )
                  : const Text('Kaydet', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}