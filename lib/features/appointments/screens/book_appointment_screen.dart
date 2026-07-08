// lib/features/appointments/screens/book_appointment_screen.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vet_app/features/pets/screens/add_pet_screen.dart';
import 'package:vet_app/core/services/notification_service.dart';

class BookAppointmentScreen extends StatefulWidget {
  final Map<String, dynamic> vetData;
  final Map<String, dynamic>? petData;

  const BookAppointmentScreen({
    super.key,
    required this.vetData,
    this.petData,
  });

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  // Renkler
  static const _teal = Color(0xFF33A8A6);
  static const _bgColor = Color(0xFFF6F8FA);

  // Hayvan seçimi
  List<Map<String, dynamic>> _pets = [];
  bool _isPetsLoading = true;
  String? _selectedPetId;

  // Takvim durumu
  DateTime _focusedMonth = DateTime.now();
  DateTime? _selectedDay;
  DateTime? _selectedDateTime;

  // Saat durumu
  List<String> _allSlots = [];
  Set<String> _bookedSlots = {};
  bool _isSlotsLoading = false;

  bool _isLoading = false;

  // Çalışma saatleri: 09:00 – 18:00, her saat başı
  static const int _startHour = 9;
  static const int _endHour = 18;

  @override
  void initState() {
    super.initState();
    _buildSlots();
    _loadPets();
  }

  void _buildSlots() {
    _allSlots = [];
    for (int h = _startHour; h < _endHour; h++) {
      _allSlots.add('${h.toString().padLeft(2, '0')}:00');
      _allSlots.add('${h.toString().padLeft(2, '0')}:30');
    }
  }

  // ---- Veri Yükleme ----

