// lib/features/pets/screens/pet_health_dashboard.dart
// Özellik 2: Evcil Hayvan Sağlık Takip Paneli

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:vet_app/core/theme/app_theme.dart';

class PetHealthDashboard extends StatefulWidget {
  final Map<String, dynamic> petData;
  const PetHealthDashboard({super.key, required this.petData});

  @override
  State<PetHealthDashboard> createState() => _PetHealthDashboardState();
}

class _PetHealthDashboardState extends State<PetHealthDashboard> {
  List<Map<String, dynamic>> _weightHistory = [];
  List<Map<String, dynamic>> _vaccines = [];
  List<Map<String, dynamic>> _medications = [];

  @override
  void initState() {
    super.initState();
    _parseData();
  }

  void _parseData() {
    // Kilo geçmişi
    final rawWeights = widget.petData['weight_info'];
    if (rawWeights is List) {
      _weightHistory = rawWeights
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (_weightHistory.isEmpty) {
      // Demo veri
      final now = DateTime.now();
      _weightHistory = List.generate(6, (i) {
        final d = now.subtract(Duration(days: (5 - i) * 30));
        return {
          'date': d.toIso8601String(),
          'weight': 3.2 + (i * 0.18),
        };
      });
    }

    // Aşılar
    final rawVaccines = widget.petData['vaccine_info'];
    if (rawVaccines is List) {
      _vaccines = rawVaccines
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (_vaccines.isEmpty) {
      final now = DateTime.now();
      _vaccines = [
        {'name': 'Kuduz', 'next_date': now.add(const Duration(days: 45)).toIso8601String()},
        {'name': 'Karma Aşı', 'next_date': now.add(const Duration(days: 12)).toIso8601String()},
        {'name': 'Lyme', 'next_date': now.subtract(const Duration(days: 10)).toIso8601String()},
      ];
    }

    // İlaçlar
    final rawMeds = widget.petData['medication_info'];
    if (rawMeds is List) {
      _medications = rawMeds
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (_medications.isEmpty) {
      _medications = [
        {'name': 'Omega-3 Takviye', 'dosage': '1 kapsül', 'is_active': true},
        {'name': 'Probiyotik', 'dosage': '2 ml', 'is_active': false},
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── KİLO GRAFİĞİ ──
          _buildSectionTitle(context, Icons.monitor_weight_outlined, 'Kilo Grafiği', AppColors.primaryTeal),
          const SizedBox(height: 12),
          Container(
            height: 220,
            padding: const EdgeInsets.fromLTRB(12, 20, 20, 12),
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
            child: _buildWeightChart(isDark),
          ),

          const SizedBox(height: 24),

          // ── AŞI SAYAÇLARI ──
          _buildSectionTitle(context, Icons.vaccines_rounded, 'Aşı Takvimi', AppColors.accentPurple),
          const SizedBox(height: 12),
          ..._vaccines.map((vaccine) => _buildVaccineCard(context, vaccine, isDark)),

          const SizedBox(height: 24),

          // ── İLAÇ TAKİBİ ──
          _buildSectionTitle(context, Icons.medication_rounded, 'İlaç Takibi', AppColors.accentGold),
          const SizedBox(height: 12),
          ..._medications.map((med) => _buildMedicationCard(context, med, isDark)),

          const SizedBox(height: 24),

          // ── GENEL SAĞLIK SKORU ──
          _buildHealthScore(context, isDark),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, IconData icon, String title, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 10),
        Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildWeightChart(bool isDark) {
    if (_weightHistory.length < 2) {
      return const Center(child: Text('Yeterli kilo verisi yok'));
    }

    final spots = <FlSpot>[];
    for (int i = 0; i < _weightHistory.length; i++) {
      final w = _weightHistory[i]['weight'];
      final weight = (w is num) ? w.toDouble() : 0.0;
      spots.add(FlSpot(i.toDouble(), weight));
    }

    final minY = spots.map((e) => e.y).reduce((a, b) => a < b ? a : b) - 0.3;
    final maxY = spots.map((e) => e.y).reduce((a, b) => a > b ? a : b) + 0.3;

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (v) => FlLine(
            color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, m) => Text('${v.toStringAsFixed(1)} kg',
                  style: TextStyle(fontSize: 9, color: isDark ? Colors.white54 : Colors.black45)),
              reservedSize: 46,
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, m) {
                final idx = v.toInt();
                if (idx < 0 || idx >= _weightHistory.length) return const SizedBox.shrink();
                try {
                  final dt = DateTime.parse(_weightHistory[idx]['date']);
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(DateFormat('MMM', 'tr_TR').format(dt),
                        style: TextStyle(fontSize: 9, color: isDark ? Colors.white54 : Colors.black45)),
                  );
                } catch (_) {
                  return const SizedBox.shrink();
                }
              },
              reservedSize: 28,
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.primaryTeal,
            barWidth: 3,
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [AppColors.primaryTeal.withValues(alpha: 0.3), Colors.transparent],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, bar, idx) => FlDotCirclePainter(
                radius: 4,
                color: AppColors.primaryTeal,
                strokeWidth: 2,
                strokeColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVaccineCard(BuildContext context, Map<String, dynamic> vaccine, bool isDark) {
    final name = vaccine['name']?.toString() ?? 'Bilinmeyen Aşı';
    final nextDateStr = vaccine['next_date']?.toString();
    
    DateTime? nextDate;
    int? daysLeft;
    bool isOverdue = false;

    if (nextDateStr != null) {
      try {
        nextDate = DateTime.parse(nextDateStr);
        daysLeft = nextDate.difference(DateTime.now()).inDays;
        isOverdue = daysLeft < 0;
      } catch (_) {}
    }

    Color cardColor;
    Color textColor;
    IconData icon;
    String label;

    if (isOverdue) {
      cardColor = AppColors.error.withValues(alpha: 0.1);
      textColor = AppColors.error;
      icon = Icons.warning_rounded;
      label = '${daysLeft!.abs()} gün geçti';
    } else if (daysLeft != null && daysLeft <= 14) {
      cardColor = AppColors.warning.withValues(alpha: 0.1);
      textColor = AppColors.warning;
      icon = Icons.access_alarm_rounded;
      label = '$daysLeft gün kaldı';
    } else {
      cardColor = AppColors.success.withValues(alpha: 0.1);
      textColor = AppColors.success;
      icon = Icons.check_circle_rounded;
      label = daysLeft != null ? '$daysLeft gün kaldı' : 'Tarih belirsiz';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: cardColor, shape: BoxShape.circle),
            child: Icon(icon, color: textColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                if (nextDate != null)
                  Text(
                    DateFormat('d MMMM y', 'tr_TR').format(nextDate),
                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(label, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicationCard(BuildContext context, Map<String, dynamic> med, bool isDark) {
    final name = med['name']?.toString() ?? 'İlaç';
    final dosage = med['dosage']?.toString() ?? '';
    final isActive = med['is_active'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (isActive ? AppColors.accentGold : Colors.grey).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.medication_rounded,
              color: isActive ? AppColors.accentGold : Colors.grey,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                if (dosage.isNotEmpty)
                  Text(dosage, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isActive ? AppColors.success.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              isActive ? 'Aktif' : 'Pasif',
              style: TextStyle(
                color: isActive ? AppColors.success : Colors.grey,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthScore(BuildContext context, bool isDark) {
    // Basit bir sağlık skoru hesapla
    int score = 70;
    
    // Aşı gecikmesi yoksa +15
    final hasOverdue = _vaccines.any((v) {
      if (v['next_date'] == null) return false;
      try { return DateTime.parse(v['next_date']).isBefore(DateTime.now()); } catch (_) { return false; }
    });
    if (!hasOverdue) score += 15;

    // Kilo kaydı varsa +15
    if (_weightHistory.length >= 3) score += 15;
    
    // İlaç aktif ise skor değişmez
    score = score.clamp(0, 100);

    final scoreColor = score >= 80 ? AppColors.success : score >= 60 ? AppColors.warning : AppColors.error;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scoreColor.withValues(alpha: 0.15), scoreColor.withValues(alpha: 0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scoreColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: scoreColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(color: scoreColor, width: 3),
            ),
            child: Center(
              child: Text(
                '$score',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: scoreColor),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sağlık Skoru',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: scoreColor),
                ),
                const SizedBox(height: 4),
                Text(
                  score >= 80
                      ? 'Mükemmel durumda! 🎉'
                      : score >= 60
                          ? 'İyi, ufak iyileştirmeler gerekiyor.'
                          : 'Dikkat! Veterinere götürün.',
                  style: TextStyle(color: scoreColor.withValues(alpha: 0.8), fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
