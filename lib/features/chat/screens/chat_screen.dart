// lib/features/chat/screens/chat_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:vet_app/core/theme/app_theme.dart';
import 'package:vet_app/core/utils/error_handler.dart';
import 'package:vet_app/features/pets/screens/pet_detail_screen.dart';

class ChatScreen extends StatefulWidget {
  final String sessionId;
  final String chatPartnerName;
  final Map<String, dynamic>? petData;
  final bool isVetView;

  const ChatScreen({
    super.key,
    required this.sessionId,
    required this.chatPartnerName,
    this.petData,
    this.isVetView = false,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  String? get _currentUserId => Supabase.instance.client.auth.currentUser?.id;
  bool _isSending = false;
  bool _partnerIsTyping = false;
  
  late final Stream<List<Map<String, dynamic>>> _messagesStream;
  RealtimeChannel? _presenceChannel;

  @override
  void initState() {
    super.initState();

    // Realtime mesaj akışı
    _messagesStream = Supabase.instance.client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('session_id', widget.sessionId)
        .order('created_at', ascending: true);

    // Presence kanalı — "yazıyor..." için
    _presenceChannel = Supabase.instance.client.channel('chat_presence_${widget.sessionId}');

    _presenceChannel!
        .onPresenceSync((payload) {
          _updateTypingState();
        })
        .onPresenceJoin((payload) {
          _updateTypingState();
        })
        .onPresenceLeave((payload) {
          _updateTypingState();
        })
        .subscribe((status, error) async {
          if (status == RealtimeSubscribeStatus.subscribed) {
            await _presenceChannel!.track({
              'user_id': _currentUserId,
              'typing': false,
              'online_at': DateTime.now().toIso8601String(),
            });
          }
        });
  }

  void _updateTypingState() {
    if (!mounted) return;
    final state = _presenceChannel?.presenceState();
    if (state == null) return;
    
    bool partnerTyping = false;
    
    try {
      if (state is List) {
        for (final item in state) {
          final presences = (item as dynamic).presences;
          if (presences is List) {
            for (final presence in presences) {
              final data = (presence as dynamic).payload;
              if (data != null && data['user_id'] != _currentUserId && data['typing'] == true) {
                partnerTyping = true;
              }
            }
          }
        }
      }
    } catch (_) {}
    
    setState(() {
      _partnerIsTyping = partnerTyping;
    });
  }

  void _onTextChanged(String text) async {
    // Yazıyor... durumunu güncelle
    try {
      await _presenceChannel?.track({
        'user_id': _currentUserId,
        'typing': text.isNotEmpty,
        'online_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _presenceChannel?.unsubscribe();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    setState(() => _isSending = true);
    _messageController.clear();

    // Typing'i durdur
    try {
      await _presenceChannel?.track({
        'user_id': user.id,
        'typing': false,
        'online_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
    
    try {
      await Supabase.instance.client.from('chat_messages').insert({
        'session_id': widget.sessionId,
        'sender_id': user.id,
        'content': content,
      });
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorHandler.getMessage(e)), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onTap: widget.petData != null ? () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PetDetailScreen(
                  petData: widget.petData!,
                  isVetView: widget.isVetView,
                ),
              ),
            );
          } : null,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person_rounded, size: 20, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.chatPartnerName,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: Colors.white),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _partnerIsTyping
                          ? const Text(
                              'yazıyor...',
                              key: ValueKey('typing'),
                              style: TextStyle(color: Colors.white70, fontSize: 12),
                            )
                          : const Text(
                              'çevrimiçi',
                              key: ValueKey('online'),
                              style: TextStyle(color: Colors.white60, fontSize: 12),
                            ),
                    ),
                  ],
                ),
              ),
              if (widget.petData != null)
                const Icon(Icons.pets_rounded, color: Colors.white70, size: 20),
            ],
          ),
        ),
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: AppColors.primaryGradient),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // ── MESAJ LİSTESİ ──
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _messagesStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text(ErrorHandler.getMessage(snapshot.error)));
                }

                final messages = snapshot.data ?? [];
                
                // Yeni mesaj gelince scroll
                WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chat_bubble_outline_rounded, size: 64, color: Theme.of(context).dividerColor),
                        const SizedBox(height: 16),
                        Text(
                          'Henüz mesaj yok.\nİlk mesajı siz gönderin!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                  itemCount: messages.length + (_partnerIsTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    // "Yazıyor..." balonu
                    if (_partnerIsTyping && index == messages.length) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(20),
                              topRight: Radius.circular(20),
                              bottomRight: Radius.circular(20),
                            ),
                            border: Border.all(color: Theme.of(context).dividerColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(3, (i) => _DotAnimation(delay: i * 150)),
                          ),
                        ),
                      );
                    }

                    final msg = messages[index];
                    final isMe = msg['sender_id'] == _currentUserId;
                    final time = DateTime.parse(msg['created_at']).toLocal();
                    final timeStr = DateFormat('HH:mm').format(time);

                    // Tarih ayraçları
                    Widget? dateDivider;
                    if (index == 0) {
                      dateDivider = _buildDateDivider(context, time);
                    } else {
                      final prevTime = DateTime.parse(messages[index - 1]['created_at']).toLocal();
                      if (!isSameDay(time, prevTime)) {
                        dateDivider = _buildDateDivider(context, time);
                      }
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (dateDivider != null) dateDivider,
                        Align(
                          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: isMe
                                  ? (isDark ? AppColors.primaryTealDark : AppColors.primaryTeal)
                                  : Theme.of(context).cardColor,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(20),
                                topRight: const Radius.circular(20),
                                bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(0),
                                bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(20),
                              ),
                              border: isMe ? null : Border.all(color: Theme.of(context).dividerColor),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
                                  blurRadius: 5,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                            child: Column(
                              crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg['content'],
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: isMe ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  timeStr,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isMe ? Colors.white.withValues(alpha: 0.7) : Theme.of(context).textTheme.bodySmall?.color,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          // ── YAZMA ALANI ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
                  offset: const Offset(0, -4),
                  blurRadius: 16,
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      onChanged: _onTextChanged,
                      maxLines: null,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Bir mesaj yazın...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: isDark ? AppColors.darkInputFill : AppColors.lightInputFill,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: _isSending ? null : _sendMessage,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryTeal.withValues(alpha: 0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: _isSending
                          ? const SizedBox(
                              width: 24, height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : const Icon(Icons.send_rounded, color: Colors.white, size: 24),
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildDateDivider(BuildContext context, DateTime date) {
    final dateStr = DateFormat('d MMMM y', 'tr_TR').format(date);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(child: Divider(color: Theme.of(context).dividerColor)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: Text(dateStr, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 12)),
            ),
          ),
          Expanded(child: Divider(color: Theme.of(context).dividerColor)),
        ],
      ),
    );
  }

  bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

// Nokta animasyonu for yazıyor... göstergesi
class _DotAnimation extends StatefulWidget {
  final int delay;
  const _DotAnimation({required this.delay});

  @override
  State<_DotAnimation> createState() => _DotAnimationState();
}

class _DotAnimationState extends State<_DotAnimation> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0, end: -6).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: Interval(widget.delay / 900.0, (widget.delay + 300) / 900.0, curve: Curves.easeInOut),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, _anim.value),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: 8, height: 8,
          decoration: BoxDecoration(
            color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.5),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
