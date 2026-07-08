// lib/features/home/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:vet_app/features/home/screens/owner_home_screen.dart';
import 'package:vet_app/features/home/screens/vet_home_screen.dart';
import 'package:vet_app/features/admin/screens/admin_home_screen.dart';
import 'package:vet_app/features/auth/screens/login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<Map<String, dynamic>?> _fetchProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return null;
    final userId = user.id;

    try {
      final response = await Supabase.instance.client
          .from('profiles')
          .select('role, vet_status, is_banned') 
          .eq('id', userId);

      // response genelde List<dynamic> döner
      if (response.isNotEmpty) {
        return response.first;
      } else {
        // Profil bulunamadı
        return null;
      }
    } catch (e) {
      // Hata varsa yukarıya gönder
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _fetchProfile(),
      builder: (context, snapshot) {
        // 1. Yükleniyor...
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // 2. Hata varsa...
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text('Veritabanı Hatası: ${snapshot.error}'),
              ),
            ),
          );
        }

        // 3. Veri geldiyse veya null döndüyse (profil bulunamadı)...
        if (snapshot.connectionState == ConnectionState.done && !snapshot.hasError) {
          final data = snapshot.data;

          // Profil bulunamadıysa veya user null ise
          if (data == null) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Kullanıcı profili bulunamadı veya oturum geçersiz!\n'
                        'Lütfen çıkış yapıp tekrar deneyin.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () async {
                          await Supabase.instance.client.auth.signOut();
                          if (context.mounted) {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (context) => const LoginScreen()),
                              (route) => false,
                            );
                          }
                        },
                        child: const Text('Çıkış Yap'),
                      )
                    ],
                  ),
                ),
              ),
            );
          }

          // Profil bulundu, rolü kontrol et
          final role = data['role'];
          final vetStatus = data['vet_status'];
          final isBanned = data['is_banned'] == true;

          if (isBanned) {
            return Scaffold(
              appBar: AppBar(
                title: const Text('Hesap Askıya Alındı'),
                automaticallyImplyLeading: false,
              ),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.block, size: 80, color: Colors.redAccent),
                      const SizedBox(height: 20),
                      const Text(
                        'Hesabınız yöneticiler tarafından askıya alınmıştır.\nLütfen destek ile iletişime geçin.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 30),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.logout),
                        label: const Text('Çıkış Yap'),
                        onPressed: () async {
                          await Supabase.instance.client.auth.signOut();
                          if (context.mounted) {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (context) => const LoginScreen()),
                              (route) => false,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          if (role == 'admin') {
            return const AdminHomeScreen();
          } else if (role == 'vet') {
            if (vetStatus == 'pending') {
              return Scaffold(
                appBar: AppBar(
                  title: const Text('Onay Bekliyor'),
                  actions: [
                    IconButton(
                        icon: const Icon(Icons.logout),
                        onPressed: () async {
                          await Supabase.instance.client.auth.signOut();
                          if (context.mounted) {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (context) => const LoginScreen()),
                              (route) => false,
                            );
                          }
                        },
                    )
                  ],
                ),
                body: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Text(
                      'Hesabınız onay bekliyor.\nAdmin onayından sonra sisteme giriş yapabileceksiniz.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                ),
              );
            }
            return const VetHomeScreen();
          } else {
            return const OwnerHomeScreen();
          }
        }

        // 4. Diğer durumlar
        return const Scaffold(
          body: Center(
            child: Text('Yükleniyor...'),
          ),
        );
      },
    );
  }
}
