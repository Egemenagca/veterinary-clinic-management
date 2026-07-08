import 'package:supabase_flutter/supabase_flutter.dart';

class ErrorHandler {
  static String getMessage(dynamic e) {
    if (e is AuthException) {
      return _getAuthErrorMessage(e);
    } else if (e is PostgrestException) {
      return _getPostgrestErrorMessage(e);
    } else {
      return _getGenericErrorMessage(e);
    }
  }

  static String _getAuthErrorMessage(AuthException e) {
    // Mesaj içeriklerini küçük harfe çevirelim ki case-insensitive kontrol yapalım.
    final msg = e.message.toLowerCase();

    if (msg.contains('invalid login credentials')) {
      return 'E-posta adresi veya şifre hatalı.';
    } else if (msg.contains('email not confirmed')) {
      return 'Lütfen e-posta adresinizi doğrulayın.';
    } else if (msg.contains('user already registered')) {
      return 'Bu e-posta adresi ile zaten bir hesap bulunuyor.';
    } else if (msg.contains('weak_password') || msg.contains('password should be at least 6 characters')) {
      return 'Şifre çok zayıf. Lütfen en az 6 karakterli bir şifre belirleyin.';
    } else if (msg.contains('invalid email')) {
      return 'Geçersiz bir e-posta adresi girdiniz.';
    } else if (msg.contains('passwords must contain')) {
      return 'Şifreniz daha güçlü olmalıdır.';
    } else if (msg.contains('token expired')) {
      return 'Oturumunuzun süresi doldu, lütfen tekrar giriş yapın.';
    }
    
    // Bilinmeyen bir auth hatasında
    return 'Kimlik doğrulama işlemi sırasında bir hata oluştu. Lütfen tekrar deneyin.\nDetay: ${e.message}';
  }

  static String _getPostgrestErrorMessage(PostgrestException e) {
    final msg = e.message.toLowerCase();
    
    if (msg.contains('duplicate key value violates unique constraint') || e.code == '23505') {
      return 'Bu kayıt zaten mevcut.\nDetay: ${e.message}';
    } else if (msg.contains('violates foreign key constraint') || e.code == '23503') {
      return 'İlişkili bir veri bulunamadı veya silinmiş olabilir.\nDetay: ${e.message}';
    } else if (msg.contains('row level security') || msg.contains('new row violates row-level security')) {
      return 'Bu işlemi yapmaya yetkiniz bulunmuyor.\nDetay: ${e.message}';
    } else if (msg.contains('not found')) {
      return 'Aradığınız veri bulunamadı.\nDetay: ${e.message}';
    }

    return 'Veritabanı işlemi sırasında bir hata oluştu.\nDetay: ${e.message}';
  }

  static String _getGenericErrorMessage(dynamic e) {
    final msg = e.toString().toLowerCase();
    
    if (msg.contains('timeoutexception') || msg.contains('connection timeout')) {
      return 'Bağlantı zaman aşımına uğradı. İnternet bağlantınızı kontrol edin.\nDetay: ${e.toString()}';
    } else if (msg.contains('socketexception') || msg.contains('network is unreachable')) {
      return 'İnternet bağlantısı yok. Lütfen bağlantınızı kontrol edip tekrar deneyin.\nDetay: ${e.toString()}';
    }

    return 'Beklenmedik bir hata oluştu. Lütfen daha sonra tekrar deneyin.\nDetay: ${e.toString()}';
  }
}
