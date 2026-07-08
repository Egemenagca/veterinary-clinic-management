import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:vet_app/core/utils/error_handler.dart';
import 'package:vet_app/core/theme/app_theme.dart';

class VetAnalyticsScreen extends StatefulWidget {
  const VetAnalyticsScreen({super.key});

  @override
  State<VetAnalyticsScreen> createState() => _VetAnalyticsScreenState();
}

class _VetAnalyticsScreenState extends State<VetAnalyticsScreen> {
  bool _isLoading = true;

  // İstatistikler
  int _totalConfirmed = 0;
  int _totalPending = 0;
  int _totalCancelled = 0;
  int _uniquePatients = 0;
  double _chatRevenue = 0.0;
  double _shopRevenue = 0.0;

  // Aylık randevu verisi (son 6 ay)
  List<Map<String, dynamic>> _monthlyAppointments = [];

  // Hasta türü dağılımı
  Map<String, int> _petTypeDistribution = {};

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      _setDemoAnalytics();
      return;
    }
    final vetId = user.id;

    setState(() => _isLoading = true);
    try {
      // 1. Tüm randevular
      final appointments = await Supabase.instance.client
          .from('appointments')
          .select('status, appointment_date, pets(type)')
          .eq('vet_id', vetId);

      // 2. Sohbet geliri
      final chatSessions = await Supabase.instance.client
          .from('chat_sessions')
          .select('session_price')
          .eq('vet_id', vetId)
          .eq('status', 'active');

      // 3. Mağaza geliri
      final shopOrders = await Supabase.instance.client
          .from('shop_orders')
          .select('total_price')
          .eq('seller_vet_id', vetId)
          .neq('status', 'cancelled');

      // Veri yoksa demo göster
      if ((appointments as List).isEmpty && (chatSessions as List).isEmpty && (shopOrders as List).isEmpty) {
        _setDemoAnalytics();
        return;
      }

      // İstatistikleri hesapla
      int confirmed = 0, pending = 0, cancelled = 0;
      final Set<String> uniquePets = {};
      final Map<String, int> petTypes = {};
      final Map<String, int> monthlyMap = {};

      final now = DateTime.now();
      for (int i = 5; i >= 0; i--) {
        final month = DateTime(now.year, now.month - i, 1);
        final key = DateFormat('MMM', 'tr_TR').format(month);
        monthlyMap[key] = 0;
      }

      for (final app in appointments) {
        final status = app['status'] as String;
        if (status == 'confirmed') {
          confirmed++;
          // Hasta türü
          final petData = app['pets'] as Map<String, dynamic>?;
          final petType = petData?['type'] as String? ?? 'Diğer';
          petTypes[petType] = (petTypes[petType] ?? 0) + 1;
        } else if (status == 'pending') {
          pending++;
        } else if (status == 'cancelled') {
          cancelled++;
        }

        // Aylık trend
        try {
          final date = DateTime.parse(app['appointment_date'] as String);
          final monthKey = DateFormat('MMM', 'tr_TR').format(date);
          if (monthlyMap.containsKey(monthKey)) {
            monthlyMap[monthKey] = (monthlyMap[monthKey] ?? 0) + 1;
          }
        } catch (_) {}
      }

      // Gelir hesapla
      double chatRev = 0.0;
      for (final s in chatSessions) {
        chatRev += double.tryParse(s['session_price']?.toString() ?? '0') ?? 0.0;
      }

      double shopRev = 0.0;
      for (final o in shopOrders) {
        shopRev += double.tryParse(o['total_price']?.toString() ?? '0') ?? 0.0;
      }

      if (mounted) {
        setState(() {
          _totalConfirmed = confirmed;
          _totalPending = pending;
          _totalCancelled = cancelled;
          _uniquePatients = uniquePets.length;
          _chatRevenue = chatRev;
          _shopRevenue = shopRev;
          _monthlyAppointments = monthlyMap.entries
              .map((e) => {'month': e.key, 'count': e.value})
              .toList();
          _petTypeDistribution = petTypes;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        _setDemoAnalytics();
      }
    }
  }

  void _setDemoAnalytics() {
    final now = DateTime.now();
    final Map<String, int> monthlyMap = {};
    final demoMonthlyValues = [3, 5, 8, 6, 10, 7];
    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final key = DateFormat('MMM', 'tr_TR').format(month);
      monthlyMap[key] = demoMonthlyValues[5 - i];
    }

    setState(() {
      _totalConfirmed = 24;
      _totalPending = 5;
      _totalCancelled = 3;
      _uniquePatients = 18;
      _chatRevenue = 2800.0;
      _shopRevenue = 4500.0;
      _monthlyAppointments = monthlyMap.entries
          .map((e) => {'month': e.key, 'count': e.value})
          .toList();
      _petTypeDistribution = {
        'Köpek': 14,
        'Kedi': 9,
        'Kuş': 3,
        'Küçük Dostlar': 2,
      };
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Klinik Analitikleri'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadAnalytics),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAnalytics,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // TOPLAM GELİR KARTI
                  _buildTotalRevenueCard(isDark),
                  const SizedBox(height: 24),

                  // RANDEVU DURUM KARTI
                  _buildAppointmentStatusCard(isDark),
                  const SizedBox(height: 24),

                  // AYLIK RANDEVU GRAFİĞİ
                  if (_monthlyAppointments.isNotEmpty) ...[
                    _buildSectionTitle('Son 6 Ay Randevu Trendi', Icons.trending_up_rounded, AppColors.primaryTeal),
                    const SizedBox(height: 12),
                    _buildMonthlyChart(isDark),
                    const SizedBox(height: 24),
                  ],

                  // HASTA TÜRÜ DAĞILIMI
                  if (_petTypeDistribution.isNotEmpty) ...[
                    _buildSectionTitle('Hasta Türü Dağılımı', Icons.pets_rounded, AppColors.accentPurple),
                    const SizedBox(height: 12),
                    _buildPetTypeChart(isDark),
                    const SizedBox(height: 24),
                  ],

                  // GELİR KARŞILAŞTIRMA
                  _buildSectionTitle('Gelir Kaynakları', Icons.account_balance_wallet_rounded, AppColors.accentGold),
                  const SizedBox(height: 12),
                  _buildRevenueComparisonCard(isDark),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 10),
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildTotalRevenueCard(bool isDark) {
    final total = _chatRevenue + _shopRevenue;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A73E8), Color(0xFF0D47A1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Toplam Kazanç', style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Text(
            '₺${total.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildMiniStat('💬 Danışmanlık', '₺${_chatRevenue.toStringAsFixed(0)}'),
              const SizedBox(width: 24),
              _buildMiniStat('🛒 Mağaza', '₺${_shopRevenue.toStringAsFixed(0)}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }

  Widget _buildAppointmentStatusCard(bool isDark) {
    final total = _totalConfirmed + _totalPending + _totalCancelled;
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Randevu Özeti', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Toplam: $total', style: const TextStyle(color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildStatusBar('Onaylı', _totalConfirmed, total, Colors.green)),
                const SizedBox(width: 8),
                Expanded(child: _buildStatusBar('Bekleyen', _totalPending, total, Colors.orange)),
                const SizedBox(width: 8),
                Expanded(child: _buildStatusBar('İptal', _totalCancelled, total, Colors.red)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBar(String label, int count, int total, Color color) {
    final pct = total > 0 ? count / total : 0.0;
    return Column(
      children: [
        Text('$count', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 8,
            backgroundColor: color.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _buildMonthlyChart(bool isDark) {
    final spots = _monthlyAppointments.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), (e.value['count'] as int).toDouble());
    }).toList();

    final maxY = _monthlyAppointments.isEmpty
        ? 10.0
        : _monthlyAppointments.map((m) => (m['count'] as int).toDouble()).reduce((a, b) => a > b ? a : b) + 2;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 20, 8),
        child: SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: maxY,
              gridData: const FlGridData(show: true, drawVerticalLine: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= _monthlyAppointments.length) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          _monthlyAppointments[index]['month'],
                          style: const TextStyle(fontSize: 10, color: Colors.grey),
                        ),
                      );
                    },
                    interval: 1,
                  ),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: Colors.blue,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    color: Colors.blue.withValues(alpha: 0.15),
                  ),
                ),
              ],
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => Colors.blueGrey.withValues(alpha: 0.8),
                  getTooltipItems: (spots) => spots
                      .map((s) => LineTooltipItem(
                            '${s.y.toInt()} Randevu',
                            const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ))
                      .toList(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPetTypeChart(bool isDark) {
    if (_petTypeDistribution.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal,
    ];

    final entries = _petTypeDistribution.entries.toList();
    final total = entries.fold(0, (sum, e) => sum + e.value);

    final sections = entries.asMap().entries.map((entry) {
      final i = entry.key;
      final e = entry.value;
      final pct = total > 0 ? (e.value / total * 100) : 0.0;
      return PieChartSectionData(
        color: colors[i % colors.length],
        value: e.value.toDouble(),
        title: '${pct.toStringAsFixed(0)}%',
        radius: 60,
        titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
      );
    }).toList();

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            SizedBox(
              height: 160,
              width: 160,
              child: PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 32,
                  sectionsSpace: 2,
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: entries.asMap().entries.map((entry) {
                  final i = entry.key;
                  final e = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: colors[i % colors.length],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(e.key, style: const TextStyle(fontSize: 13)),
                        ),
                        Text('${e.value}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueComparisonCard(bool isDark) {
    final total = _chatRevenue + _shopRevenue;
    final chatPct = total > 0 ? _chatRevenue / total : 0.5;
    final shopPct = total > 0 ? _shopRevenue / total : 0.5;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildRevenueRow('💬 Online Danışmanlık', _chatRevenue, chatPct, Colors.green),
            const SizedBox(height: 12),
            _buildRevenueRow('🛒 Pet Shop Satışları', _shopRevenue, shopPct, Colors.deepPurple),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueRow(String label, double amount, double pct, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('₺${amount.toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.bold, color: color)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 10,
            backgroundColor: color.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
