import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

class AddMedicalRecordScreen extends StatefulWidget {
  final Map<String, dynamic> petData;

  const AddMedicalRecordScreen({super.key, required this.petData});

  @override
  State<AddMedicalRecordScreen> createState() => _AddMedicalRecordScreenState();
}

class _AddMedicalRecordScreenState extends State<AddMedicalRecordScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _costController = TextEditingController();
  
  String _selectedType = 'Muayene';
  final List<String> _types = ['Muayene', 'Tahlil', 'Röntgen', 'Ameliyat', 'Diğer'];

  bool _isLoading = false;
  File? _attachment;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _costController.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _attachment = File(picked.path);
      });
    }
  }

  Future<void> _saveRecord() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen bir başlık girin.')));
      return;
    }

    setState(() { _isLoading = true; });

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw Exception('Kullanıcı oturumu bulunamadı.');

      String? attachmentUrl;

      if (_attachment != null) {
        final fileName = '${DateTime.now().millisecondsSinceEpoch}_attachment.jpg';
        final path = '${widget.petData['id']}/$fileName';
        await Supabase.instance.client.storage.from('medical_attachments').upload(path, _attachment!);
        attachmentUrl = Supabase.instance.client.storage.from('medical_attachments').getPublicUrl(path);
      }

      await Supabase.instance.client.from('medical_records').insert({
        'pet_id': widget.petData['id'],
        'vet_id': user.id, // Kaydı ekleyen kişi veterinerdir
        'record_type': _selectedType,
        'title': _titleController.text.trim(),
        'description': _descController.text.trim(),
        'attachment_url': attachmentUrl,
        'cost': double.tryParse(_costController.text.trim()),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kayıt başarıyla eklendi.'), backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e'), backgroundColor: Colors.red));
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
      appBar: AppBar(title: const Text('Yeni Tıbbi Kayıt')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selectedType,
              decoration: const InputDecoration(labelText: 'Kayıt Türü', border: OutlineInputBorder()),
              items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedType = val);
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Başlık (Örn. Genel Muayene)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descController,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Detay / Açıklama', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _costController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Ücret / Maliyet (Opsiyonel)', border: OutlineInputBorder(), prefixText: '₺ '),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _pickAttachment,
              icon: const Icon(Icons.attach_file),
              label: Text(_attachment == null ? 'Röntgen / Sonuç Ekle' : 'Dosya Seçildi'),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _saveRecord,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
              ),
              child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}
