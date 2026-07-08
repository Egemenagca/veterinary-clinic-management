import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:vet_app/features/pets/screens/add_medical_record_screen.dart';
import 'package:vet_app/core/services/pdf_service.dart';
import 'package:vet_app/core/utils/error_handler.dart';

class MedicalRecordsScreen extends StatefulWidget {
  final Map<String, dynamic> petData;

  const MedicalRecordsScreen({super.key, required this.petData});

  @override
  State<MedicalRecordsScreen> createState() => _MedicalRecordsScreenState();
}

class _MedicalRecordsScreenState extends State<MedicalRecordsScreen> {
  late Future<List<Map<String, dynamic>>> _recordsFuture;

  @override
  void initState() {
    super.initState();
    _recordsFuture = _fetchRecords();
  }

  Future<List<Map<String, dynamic>>> _fetchRecords() async {
    final response = await Supabase.instance.client
        .from('medical_records')
        .select('*, profiles:vet_id(full_name, clinic_name)')
        .eq('pet_id', widget.petData['id'])
        .order('created_at', ascending: false);

    return (response as List).map((e) => e as Map<String, dynamic>).toList();
  }

  void _refresh() {
    setState(() {
      _recordsFuture = _fetchRecords();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.petData['name']} - Tıbbi Kayıtlar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Yeni Kayıt',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddMedicalRecordScreen(petData: widget.petData),
                ),
              ).then((_) => _refresh());
            },
          )
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _recordsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
             return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
             return Center(child: Text(ErrorHandler.getMessage(snapshot.error)));
          }

          final records = snapshot.data ?? [];
          if (records.isEmpty) {
            return const Center(child: Text('Henüz hiçbir tıbbi kayıt eklenmemiş.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: records.length,
            itemBuilder: (context, index) {
              final record = records[index];
              final vetData = record['profiles'] as Map<String, dynamic>?;
              final vetName = vetData != null ? '${vetData['full_name']} (${vetData['clinic_name']})' : 'Bilinmeyen Veteriner';
              
              final createdAt = DateTime.parse(record['created_at']).toLocal();
              final dateFormatted = DateFormat('dd MMM yyyy, HH:mm', 'tr_TR').format(createdAt);

              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Chip(
                            label: Text(record['record_type']),
                            backgroundColor: Colors.blue[100],
                            side: BorderSide.none,
                          ),
                          Text(dateFormatted, style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        record['title'],
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      const SizedBox(height: 8),
                      if (record['description'] != null && record['description'].toString().isNotEmpty)
                        Text(record['description']),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.person, size: 16, color: Colors.grey),
                          const SizedBox(width: 4),
                          Expanded(child: Text(vetName, style: const TextStyle(color: Colors.grey))),
                          if (record['cost'] != null) ...[
                            Text('${record['cost']} TL', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                            IconButton(
                              icon: const Icon(Icons.receipt_long, color: Colors.blue),
                              tooltip: 'Fatura İndir (PDF)',
                              onPressed: () async {
                                final vetData = record['profiles'] as Map<String, dynamic>? ?? {};
                                await PdfService.exportInvoicePDF(record, vetData);
                              },
                            ),
                          ],
                        ],
                      )
                    ],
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
