import 'supabase_service.dart';
import 'dart:io';

class AuthService {
  final _client = SupabaseService.client;

  /// ================= ADMIN =================
  Future<void> registerAdmin({
    required String email,
    required String password,
    required String companyName,
    required String companyCode,
    required File image,
  }) async {
    /// تحقق من وجود الشركة
    final existing = await _client
        .from('companies')
        .select()
        .eq('company_id', companyCode)
        .maybeSingle();

    if (existing != null) {
      throw Exception("Company already exists");
    }

    /// إنشاء الشركة
    final company = await _client
        .from('companies')
        .insert({'name': companyName, 'company_id': companyCode})
        .select()
        .single();

    /// إنشاء المستخدم
    final res = await _client.auth.signUp(email: email, password: password);

    final user = res.user;
    if (user == null) throw Exception("User failed");

    /// profile
    await _client.from('profiles').insert({
      'id': user.id,
      'email': email,
      'role': 'admin',
      'company_id': company['id'],
    });
  }

  /// ================= EMPLOYEE =================
  Future<void> registerEmployee({
    required String email,
    required String password,
    required String companyCode,
    required String name,
    required String position,
    required File image,
  }) async {
    final company = await _client
        .from('companies')
        .select()
        .eq('company_id', companyCode)
        .maybeSingle();

    if (company == null) {
      throw Exception("Company not found");
    }

    final res = await _client.auth.signUp(email: email, password: password);

    final user = res.user;
    if (user == null) throw Exception("User failed");

    await _client.from('profiles').insert({
      'id': user.id,
      'email': email,
      'role': 'employee',
      'company_id': company['id'],
    });

    await _client.from('employees').insert({
      'user_id': user.id,
      'company_id': company['id'],
      'name': name,
      'position': position,
    });
  }

  /// ================= LOGIN =================
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final res = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    final user = res.user;
    if (user == null) throw Exception("Login failed");

    final profile = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .single();

    return profile;
  }

  Future<void> logout() async {
    await _client.auth.signOut();
  }

  Future<void> resetPassword(String email) async {
    await _client.auth.resetPasswordForEmail(
      email,
      redirectTo: 'com.example.attendix://reset-password',
    );
  }
}
