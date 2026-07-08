// lib/features/appointments/screens/my_appointments_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:vet_app/core/theme/app_theme.dart';
import 'package:vet_app/core/utils/error_handler.dart';

class MyAppointmentsScreen extends StatefulWidget {
  const MyAppointmentsScreen({super.key});

  @override
  State<MyAppointmentsScreen> createState() => _MyAppointmentsScreenState();
}

class _MyAppointmentsScreenState extends State<MyAppointmentsScreen> {
  List<Map<String, dynamic>> _allAppointments = [];
  bool _isLoading = true;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _fetchMyAppointments();
  }

  Future<void> _fetchMyAppointments() async {
    setState(() => _isLoading = true);
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      setState(() {
        _allAppointments = _demoAppointments();
        _isLoading = false;
      });
      return;
    }

    try {
      final response = await Supabase.instance.client
          .from('appointments')
          .select('''
            id,
            appointment_date,
            status,
            notes,
            pets ( name, type ),
            profiles:vet_id ( clinic_name, full_name )
          ''')
          .eq('owner_id', user.id)
          .order('appointment_date', ascending: true);

      final results = response.map((item) => Map<String, dynamic>.from(item)).toList();
      setState(() {
        _allAppointments = results.isEmpty ? _demoAppointments() : results;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _allAppointments = _demoAppointments();
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _demoAppointments() {
    final now = DateTime.now();
    return [
      {
        'id': 'demo_appt_1',
        'appointment_date': now.add(const Duration(days: 2)).toIso8601String(),
        'status': 'confirmed',
        'notes': null,
        'pets': {'name': 'Boncuk', 'type': 'Köpek'},
        'profiles': {'clinic_name': 'Pati Dostları Veteriner Kliniği', 'full_name': 'Dr. Ayşe Yılmaz'},
      },
      {
        'id': 'demo_appt_2',
        'appointment_date': now.add(const Duration(days: 2, hours: 3)).toIso8601String(),
        'status': 'pending',
        'notes': 'Aşı kontrolü',
        'pets': {'name': 'Pamuk', 'type': 'Kedi'},
        'profiles': {'clinic_name': 'Sağlıklı Patiler', 'full_name': 'Dr. Mehmet Kaya'},
      },
      {
        'id': 'demo_appt_3',
        'appointment_date': now.subtract(const Duration(days: 3)).toIso8601String(),
        'status': 'completed',
        'notes': null,
        'pets': {'name': 'Karamel', 'type': 'Kedi'},
        'profiles': {'clinic_name': 'Mutlu Hayvanlar Kliniği', 'full_name': 'Dr. Zeynep Çelik'},
      },
      {
        'id': 'demo_appt_4',
        'appointment_date': now.add(const Duration(days: 7)).toIso8601String(),
        'status': 'confirmed',
        'notes': 'Röntgen için',
        'pets': {'name': 'Boncuk', 'type': 'Köpek'},
        'profiles': {'clinic_name': 'Pati Dostları Veteriner Kliniği', 'full_name': 'Dr. Ayşe Yılmaz'},
      },
    ];
  }

  // Bir tarihte randevu olup olmadığını kontrol et
  List<Map<String, dynamic>> _getAppointmentsForDay(DateTime day) {
    return _allAppointments.where((appt) {
      final date = DateTime.parse(appt['appointment_date']).toLocal();
      return isSameDay(date, day);
    }).toList();
  }

  // Etkinlik işaretçi builder
  List<dynamic> _eventLoader(DateTime day) {
    return _getAppointmentsForDay(day);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedDayAppointments = _selectedDay != null ? _getAppointmentsForDay(_selectedDay!) : <Map<String, dynamic>>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Randevularım', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _fetchMyAppointments,
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // ── TAKVİM ──
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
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
                  child: TableCalendar(
                    locale: 'tr_TR',
                    firstDay: DateTime.utc(2024, 1, 1),
                    lastDay: DateTime.utc(2026, 12, 31),
                    focusedDay: _focusedDay,
                    calendarFormat: _calendarFormat,
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    eventLoader: _eventLoader,
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });
                    },
                    onFormatChanged: (format) {
                      setState(() {
                        _calendarFormat = format;
                      });
                    },
                    onPageChanged: (focusedDay) {
                      _focusedDay = focusedDay;
                    },
                    calendarStyle: CalendarStyle(
                      todayDecoration: BoxDecoration(
                        color: AppColors.accentGold.withValues(alpha: 0.3),
                        shape: BoxShape.circle,
                      ),
                      selectedDecoration: const BoxDecoration(
                        color: AppColors.primaryTeal,
                        shape: BoxShape.circle,
                      ),
                      markerDecoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                      weekendTextStyle: TextStyle(color: AppColors.error.withValues(alpha: 0.7)),
                    ),
                    headerStyle: const HeaderStyle(
                      formatButtonDecoration: BoxDecoration(
                        color: AppColors.primaryTeal,
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      formatButtonTextStyle: TextStyle(color: Colors.white, fontSize: 12),
                      titleCentered: true,
                      formatButtonShowsNext: false,
                    ),
                    calendarBuilders: CalendarBuilders(
                      markerBuilder: (context, day, events) {
                        if (events.isEmpty) return null;
                        return Positioned(
                          bottom: 4,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: events.take(3).map((e) {
                              final appt = e as Map<String, dynamic>;
                              Color dot;
                              switch (appt['status']) {
                                case 'confirmed': dot = AppColors.success; break;
                                case 'pending': dot = AppColors.warning; break;
                                case 'completed': dot = Colors.grey; break;
                                default: dot = AppColors.error;
                              }
                              return Container(
                                width: 6, height: 6,
                                margin: const EdgeInsets.symmetric(horizontal: 1),
                                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // ── SEÇİLİ GÜN BAŞLIK ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Row(
                    children: [
                      Text(
                        _selectedDay != null
                            ? DateFormat('d MMMM y', 'tr_TR').format(_selectedDay!)
                            : 'Bir gün seçin',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(width: 8),
                      if (selectedDayAppointments.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTeal.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${selectedDayAppointments.length} randevu',
                            style: const TextStyle(color: AppColors.primaryTeal, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        )
                    ],
                  ),
                ),

                // ── RANDEVU LİSTESİ ──
                Expanded(
                  child: selectedDayAppointments.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.event_available_rounded, size: 56, color: Theme.of(context).dividerColor),
                              const SizedBox(height: 12),
                              Text(
                                'Bu günde randevu yok',
                                style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: selectedDayAppointments.length,
                          itemBuilder: (context, index) {
                            return _buildAppointmentCard(context, selectedDayAppointments[index], isDark);
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildAppointmentCard(BuildContext context, Map<String, dynamic> app, bool isDark) {
    final vetData = app['profiles'] as Map<String, dynamic>?;
    final petData = app['pets'] as Map<String, dynamic>?;
    final clinicName = vetData?['clinic_name'] ?? 'Bilinmeyen Klinik';
    final vetName = vetData?['full_name'] ?? '';
    final petName = petData?['name'] ?? 'Bilinmeyen Hayvan';
    final petType = petData?['type'] ?? '';
    final date = DateTime.parse(app['appointment_date']).toLocal();
    final timeStr = DateFormat('HH:mm').format(date);
    final status = app['status'] as String;

    Color statusColor = AppColors.warning;
    String statusText = 'Beklemede';
    IconData statusIcon = Icons.hourglass_empty_rounded;
    if (status == 'confirmed') { statusColor = AppColors.success; statusText = 'Onaylandı'; statusIcon = Icons.check_circle_rounded; }
    if (status == 'cancelled') { statusColor = AppColors.error; statusText = 'İptal'; statusIcon = Icons.cancel_rounded; }
    if (status == 'completed') { statusColor = Colors.grey; statusText = 'Tamamlandı'; statusIcon = Icons.done_all_rounded; }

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
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 8,
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), bottomLeft: Radius.circular(20)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Saat göstergesi
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTeal.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.access_time_rounded, size: 14, color: AppColors.primaryTeal),
                              const SizedBox(width: 4),
                              Text(timeStr, style: const TextStyle(color: AppColors.primaryTeal, fontWeight: FontWeight.bold, fontSize: 14)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: statusColor.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(statusIcon, color: statusColor, size: 13),
                              const SizedBox(width: 4),
                              Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(clinicName, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(vetName, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.accentGold.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.pets_rounded, size: 14, color: AppColors.accentGold),
                        ),
                        const SizedBox(width: 8),
                        Text('$petName', style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 4),
                        if (petType.isNotEmpty) Text('($petType)', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 12)),
                      ],
                    ),
                    if (app['notes'] != null && app['notes'].toString().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.notes_rounded, size: 14, color: Theme.of(context).textTheme.bodySmall?.color),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              app['notes'],
                              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 12),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        ],
                      )
                    ]
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
