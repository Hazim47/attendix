import 'package:supabase_flutter/supabase_flutter.dart';

class RoleGuard {
  static Future<String> getRole() async {
    final client = Supabase.instance.client;

    final user = client.auth.currentUser;

    final res = await client
        .from('profiles')
        .select('role')
        .eq('id', user!.id)
        .single();

    return res['role'];
  }
}
