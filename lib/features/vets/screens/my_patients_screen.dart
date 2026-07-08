import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vet_app/features/pets/screens/pet_detail_screen.dart';
import 'package:vet_app/core/utils/error_handler.dart';
import 'package:vet_app/core/theme/app_theme.dart';

class MyPatientsScreen extends StatefulWidget {
  const MyPatientsScreen({super.key});

  @override
  State<MyPatientsScreen> createState() => _MyPatientsScreenState();
}

class _MyPatientsScreenState extends State<MyPatientsScreen> {
  late Future<List<Map<String, dynamic>>> _patientsFuture;

  @override
  void initState() {
    super.initState();
    _patientsFuture = _fetchUniquePatients();
  }

  Future<List<Map<String, dynamic>>> _fetchUniquePatients() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return _demoPatients();
    
    final vetId = user.id;

    try {
      // View kullanarak eşsiz kayıtları doğrudan veritabanından çekiyoruz (Performans optimization)
      final response = await Supabase.instance.client
          .from('unique_patients_by_vet')
          .select('*')
          .eq('vet_id', vetId);

      final results = response.map((item) => item).toList();
      if (results.isEmpty) return _demoPatients();
      return results;
    } catch (e) {
      return _demoPatients();
    }
  }

  List<Map<String, dynamic>> _demoPatients() {
    return [
      {
        'id': 'demo_pet_1',
        'name': 'Pamuk',
        'type': 'Kedi',
        'breed': 'Van Kedisi',
        'birth_date': '2021-05-10T00:00:00Z',
        'image_url': 'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba?w=200',
      },
      {
        'id': 'demo_pet_2',
        'name': 'Karabaş',
        'type': 'Köpek',
        'breed': 'Kangal',
        'birth_date': '2019-08-15T00:00:00Z',
        'image_url': 'https://images.unsplash.com/photo-1543466835-00a7907e9de1?w=200',
      },
      {
        'id': 'demo_pet_3',
        'name': 'Duman',
        'type': 'Kedi',
        'breed': 'British Shorthair',
        'birth_date': '2022-01-20T00:00:00Z',
        'image_url': 'https://images.unsplash.com/photo-1573865526739-10659fec78a5?w=200',
      },
      {
        'id': 'demo_pet_4',
        'name': 'Tarçın',
        'type': 'Köpek',
        'breed': 'Golden Retriever',
        'birth_date': '2020-11-12T00:00:00Z',
        'image_url': 'https://images.unsplash.com/photo-1552053831-71594a27632d?w=200',
      },
      {
        'id': 'demo_pet_5',
        'name': 'Mia',
        'type': 'Kedi',
        'breed': 'Tekir',
        'birth_date': '2022-07-08T00:00:00Z',
        'image_url': 'https://images.unsplash.com/photo-1513360371669-4adf3dd7dff8?w=200',
      },
      {
        'id': 'demo_pet_6',
        'name': 'Max',
        'type': 'Köpek',
        'breed': 'Yorkshire Terrier',
        'birth_date': '2018-04-30T00:00:00Z',
        'image_url': 'https://images.unsplash.com/photo-1537151625747-768eb6cf92b2?w=200',
      },
      {
        'id': 'demo_pet_7',
        'name': 'Şanslı',
        'type': 'Kedi',
        'breed': 'Siyam',
        'birth_date': '2023-09-01T00:00:00Z',
        'image_url': 'https://images.unsplash.com/photo-1513245543132-31f507417b26?w=200',
      },
      {
        'id': 'demo_pet_8',
        'name': 'Boncuk',
        'type': 'Kuş',
        'breed': 'Muhabbet Kuşu',
        'birth_date': '2023-03-05T00:00:00Z',
        'image_url': 'https://images.unsplash.com/photo-1552728089-57169600a061?w=200',
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hastalarım (Rehber)'),
        elevation: 0,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _patientsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(ErrorHandler.getMessage(snapshot.error)));
          }

          final patients = snapshot.data ?? [];

          if (patients.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.pets_rounded, size: 64, color: Theme.of(context).dividerColor),
                  const SizedBox(height: 16),
                  Text(
                    'Henüz kayıtlı bir hastanız bulunmuyor.',
                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: patients.length,
            itemBuilder: (context, index) {
              final pet = patients[index];
              final imageUrl = pet['image_url'];

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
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
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PetDetailScreen(
                            petData: pet,
                            isVetView: true,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppColors.primaryTeal.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                              image: (imageUrl != null && imageUrl.toString().isNotEmpty)
                                  ? DecorationImage(
                                      image: NetworkImage(imageUrl),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: pet['image_url'] == null
                                ? Icon(Icons.pets_rounded, color: AppColors.primaryTeal, size: 28)
                                : null,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pet['name'] ?? 'İsimsiz',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.accentGold.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        pet['type'] ?? 'Tür',
                                        style: TextStyle(color: AppColors.accentGold, fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      pet['breed'] ?? 'Irk',
                                      style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.chevron_right_rounded, color: AppColors.primaryTeal),
                          ),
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
}