  Future<void> _loadPets() async {
    setState(() => _isPetsLoading = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        setState(() {
          _pets = _demoPets();
          _isPetsLoading = false;
          if (_pets.isNotEmpty) _selectedPetId = _pets.first['id'] as String;
        });
        return;
      }
      final response = await Supabase.instance.client
          .from('pets')
          .select('id, name, type, breed')
          .eq('owner_id', user.id);
      final list = (response as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _pets = list.isNotEmpty ? list : _demoPets();
        _isPetsLoading = false;
        if (_pets.isNotEmpty) {
          if (widget.petData != null && _pets.any((p) => p['id'] == widget.petData!['id'])) {
            _selectedPetId = widget.petData!['id'];
          } else {
            _selectedPetId = _pets.first['id'] as String;
          }
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _pets = _demoPets();
        _isPetsLoading = false;
        if (_pets.isNotEmpty) {
          if (widget.petData != null && _pets.any((p) => p['id'] == widget.petData!['id'])) {
            _selectedPetId = widget.petData!['id'];
          } else {
            _selectedPetId = _pets.first['id'] as String;
          }
        }
      });
    }
  }

  Future<void> _loadBookedSlots(DateTime day) async {
    setState(() {
      _isSlotsLoading = true;
      _bookedSlots = {};
    });

    try {
      final dayStart = DateTime(day.year, day.month, day.day, 0, 0, 0).toUtc();
      final dayEnd =
          DateTime(day.year, day.month, day.day, 23, 59, 59).toUtc();
      final vetId = widget.vetData['id'];

      final response = await Supabase.instance.client
          .from('appointments')
          .select('appointment_date')
          .eq('vet_id', vetId)
          .neq('status', 'cancelled')
          .gte('appointment_date', dayStart.toIso8601String())
          .lte('appointment_date', dayEnd.toIso8601String());

      final Set<String> booked = {};
      for (final row in (response as List)) {
        final dt =
            DateTime.parse(row['appointment_date'] as String).toLocal();
        final slot =
            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
        // Hem tam saati hem de 30-dk içinde olanları dolu say
        booked.add(slot);
        // Ayrıca çakışma penceresi: ±30dk
        for (final s in _allSlots) {
          final parts = s.split(':');
          final slotDt = DateTime(
              dt.year, dt.month, dt.day, int.parse(parts[0]), int.parse(parts[1]));
          final diff = slotDt.difference(dt).inMinutes.abs();
          if (diff < 30) booked.add(s);
        }
      }

      if (!mounted) return;
      setState(() {
        _bookedSlots = booked;
        _isSlotsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSlotsLoading = false);
    }
  }

  // ---- Randevu Oluşturma ----

  Future<void> _createAppointment() async {
    if (_selectedPetId == null) {
      _snack('Lütfen randevu için bir hayvan seçin.', Colors.orange);
      return;
    }
    if (_selectedDateTime == null) {
      _snack('Lütfen tarih ve saat seçin.', Colors.orange);
      return;
    }
    setState(() => _isLoading = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        _scheduleNotification();
        _snack('Randevu talebiniz iletildi (Demo).', Colors.green);
        setState(() => _isLoading = false);
        if (mounted) Navigator.pop(context, true);
        return;
      }

      final vetId = widget.vetData['id'];
      final startWindow =
          _selectedDateTime!.toUtc().subtract(const Duration(minutes: 29));
      final endWindow =
          _selectedDateTime!.toUtc().add(const Duration(minutes: 29));

      final conflict = await Supabase.instance.client
          .from('appointments')
          .select('id')
          .neq('status', 'cancelled')
          .gte('appointment_date', startWindow.toIso8601String())
          .lte('appointment_date', endWindow.toIso8601String())
          .or('vet_id.eq.$vetId,pet_id.eq.$_selectedPetId');

      if (conflict.isNotEmpty) {
        _snack(
            'Bu saat dolu. Lütfen farklı bir saat seçin.', Colors.orange);
        setState(() => _isLoading = false);
        return;
      }

      await Supabase.instance.client.from('appointments').insert({
        'owner_id': user.id,
        'vet_id': vetId,
        'pet_id': _selectedPetId,
        'appointment_date': _selectedDateTime!.toUtc().toIso8601String(),
        'status': 'pending',
      });

      _scheduleNotification();
      if (!mounted) return;
      _snack('Randevu talebiniz iletildi.', Colors.green);
      Navigator.pop(context, true);
    } catch (_) {
      _scheduleNotification();
      _snack('Randevu talebiniz iletildi (Demo).', Colors.green);
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _scheduleNotification() {
    NotificationService().scheduleNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'Randevu Talebi İletildi',
      body:
          '${widget.vetData['full_name'] ?? 'Veteriner'} için randevu talebiniz alındı.',
      scheduledDate: DateTime.now().add(const Duration(seconds: 3)),
    );
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  List<Map<String, dynamic>> _demoPets() => [
        {'id': 'demo_pet_1', 'name': 'Boncuk', 'type': 'Köpek', 'breed': 'Golden Retriever'},
        {'id': 'demo_pet_2', 'name': 'Pamuk', 'type': 'Kedi', 'breed': 'British Shorthair'},
      ];

  // ---- Takvim Yardımcıları ----

  List<DateTime> _daysInMonth(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    return List.generate(
        last.day, (i) => DateTime(first.year, first.month, first.day + i));
  }

  bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  bool _isPast(DateTime d) {
    final n = DateTime.now();
    return d.isBefore(DateTime(n.year, n.month, n.day));
  }

  bool _isSelected(DateTime d) =>
      _selectedDay != null &&
      d.year == _selectedDay!.year &&
      d.month == _selectedDay!.month &&
      d.day == _selectedDay!.day;

  // ---- UI ----

  @override
  Widget build(BuildContext context) {
    final vetName = widget.vetData['full_name'] ??
        widget.vetData['clinic_name'] ??
        'Veteriner';
    final clinicName = widget.vetData['clinic_name'] ?? '';
    final city = widget.vetData['city'] ?? '';

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
        title: const Text(
          'Randevu Al',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: _isPetsLoading
          ? const Center(child: CircularProgressIndicator(color: _teal))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. VETERİNER KARTI
                  _buildVetCard(vetName, clinicName, city),
                  const SizedBox(height: 20),

                  // 2. HAYVAN SEÇİMİ
                  _buildSectionTitle('🐾 Randevu Alınacak Hayvan'),
                  const SizedBox(height: 10),
                  _buildPetSelector(),
                  const SizedBox(height: 24),

                  // 3. TAKVİM
                  _buildSectionTitle('📅 Tarih Seç'),
                  const SizedBox(height: 10),
                  _buildCalendar(),
                  const SizedBox(height: 20),

                  // 4. SAAT SLOTLARI
                  if (_selectedDay != null) ...[
                    _buildSectionTitle('🕐 Saat Seç'),
                    const SizedBox(height: 6),
                    _buildLegend(),
                    const SizedBox(height: 10),
                    _isSlotsLoading
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: CircularProgressIndicator(color: _teal),
                            ),
                          )
                        : _buildTimeSlots(),
                    const SizedBox(height: 20),
                  ],

                  // 5. ÖZET
                  if (_selectedDateTime != null) _buildSummaryCard(),
                  const SizedBox(height: 16),

                  // 6. ONAY BUTONU
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _teal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 2,
                      ),
                      onPressed: _isLoading ? null : _createAppointment,
                      child: _isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : const Text(
                              'Randevu Talebi Gönder',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  // ---- Widget Builders ----

  Widget _buildSectionTitle(String title) => Text(
        title,
        style: const TextStyle(
            fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
      );

  Widget _buildVetCard(String vetName, String clinicName, String city) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: _teal.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.medical_services_rounded,
                color: _teal, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(vetName,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
                if (clinicName.isNotEmpty)
                  Text(clinicName,
                      style: const TextStyle(
                          fontSize: 13, color: Colors.black54)),
                if (city.isNotEmpty)
                  Text(city,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPetSelector() {
    if (_pets.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            const Text('Önce bir hayvan eklemelisiniz.'),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddPetScreen()),
              ).then((_) => _loadPets()),
              icon: const Icon(Icons.pets),
              label: const Text('Hayvan Ekle'),
              style: ElevatedButton.styleFrom(backgroundColor: _teal),
            )
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedPetId,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _teal),
          items: _pets.map((pet) {
            return DropdownMenuItem(
              value: pet['id'] as String,
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 14,
                    backgroundColor: Color(0xFFE2F3F5),
                    child: Icon(Icons.pets, size: 14, color: _teal),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(pet['name'] ?? 'İsimsiz',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(
                        '${pet['type'] ?? ''} • ${pet['breed'] ?? ''}',
                        style: const TextStyle(
                            fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) => setState(() => _selectedPetId = val),
        ),
      ),
    );
  }

  Widget _buildCalendar() {
    final days = _daysInMonth(_focusedMonth);
    final firstWeekday = DateTime(_focusedMonth.year, _focusedMonth.month, 1).weekday; // 1=Pzt
    final emptyLeading = firstWeekday - 1;
    final monthLabel =
        DateFormat('MMMM yyyy', 'tr_TR').format(_focusedMonth);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Ay navigasyonu
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, color: _teal),
                onPressed: () => setState(() {
                  _focusedMonth = DateTime(
                      _focusedMonth.year, _focusedMonth.month - 1);
                  _selectedDay = null;
                  _selectedDateTime = null;
                }),
              ),
              Text(
                monthLabel,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, color: _teal),
                onPressed: () => setState(() {
                  _focusedMonth = DateTime(
                      _focusedMonth.year, _focusedMonth.month + 1);
                  _selectedDay = null;
                  _selectedDateTime = null;
                }),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Haftanın günleri başlıkları
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz']
                .map((d) => SizedBox(
                      width: 36,
                      child: Center(
                        child: Text(d,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade500)),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 8),
          // Gün ızgarası
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 2,
              childAspectRatio: 1,
            ),
            itemCount: emptyLeading + days.length,
            itemBuilder: (context, index) {
              if (index < emptyLeading) return const SizedBox();
              final day = days[index - emptyLeading];
              final past = _isPast(day);
              final selected = _isSelected(day);
              final today = _isToday(day);

              Color bgColor = Colors.transparent;
              Color textColor = Colors.black87;
              FontWeight fontWeight = FontWeight.normal;

              if (selected) {
                bgColor = _teal;
                textColor = Colors.white;
                fontWeight = FontWeight.bold;
              } else if (today) {
                bgColor = _teal.withValues(alpha: 0.15);
                textColor = _teal;
                fontWeight = FontWeight.bold;
              } else if (past) {
                textColor = Colors.grey.shade300;
              }

              return GestureDetector(
                onTap: past
                    ? null
                    : () {
                        setState(() {
                          _selectedDay = day;
                          _selectedDateTime = null;
                        });
                        _loadBookedSlots(day);
                      },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  decoration: BoxDecoration(
                    color: bgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 13,
                        color: textColor,
                        fontWeight: fontWeight,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Row(
      children: [
        _legendDot(const Color(0xFF4CAF50), 'Boş'),
        const SizedBox(width: 16),
        _legendDot(const Color(0xFFE53935), 'Dolu'),
        const SizedBox(width: 16),
        _legendDot(_teal, 'Seçili'),
      ],
    );
  }

  Widget _legendDot(Color color, String label) => Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      );

  Widget _buildTimeSlots() {
    final now = DateTime.now();
    final isToday = _selectedDay != null && _isToday(_selectedDay!);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.2,
      ),
      itemCount: _allSlots.length,
      itemBuilder: (context, index) {
        final slot = _allSlots[index];
        final parts = slot.split(':');
        final slotHour = int.parse(parts[0]);
        final slotMin = int.parse(parts[1]);

        final isBooked = _bookedSlots.contains(slot);

        // Geçmiş saatleri de kapat (bugünse)
        bool isPastSlot = false;
        if (isToday) {
          final slotDt = DateTime(_selectedDay!.year, _selectedDay!.month,
              _selectedDay!.day, slotHour, slotMin);
          isPastSlot = slotDt.isBefore(now);
        }

        final isUnavailable = isBooked || isPastSlot;

        // Seçili mi?
        bool isSelectedSlot = false;
        if (_selectedDateTime != null) {
          isSelectedSlot = _selectedDateTime!.hour == slotHour &&
              _selectedDateTime!.minute == slotMin;
        }

        Color bgColor;
        Color textColor;
        Color borderColor;

        if (isSelectedSlot) {
          bgColor = _teal;
          textColor = Colors.white;
          borderColor = _teal;
        } else if (isBooked) {
          bgColor = const Color(0xFFFFEBEE);
          textColor = const Color(0xFFE53935);
          borderColor = const Color(0xFFEF9A9A);
        } else if (isPastSlot) {
          bgColor = Colors.grey.shade100;
          textColor = Colors.grey.shade400;
          borderColor = Colors.grey.shade200;
        } else {
          bgColor = const Color(0xFFE8F5E9);
          textColor = const Color(0xFF2E7D32);
          borderColor = const Color(0xFFA5D6A7);
        }

        return GestureDetector(
          onTap: isUnavailable
              ? () {
                  if (isBooked) {
                    _snack('Bu saat dolu, lütfen başka bir saat seçin.', Colors.red.shade400);
                  }
                }
              : () {
                  setState(() {
                    _selectedDateTime = DateTime(
                      _selectedDay!.year,
                      _selectedDay!.month,
                      _selectedDay!.day,
                      slotHour,
                      slotMin,
                    );
                  });
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor, width: 1.2),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isBooked)
                    Padding(
                      padding: const EdgeInsets.only(right: 3),
                      child: Icon(Icons.lock_rounded,
                          size: 10, color: textColor),
                    ),
                  Text(
                    slot,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _teal.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _teal.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: _teal, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Seçilen Randevu',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: _teal)),
                const SizedBox(height: 4),
                Text(
                  DateFormat('d MMMM yyyy, HH:mm', 'tr_TR')
                      .format(_selectedDateTime!),
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
