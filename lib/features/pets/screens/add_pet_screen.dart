import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart'; // Bu paketi yüklemiştik
import 'package:vet_app/core/utils/error_handler.dart';

class AddPetScreen extends StatefulWidget {
  const AddPetScreen({super.key});

  @override
  State<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends State<AddPetScreen> {
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  DateTime? _birthDate;
  bool _isLoading = false;
  
  // Hayvan tipleri Dropdown
  List<String> _speciesList = [];
  String? _selectedType;
  bool _isLoadingSpecies = true;
  
  // FOTOĞRAF İÇİN DEĞİŞKENLER
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _fetchSpecies();
  }

  Future<void> _fetchSpecies() async {
    try {
      final response = await Supabase.instance.client
          .from('pet_species')
          .select('name')
          .order('name');
          
      final names = (response as List).map((e) => e['name'] as String).toList();
      if (mounted) {
        setState(() {
          _speciesList = names.isNotEmpty ? names : ['Kedi', 'Köpek', 'Diğer'];
          _isLoadingSpecies = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _speciesList = ['Kedi', 'Köpek', 'Diğer'];
          _isLoadingSpecies = false;
        });
      }
    }
  }

  // Galeriden resim seçme
  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600, // Resmi küçült
      );
      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Resim seçilemedi: $e')));
      }
    }
  }

  // Resmi Supabase'e yükleme
  Future<String?> _uploadImage(String userId) async {
    if (_imageFile == null) return null;

    try {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final path = '$userId/$fileName'; 

      await Supabase.instance.client.storage
          .from('pet_photos') // Bucket adımız
          .upload(path, _imageFile!);

      final imageUrl = Supabase.instance.client.storage
          .from('pet_photos')
          .getPublicUrl(path);

      return imageUrl;
    } catch (e) {
      throw Exception('Resim yüklenemedi: $e');
    }
  }

  Future<void> _savePet() async {
    final name = _nameController.text.trim();
    final type = _selectedType;
    final breed = _breedController.text.trim();
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Oturum süreniz dolmuş, lütfen tekrar giriş yapın.')),
      );
      return;
    }
    final ownerId = user.id;

    if (name.isEmpty || type == null || type.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen Ad ve Tür alanlarını doldurun.')),
      );
      return;
    }

    setState(() { _isLoading = true; });

    try {
      // 1. Önce resmi yükle (varsa)
      String? imageUrl;
      if (_imageFile != null) {
        imageUrl = await _uploadImage(ownerId);
      }

      // 2. Veritabanına kaydet
      await Supabase.instance.client.from('pets').insert({
        'owner_id': ownerId,
        'name': name,
        'type': type,
        'breed': breed,
        'birth_date': _birthDate?.toIso8601String(),
        'image_url': imageUrl, // Resim URL'ini kaydet
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hayvan başarıyla eklendi!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context); 
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorHandler.getMessage(e)), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() { _isLoading = false; });
      }
    }
  }

  Future<void> _selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      locale: const Locale('tr', 'TR'),
    );
    if (pickedDate != null) {
      setState(() { _birthDate = pickedDate; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yeni Hayvan Ekle')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- FOTOĞRAF ALANI ---
            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.grey[200],
                  backgroundImage: _imageFile != null ? FileImage(_imageFile!) : null,
                  child: _imageFile == null
                      ? const Icon(Icons.add_a_photo, size: 40, color: Colors.grey)
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(child: Text("Fotoğraf Ekle", style: TextStyle(color: Colors.grey))),
            const SizedBox(height: 24),
            // ----------------------

            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Hayvanın Adı (Örn: Paşa)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            _isLoadingSpecies
                ? const Center(child: CircularProgressIndicator())
                : DropdownButtonFormField<String>(
                    initialValue: _selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Türü',
                      border: OutlineInputBorder(),
                    ),
                    items: _speciesList.map((String species) {
                      return DropdownMenuItem<String>(
                        value: species,
                        child: Text(species),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedType = newValue;
                      });
                    },
                  ),
            const SizedBox(height: 16),
            TextField(
              controller: _breedController,
              decoration: const InputDecoration(labelText: 'Irkı (Örn: Golden)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade400)),
              title: Text(
                _birthDate == null
                    ? 'Doğum Tarihi Seçilmedi'
                    : 'Doğum Tarihi: ${_birthDate!.day}/${_birthDate!.month}/${_birthDate!.year}',
              ),
              trailing: const Icon(Icons.calendar_today),
              onTap: _selectDate,
            ),
            
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _savePet,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
              ),
              child: _isLoading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Kaydet', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}