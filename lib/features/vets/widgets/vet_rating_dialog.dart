// lib/features/vets/widgets/vet_rating_dialog.dart
// Özellik 3: Veteriner Değerlendirme Sistemi

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vet_app/core/theme/app_theme.dart';

class VetRatingDialog extends StatefulWidget {
  final String vetId;
  final String vetName;
  final String? appointmentId;

  const VetRatingDialog({
    super.key,
    required this.vetId,
    required this.vetName,
    this.appointmentId,
  });

  @override
  State<VetRatingDialog> createState() => _VetRatingDialogState();

  /// Yorum gönderme metodu — dışarıdan da çağrılabilir
  static Future<void> show(
    BuildContext context, {
    required String vetId,
    required String vetName,
    String? appointmentId,
  }) {
    return showDialog(
      context: context,
      builder: (_) => VetRatingDialog(vetId: vetId, vetName: vetName, appointmentId: appointmentId),
    );
  }
}

class _VetRatingDialogState extends State<VetRatingDialog> {
  int _selectedRating = 0;
  final _commentController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen en az 1 yıldız seçin.')));
      return;
    }
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    setState(() => _isSubmitting = true);

    try {
      // 1. Yorumu kaydet
      await Supabase.instance.client.from('reviews').upsert({
        'vet_id': widget.vetId,
        'owner_id': user.id,
        if (widget.appointmentId != null) 'appointment_id': widget.appointmentId,
        'rating': _selectedRating,
        'comment': _commentController.text.trim().isEmpty ? null : _commentController.text.trim(),
      }, onConflict: 'vet_id, owner_id');

      // 2. Veterinerin ortalama puanını güncelle
      final reviews = await Supabase.instance.client
          .from('reviews')
          .select('rating')
          .eq('vet_id', widget.vetId);

      if (reviews.isNotEmpty) {
        final avg = reviews.map((r) => (r['rating'] as num).toDouble()).reduce((a, b) => a + b) / reviews.length;
        await Supabase.instance.client
            .from('vets')
            .upsert({'id': widget.vetId, 'rating': avg}, onConflict: 'id');
      }

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Değerlendirmeniz için teşekkürler! 🙏'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata oluştu. Tablo eksik olabilir.'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Başlık
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accentGold.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.star_rounded, color: AppColors.accentGold, size: 36),
            ),
            const SizedBox(height: 16),
            Text('Değerlendirme', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
              widget.vetName,
              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Yıldız Seçici
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final star = index + 1;
                return GestureDetector(
                  onTap: () => setState(() => _selectedRating = star),
                  child: AnimatedScale(
                    scale: _selectedRating >= star ? 1.2 : 1.0,
                    duration: const Duration(milliseconds: 150),
                    child: Icon(
                      _selectedRating >= star ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: _selectedRating >= star ? AppColors.accentGold : Colors.grey[400],
                      size: 40,
                    ),
                  ),
                );
              }),
            ),
            if (_selectedRating > 0) ...[
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  _selectedRating == 1 ? 'Çok kötü 😞'
                    : _selectedRating == 2 ? 'Kötü 😕'
                    : _selectedRating == 3 ? 'Orta 😐'
                    : _selectedRating == 4 ? 'İyi 😊'
                    : 'Mükemmel! 🤩',
                  key: ValueKey(_selectedRating),
                  style: const TextStyle(color: AppColors.accentGold, fontWeight: FontWeight.bold),
                ),
              ),
            ],
            const SizedBox(height: 20),

            // Yorum alanı
            TextField(
              controller: _commentController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Yorumunuzu buraya yazın... (isteğe bağlı)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Theme.of(context).dividerColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Theme.of(context).dividerColor),
                ),
                filled: true,
                fillColor: isDark ? AppColors.darkInputFill : AppColors.lightInputFill,
              ),
            ),
            const SizedBox(height: 24),

            // Butonlar
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: const Text('Vazgeç'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentGold,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Gönder', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
