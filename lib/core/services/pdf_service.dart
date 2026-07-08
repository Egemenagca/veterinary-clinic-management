import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class PdfService {
  static Future<void> exportPetReport(String petId, String petName) async {
    // 1. Verileri Çek
    final response = await Supabase.instance.client
        .from('pets')
        .select('*')
        .eq('id', petId)
        .single();

    final vaccines = response['vaccine_info'] as List<dynamic>? ?? [];
    final meds = response['medication_info'] as List<dynamic>? ?? [];
    final weights = response['weight_info'] as List<dynamic>? ?? [];

    // Tarihe göre sıralamalar
    vaccines.sort((a, b) => DateTime.parse(b['date']).compareTo(DateTime.parse(a['date'])));
    meds.sort((a, b) => DateTime.parse(b['start_date']).compareTo(DateTime.parse(a['start_date'])));
    weights.sort((a, b) => DateTime.parse(b['date']).compareTo(DateTime.parse(a['date'])));

    // Fontu ayarla (Türkçe karakter sorunu yaşamamak için)
    final font = await PdfGoogleFonts.robotoRegular();
    final boldFont = await PdfGoogleFonts.robotoBold();

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: font, bold: boldFont),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Text('$petName - Tibbi Gecmis Raporu',
                  style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
            ),
            pw.SizedBox(height: 20),
            
            pw.Text('Asi Gecmisi', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.Divider(),
            if (vaccines.isEmpty) pw.Text('Henuz asi kaydi bulunamadi.', style: const pw.TextStyle(color: PdfColors.grey)) else
              pw.Column(
                children: vaccines.map((v) {
                  final date = DateFormat('dd.MM.yyyy').format(DateTime.parse(v['date']));
                  return pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 4),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(v['name'].toString()),
                        pw.Text(date),
                      ]
                    )
                  );
                }).toList(),
              ),
            pw.SizedBox(height: 20),

            pw.Text('Ilac Gecmisi', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.Divider(),
            if (meds.isEmpty) pw.Text('Henuz ilac kaydi bulunamadi.', style: const pw.TextStyle(color: PdfColors.grey)) else
              pw.Column(
                children: meds.map((m) {
                  final date = DateFormat('dd.MM.yyyy').format(DateTime.parse(m['start_date']));
                  return pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 4),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(m['name'].toString()),
                        pw.Text('${m['frequency']} - Baslangic: $date'),
                      ]
                    )
                  );
                }).toList(),
              ),
            pw.SizedBox(height: 20),

            pw.Text('Kilo ve Boy Gelisimi', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.Divider(),
            if (weights.isEmpty) pw.Text('Henuz kilo/boy kaydi bulunamadi.', style: const pw.TextStyle(color: PdfColors.grey)) else
              pw.Column(
                children: weights.map((w) {
                  final date = DateFormat('dd.MM.yyyy').format(DateTime.parse(w['date']));
                  final weight = w['weight_kg'];
                  final heightRaw = w['height_cm'];
                  final height = heightRaw != null ? heightRaw as num : 0;
                  return pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 4),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(date),
                        pw.Text('$weight kg${height > 0 ? ' - $height cm' : ''}'),
                      ]
                    )
                  );
                }).toList(),
              ),
            
            pw.SizedBox(height: 40),
            pw.Text('Uretim Tarihi: ${DateFormat('dd.MM.yyyy HH:mm').format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: '${petName}_Tibbi_Rapor.pdf',
    );
  }

  static Future<void> exportInvoicePDF(Map<String, dynamic> record, Map<String, dynamic> vetData) async {
    final font = await PdfGoogleFonts.robotoRegular();
    final boldFont = await PdfGoogleFonts.robotoBold();

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: font, bold: boldFont),
    );

    final double cost = record['cost'] != null ? double.tryParse(record['cost'].toString()) ?? 0.0 : 0.0;
    final double commission = cost * 0.10; // %10 komisyon
    final double vetEarnings = cost - commission;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Header(
                level: 0,
                child: pw.Text('HIZMET BEDELI FATURASI', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
              ),
              pw.SizedBox(height: 20),

              // Veteriner Bilgileri
              pw.Text('Klinik / Veteriner Bilgileri', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.Divider(),
              pw.Text('Isim: ${vetData['full_name']}'),
              if (vetData['clinic_name'] != null) pw.Text('Klinik: ${vetData['clinic_name']}'),
              if (vetData['address'] != null) pw.Text('Adres: ${vetData['address']}'),
              if (vetData['iban'] != null) pw.Text('IBAN: ${vetData['iban']}'),
              pw.SizedBox(height: 20),

              // Hizmet Kalemi
              pw.Text('Hizmet Detayi', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Hizmet: ${record['record_type']} - ${record['title']}'),
                  pw.Text('Tutar: ${cost.toStringAsFixed(2)} TL'),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Sistem Komisyonu (%10):', style: const pw.TextStyle(color: PdfColors.red)),
                  pw.Text('-${commission.toStringAsFixed(2)} TL', style: const pw.TextStyle(color: PdfColors.red)),
                ],
              ),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Veterinere Odenecek Net Tutar:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('${vetEarnings.toStringAsFixed(2)} TL', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.SizedBox(height: 40),
              pw.Text('Lutfen yalnizca IBAN numarasina ${cost.toStringAsFixed(2)} TL toplam ucret transferi yapiniz.', style: const pw.TextStyle(color: PdfColors.grey700)),
              pw.SizedBox(height: 20),
              pw.Text('Uretim Tarihi: ${DateFormat('dd.MM.yyyy HH:mm').format(DateTime.now())}',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Fatura_${record['title']?.toString().replaceAll(' ', '_')}.pdf',
    );
  }
}

