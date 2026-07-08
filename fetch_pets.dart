import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  final supabase = SupabaseClient(
    'https://nffubsbqliggxcoozbvo.supabase.co',
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5mZnVic2JxbGlnZ3hjb296YnZvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjMwNTczMDUsImV4cCI6MjA3ODYzMzMwNX0.ZssetRxNg6QUQNeP9SqvsAVMgIcIYwj75-_lRe56fxo',
  );

  try {
    final res = await supabase.from('pets').select().limit(1);
    print(res);
  } catch (e) {
    print('Error: $e');
  }
  exit(0);
}
