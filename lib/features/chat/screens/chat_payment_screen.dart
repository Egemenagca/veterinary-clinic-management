import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vet_app/features/chat/screens/chat_screen.dart';
import 'package:vet_app/core/utils/error_handler.dart';

class ChatPaymentScreen extends StatefulWidget {
  final Map<String, dynamic> vetData;
  final Map<String, dynamic>? petData;

  const ChatPaymentScreen({super.key, required this.vetData, this.petData});

  @override
  State<ChatPaymentScreen> createState() => _ChatPaymentScreenState();
}

class _ChatPaymentScreenState extends State<ChatPaymentScreen> {
  final _cardNumberController = TextEditingController();
  final _expireController = TextEditingController();
  final _cvvController = TextEditingController();
  
  bool _isLoading = false;

  Future<void> _processPayment() async {
    if (_cardNumberController.text.length < 16 || _expireController.text.isEmpty || _cvvController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen geçerli kart bilgileri giriniz.')));
      return;
    }

    setState(() { _isLoading = true; });

    try {
      // Ödemeyi simüle et
      await Future.delayed(const Duration(seconds: 2));

      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Oturumunuz geçerli değil.')));
        return;
      }
      final ownerId = user.id;
      final vetId = widget.vetData['id'];
      final fee = double.tryParse(widget.vetData['consultation_fee']?.toString() ?? '0') ?? 0.0;

      // chat_sessions'a kaydet
      final insertData = {
        'owner_id': ownerId,
        'vet_id': vetId,
        'session_price': fee,
        'status': 'active', // Ödeme başarılı aktif yap
      };
      
      if (widget.petData != null && widget.petData!['id'] != null) {
        insertData['pet_id'] = widget.petData!['id'];
      }

      final response = await Supabase.instance.client.from('chat_sessions').insert(insertData).select().single();

      final sessionId = response['id'];

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ödeme başarılı! Sohbete yönlendiriliyorsunuz.'), backgroundColor: Colors.green));
        
        // Ödeme sayfasından çıkıp sohbete git
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              sessionId: sessionId,
              chatPartnerName: widget.vetData['full_name'] ?? 'Veteriner',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorHandler.getMessage(e)), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) {
        setState(() { _isLoading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fee = widget.vetData['consultation_fee']?.toString() ?? '0.00';
    
    return Scaffold(
      appBar: AppBar(title: const Text('Online Danışmanlık Ödemesi')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.security, size: 60, color: Colors.green),
            const SizedBox(height: 16),
            Text(
              '${widget.vetData['full_name']} ile Online Danışmanlık',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Danışmanlık Ücreti: $fee TL',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: Colors.blueAccent, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 32),
            
            // Kredi Kartı Formu
            TextField(
              controller: _cardNumberController,
              keyboardType: TextInputType.number,
              maxLength: 16,
              decoration: const InputDecoration(labelText: 'Kart Numarası', border: OutlineInputBorder(), prefixIcon: Icon(Icons.credit_card)),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _expireController,
                    keyboardType: TextInputType.datetime,
                    decoration: const InputDecoration(labelText: 'Ay/Yıl (Örn: 12/25)', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _cvvController,
                    keyboardType: TextInputType.number,
                    maxLength: 3,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'CVV', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            
            ElevatedButton(
              onPressed: _isLoading ? null : _processPayment,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
              ),
              child: _isLoading 
                ? const CircularProgressIndicator(color: Colors.white) 
                : const Text('Ödemeyi Tamamla ve Sohbete Başla', style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 16),
            const Text(
              'Not: Bu işlem bir simülasyondur, gerçek bir tahsilat yapılmaz ancak sohbet kilidi açılır.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 12),
            )
          ],
        ),
      ),
    );
  }
}
