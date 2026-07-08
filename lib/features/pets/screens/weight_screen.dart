// lib/features/pets/screens/weight_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:vet_app/features/pets/screens/add_weight_screen.dart';
import 'package:fl_chart/fl_chart.dart';

class WeightScreen extends StatefulWidget {
  final Map<String, dynamic> petData;

  const WeightScreen({
    super.key,
    required this.petData,
  });

  @override
  State<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<WeightScreen> {
  List<Map<String, dynamic>> _weightHistory = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadWeightHistory();
  }

  Future<void> _loadWeightHistory() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final response = await Supabase.instance.client
          .from('pets')
          .select('weight_info')
          .eq('id', widget.petData['id'])
          .single();

      final rawList = response['weight_info'] as List<dynamic>? ?? [];

      final mapped = rawList
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      // Tarihe göre sırala: Yeni tarihler en üstte (descending)
      mapped.sort((a, b) {
        final da = DateTime.parse(a['date'] as String);
        final db = DateTime.parse(b['date'] as String);
        return db.compareTo(da);
      });

      if (!mounted) return;
      setState(() {
        _weightHistory = mapped;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kilo geçmişi alınamadı: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteWeight(String id) async {
    final updatedList = List<Map<String, dynamic>>.from(_weightHistory);
    updatedList.removeWhere((w) => w['id'] == id);

    try {
      await Supabase.instance.client
          .from('pets')
          .update({'weight_info': updatedList})
          .eq('id', widget.petData['id']);

      if (!mounted) return;
      setState(() {
        _weightHistory = updatedList;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ölçüm başarıyla silindi.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      await _loadWeightHistory();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ölçüm silinemedi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Ölçümü Sil"),
        content: const Text(
          "Bu kilo ölçümünü silmek istediğinizden emin misiniz?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("İptal"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteWeight(id);
            },
            child: const Text(
              "Sil",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToAddWeight() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddWeightScreen(
          petId: widget.petData['id'],
        ),
      ),
    ).then((res) {
      if (res == true) {
        _loadWeightHistory();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final petName = widget.petData['name'] ?? 'Hayvan';

    return Scaffold(
      appBar: AppBar(
        title: Text('$petName - Kilo Takibi'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildChart(),
                Expanded(
                  child: _weightHistory.isEmpty
                      ? _buildEmptyState(petName)
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _weightHistory.length,
                          itemBuilder: (context, index) {
                            final wData = _weightHistory[index];
                            final date = DateTime.parse(wData['date'] as String);
                            final weight = wData['weight_kg'].toString();
                            final height = wData['height_cm']?.toString(); // YENİ: Boy okuması
                            final notes = wData['notes'] as String? ?? '';

                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: Colors.lightBlueAccent,
                                  child: Icon(
                                    Icons.monitor_weight,
                                    color: Colors.white,
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Text(
                                      '$weight kg',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                      ),
                                    ),
                                    if (height != null && height != '0' && height != '0.0') ...[
                                      const SizedBox(width: 8),
                                      const Text(
                                        '-',
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$height cm',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                          color: Colors.grey[800],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(
                                      DateFormat('d MMMM y', 'tr_TR').format(date),
                                      style: TextStyle(color: Colors.grey[700]),
                                    ),
                                    if (notes.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        notes,
                                        style: const TextStyle(fontStyle: FontStyle.italic),
                                      ),
                                    ],
                                  ],
                                ),
                                isThreeLine: notes.isNotEmpty,
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () => _confirmDelete(context, wData['id'] as String),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddWeight,
        backgroundColor: Colors.lightBlueAccent,
        icon: const Icon(Icons.add),
        label: const Text('Ölçüm Ekle'),
      ),
    );
  }

  Widget _buildEmptyState(String petName) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.monitor_weight_outlined,
              size: 72,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              '$petName için henüz hiç kilo ölçümü girilmemiş.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _navigateToAddWeight,
              icon: const Icon(Icons.add),
              label: const Text('İlk Ölçümü Ekle'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.lightBlueAccent,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart() {
    if (_weightHistory.length < 2) return const SizedBox.shrink();

    final chartData = List<Map<String, dynamic>>.from(_weightHistory.reversed);

    List<FlSpot> weightSpots = [];
    List<FlSpot> heightSpots = [];
    bool hasHeightData = false;

    for (int i = 0; i < chartData.length; i++) {
      final w = chartData[i];
      final weight = (w['weight_kg'] as num).toDouble();
      final heightRaw = w['height_cm'];
      final height = (heightRaw != null) ? (heightRaw as num).toDouble() : 0.0;
      
      weightSpots.add(FlSpot(i.toDouble(), weight));
      if (height > 0) {
        heightSpots.add(FlSpot(i.toDouble(), height));
        hasHeightData = true;
      }
    }

    // Y ekseni min/max hesaplaması
    double maxY = 0;
    for (var ws in weightSpots) {
      if (ws.y > maxY) maxY = ws.y;
    }
    for (var hs in heightSpots) {
      if (hs.y > maxY) maxY = hs.y;
    }
    maxY += (maxY * 0.2); // Üstten biraz boşluk bırakalım

    return Container(
      height: 250,
      padding: const EdgeInsets.only(right: 24, left: 16, top: 24, bottom: 12),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, 4),
          )
        ],
      ),
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          titlesData: FlTitlesData(
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= chartData.length) return const SizedBox.shrink();
                  // Sadece tamsayı indexlerde yazdıralım
                  if (value != index.toDouble()) return const SizedBox.shrink();

                  final date = DateTime.parse(chartData[index]['date'] as String);
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      DateFormat('dd MMM').format(date),
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                  );
                },
                interval: 1,
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: weightSpots,
              isCurved: true,
              color: Colors.blueAccent,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: Colors.blueAccent.withValues(alpha: 0.2),
              ),
            ),
            if (hasHeightData)
              LineChartBarData(
                spots: heightSpots,
                isCurved: true,
                color: Colors.purpleAccent,
                barWidth: 3,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: true),
              ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (touchedSpot) => Colors.blueGrey.withValues(alpha: 0.8),
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  final isWeight = spot.bar.color == Colors.blueAccent;
                  return LineTooltipItem(
                    '${spot.y} ${isWeight ? 'kg' : 'cm'}',
                    TextStyle(color: spot.bar.color, fontWeight: FontWeight.bold),
                  );
                }).toList();
              },
            ),
          ),
        ),
      ),
    );
  }
}
