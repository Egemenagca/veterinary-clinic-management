import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class PetQrScreen extends StatelessWidget {
  final Map<String, dynamic> petData;
  final Map<String, dynamic> ownerData;

  const PetQrScreen({
    super.key,
    required this.petData,
    required this.ownerData,
  });

  String _generateVCard() {
    final ownerName = ownerData['full_name'] ?? 'Bilinmeyen Sahip';
    final ownerPhone = ownerData['phone'] ?? '';
    final petName = petData['name'] ?? 'Pati Dostu';

    // vCard Formatını standart v3.0 olarak üretiyoruz
    return '''BEGIN:VCARD
VERSION:3.0
N:$ownerName;
ORG:$petName (Acil Durum İletişimi)
TEL;TYPE=CELL:$ownerPhone
NOTE:Bu sevimli dostumuz kaybolmuş olabilir. Lütfen benimle iletişime geçin! Tel=5510891004
END:VCARD''';
  }
  

  @override
  Widget build(BuildContext context) {
    final petName = petData['name'] ?? 'Kayıp Dostumuz';
    final imageUrl = petData['image_url'];
    final vCardData = _generateVCard();

    return Scaffold(
      backgroundColor: Colors.blueAccent,
      appBar: AppBar(
        title: Text('$petName - Akıllı Tasma'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (imageUrl != null && imageUrl.toString().isNotEmpty)
                  CircleAvatar(
                    radius: 50,
                    backgroundImage: NetworkImage(imageUrl),
                    backgroundColor: Colors.white,
                  )
                else
                  const CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.pets, size: 50, color: Colors.blueAccent),
                  ),
                const SizedBox(height: 16),
                const Text(
                  'Bu QR Kodu okutulduğunda bulan kişi sizinle saniyeler içinde iletişime geçebilir!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 15,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'KAYIP DURUMUNDA OKUTUN',
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      QrImageView(
                        data: vCardData,
                        version: QrVersions.auto,
                        size: 200.0,
                        backgroundColor: Colors.white,
                        errorCorrectionLevel: QrErrorCorrectLevel.M,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Sahibi: ${ownerData['full_name']}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        'Tel: ${ownerData['phone'] ?? 'Belirtilmedi'}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: () {
                    // Cihaza kaydetme / Paylaşma ileride eklenebilir
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Bu özelliği çıktısını alarak tasmasına asabilirsiniz!')),
                    );
                  },
                  icon: const Icon(Icons.print),
                  label: const Text('Bu Kodu Çıkart'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.blueAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
