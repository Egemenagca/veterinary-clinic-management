import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  final supabase = SupabaseClient(
    'https://nffubsbqliggxcoozbvo.supabase.co',
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5mZnVic2JxbGlnZ3hjb296YnZvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjMwNTczMDUsImV4cCI6MjA3ODYzMzMwNX0.ZssetRxNg6QUQNeP9SqvsAVMgIcIYwj75-_lRe56fxo',
  );

  final email = 'test_rls_${DateTime.now().millisecondsSinceEpoch}@example.com';
  final password = 'password123';

  try {
    print('Registering test user...');
    final authRes = await supabase.auth.signUp(email: email, password: password);
    final user = authRes.user;

    if (user == null) {
      print('Failed to register user');
      exit(1);
    }
    
    print('User registered with ID: ${user.id}');
    
    // Test chat session insert
    print('Testing chat session insert...');
    try {
      final res = await supabase.from('chat_sessions').insert({
        'owner_id': user.id,
        'vet_id': user.id, // Just using the same id for testing foreign key
        'session_price': 100.0,
        'status': 'active',
      }).select().single();
      print('Insert successful: $res');
    } catch (e) {
      print('Insert failed: $e');
    }

  } catch (e) {
    print('Error: $e');
  }
  exit(0);
}
