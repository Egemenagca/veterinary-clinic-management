import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vet_app/features/chat/screens/chat_screen.dart';
import 'package:vet_app/core/utils/error_handler.dart';

class ChatListScreen extends StatefulWidget {
  final Map<String, dynamic>? petData;
  const ChatListScreen({super.key, this.petData});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  late Future<List<Map<String, dynamic>>> _sessionsFuture;

  @override
  void initState() {
    super.initState();
    _sessionsFuture = _fetchSessions();
  }

  Future<List<Map<String, dynamic>>> _fetchSessions() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return _demoChatSessions();
    
    final currentUserId = user.id;

    try {
      // Profil rolünü öğreniyoruz
      final profileRes = await Supabase.instance.client
          .from('profiles')
          .select('role')
          .eq('id', currentUserId)
          .single();
      
      final role = profileRes['role'];

      // Eğer veterinerse vet_id ile, owner ise owner_id ile eşleşenleri çek
      // 'status' = 'active'
      var query = Supabase.instance.client
          .from('chat_sessions')
          .select('''
            id,
            status,
            created_at,
            vet_id,
            owner_id,
            pet_id,
            vet:vet_id ( full_name, clinic_name ),
            owner:owner_id ( full_name ),
            pet:pet_id ( * )
          ''')
          .eq(role == 'vet' ? 'vet_id' : 'owner_id', currentUserId)
          .eq('status', 'active');
          
      if (widget.petData != null && widget.petData!['id'] != null) {
        query = query.eq('pet_id', widget.petData!['id']);
      }

      final response = await query.order('created_at', ascending: false);

      final results = (response as List).map((e) => e as Map<String, dynamic>).toList();
      if (results.isEmpty) return _demoChatSessions();
      return results;
    } catch (e) {
      return _demoChatSessions();
    }
  }

  List<Map<String, dynamic>> _demoChatSessions() {
    return [
      {
        'id': 'demo_session_1',
        'status': 'active',
        'created_at': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
        'vet_id': 'demo_vet_1',
        'owner_id': 'demo_owner_1',
        'vet': {'full_name': 'Dr. Ayşe Yılmaz', 'clinic_name': 'Pati Dostları Veteriner Kliniği'},
        'owner': {'full_name': 'Ali Demir'},
      },
      {
        'id': 'demo_session_2',
        'status': 'active',
        'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        'vet_id': 'demo_vet_2',
        'owner_id': 'demo_owner_2',
        'vet': {'full_name': 'Dr. Mehmet Kaya', 'clinic_name': 'Sağlıklı Patiler'},
        'owner': {'full_name': 'Elif Yıldız'},
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aktif Danışmanlıklar'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _sessionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(ErrorHandler.getMessage(snapshot.error)));
          }
          
          final sessions = snapshot.data ?? [];
          if (sessions.isEmpty) {
            return const Center(child: Text('Henüz aktif bir sohbetiniz bulunmuyor.', style: TextStyle(color: Colors.grey)));
          }

          final currentUserId = Supabase.instance.client.auth.currentUser?.id;

          return ListView.builder(
            itemCount: sessions.length,
            itemBuilder: (context, index) {
              final session = sessions[index];
              final isVet = session['vet_id'] == currentUserId;
              
              // Karşı tarafın adını belirleyelim
              String title;
              if (isVet) {
                // Ben veterinerim, karşı taraf hayvan sahibi
                final ownerData = session['owner'] as Map<String, dynamic>?;
                title = ownerData?['full_name'] ?? 'Bilinmeyen Kullanıcı';
              } else {
                // Ben hayvan sahibiyim, karşı taraf veteriner
                final vetData = session['vet'] as Map<String, dynamic>?;
                title = vetData?['full_name'] ?? 'Bilinmeyen Veteriner';
              }
              
              // Hayvan adı varsa ekle
              final petData = session['pet'] as Map<String, dynamic>?;
              if (petData != null && petData['name'] != null) {
                title += ' (Hayvan: ${petData['name']})';
              }

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isVet ? Colors.green[100] : Colors.blue[100],
                    child: Icon(isVet ? Icons.person : Icons.medical_services, color: isVet ? Colors.green : Colors.blue),
                  ),
                  title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Aktif sohbet için dokunun...'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChatScreen(
                          sessionId: session['id'],
                          chatPartnerName: title,
                          petData: session['pet'] as Map<String, dynamic>?,
                          isVetView: isVet,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
