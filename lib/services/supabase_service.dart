import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseClient client = Supabase.instance.client;

  static Stream<AuthState> get authStream => client.auth.onAuthStateChange;

  static User? get currentUser => client.auth.currentUser;
}
