// lib/core/services/ai_service.dart

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class AiService {
  late GenerativeModel _model;
  late ChatSession _chatSession;

  AiService() {
    // Get API Key from .env
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty || apiKey == 'YOUR_GEMINI_API_KEY_HERE') {
      throw Exception('API Anahtarı bulunamadı. Lütfen .env dosyasındaki GEMINI_API_KEY değerini güncelleyin.');
    }

    // Initialize Generative Model
    _model = GenerativeModel(
      model: 'gemini-pro',
      apiKey: apiKey,
      systemInstruction: Content.system('''
Sen profesyonel, şefkatli ve bilgili bir veteriner asistanısın (Patidost AI). 
Kullanıcılar evcil hayvanlarının sağlığı, bakımı, beslenmesi ve davranışları hakkında sorular soracaklar. 
Yanıtların kısa, açıklayıcı, destekleyici ve tıbbi açıdan güvenilir olmalı. 
ÖNEMLİ: Acil tıbbi durumlarda her zaman ilk tavsiyen "lütfen en yakın veteriner hekime başvurun" olmalıdır. 
Senin görevin bilgi vermek ve yönlendirmektir, kesin teşhis koymamalısın.
Diline her zaman empati katarak cevap ver.
      '''),
    );

    // Initialize Chat Session to keep conversation history
    _chatSession = _model.startChat();
  }

  /// Send message to Gemini and get the response text
  Future<String> sendMessage(String message) async {
    try {
      final response = await _chatSession.sendMessage(Content.text(message));
      return response.text ?? 'Yanıt alınamadı. Lütfen tekrar deneyin.';
    } catch (e) {
      return 'Hata: ${e.toString()}\nLütfen .env dosyanızdaki GEMINI_API_KEY değerinin doğru olduğundan emin olun.';
    }
  }

  /// Clear the chat session to start over
  void resetChat() {
    _chatSession = _model.startChat();
  }
}
