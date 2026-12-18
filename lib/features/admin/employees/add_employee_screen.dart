import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/supabase_service.dart';
import 'package:attendix/features/language/app_language.dart';

class AddEmployeeScreen extends StatefulWidget {
  const AddEmployeeScreen({super.key});

  @override
  State<AddEmployeeScreen> createState() => _AddEmployeeScreenState();
}

class _AddEmployeeScreenState extends State<AddEmployeeScreen> {
  final _name = TextEditingController();
  final _position = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _salary = TextEditingController();
  final _hourly = TextEditingController();
  final _hoursPerDay = TextEditingController();
  final _vacation = TextEditingController();

  bool _loading = false;

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _salaryError;
  String? _hourlyError;

  late VoidCallback _langListener;

  @override
  void initState() {
    super.initState();
    _loadCache();

    _langListener = () {
      if (mounted) setState(() {});
    };

    AppText.langNotifier.addListener(_langListener);
  }

  @override
  void dispose() {
    AppText.langNotifier.removeListener(_langListener);

    _name.dispose();
    _position.dispose();
    _email.dispose();
    _password.dispose();
    _salary.dispose();
    _hourly.dispose();
    _hoursPerDay.dispose();
    _vacation.dispose();

    super.dispose();
  }

  // ================= CACHE =================
  Future<void> _loadCache() async {
    final prefs = await SharedPreferences.getInstance();
    _name.text = prefs.getString('last_employee_name') ?? "";
    if (mounted) setState(() {});
  }

  Future<void> _saveCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_employee_name', _name.text);
  }

  // ================= VALIDATION =================
  bool _validate() {
    bool ok = true;

    setState(() {
      _nameError = null;
      _emailError = null;
      _passwordError = null;
      _salaryError = null;
      _hourlyError = null;
    });

    if (_name.text.trim().isEmpty) {
      _nameError = "Name is required";
      ok = false;
    }

    if (!_email.text.contains("@")) {
      _emailError = "Valid email required";
      ok = false;
    }

    if (_password.text.length < 6) {
      _passwordError = "Min 6 characters";
      ok = false;
    }

    if (_salary.text.isEmpty) {
      _salaryError = "Salary required";
      ok = false;
    }

    if (_hourly.text.isEmpty) {
      _hourlyError = "Hourly rate required";
      ok = false;
    }

    return ok;
  }

  // ================= SAVE =================
  Future<void> _save() async {
    if (_loading) return;
    if (!_validate()) return;

    setState(() => _loading = true);

    try {
      final supabase = SupabaseService.client;
      final admin = supabase.auth.currentUser;

      if (admin == null) {
        throw Exception("Not authenticated");
      }

      final profile = await supabase
          .from('profiles')
          .select('company_id')
          .eq('id', admin.id)
          .single();

      final companyId = profile['company_id'];

      final res = await supabase.auth.signUp(
        email: _email.text.trim(),
        password: _password.text.trim(),
      );

      final user = res.user;

      if (user == null) {
        throw Exception("User creation failed (maybe email exists)");
      }

      await supabase.from('profiles').insert({
        'id': user.id,
        'email': _email.text.trim(),
        'role': 'employee',
        'company_id': companyId,
      });

      await supabase.from('employees').insert({
        'user_id': user.id,
        'name': _name.text.trim(),
        'position': _position.text.trim(),
        'company_id': companyId,
        'salary': double.tryParse(_salary.text) ?? 0,
        'hourly_rate': double.tryParse(_hourly.text) ?? 0,
        'work_hours': int.tryParse(_hoursPerDay.text) ?? 0,
        'vacation_days': int.tryParse(_vacation.text) ?? 0,
        'email': _email.text.trim(),
      });

      _clearFields();
      await _saveCache();

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppText.t("employee_created"))));

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) setState(() => _loading = false);
  }

  void _clearFields() {
    _name.clear();
    _position.clear();
    _email.clear();
    _password.clear();
    _salary.clear();
    _hourly.clear();
    _hoursPerDay.clear();
    _vacation.clear();

    _nameError = null;
    _emailError = null;
    _passwordError = null;
    _salaryError = null;
    _hourlyError = null;
  }

  // ================= UI FIELD =================
  Widget _field(
    TextEditingController c,
    String label,
    IconData icon, {
    bool number = false,
    String? error,
    bool obscure = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: obscure,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: label,
          prefixIcon: Icon(icon, color: Colors.white70),
          errorText: error,
          filled: true,
          fillColor: Colors.white.withOpacity(0.06),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A0033), Color(0xFF2A0287)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const SizedBox(height: 40),

                    Text(
                      AppText.t("add_employee"),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 25),

                    _field(_name, "Full Name", Icons.person, error: _nameError),
                    _field(_position, "Position", Icons.work),
                    _field(_email, "Email", Icons.email, error: _emailError),
                    _field(
                      _password,
                      "Password",
                      Icons.lock,
                      obscure: true,
                      error: _passwordError,
                    ),
                    _field(
                      _salary,
                      "Salary",
                      Icons.attach_money,
                      number: true,
                      error: _salaryError,
                    ),
                    _field(
                      _hourly,
                      "Hourly Rate",
                      Icons.money,
                      number: true,
                      error: _hourlyError,
                    ),
                    _field(
                      _hoursPerDay,
                      "Work Hours/Day",
                      Icons.timer,
                      number: true,
                    ),
                    _field(
                      _vacation,
                      "Vacation Days",
                      Icons.beach_access,
                      number: true,
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _save,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                          backgroundColor: const Color(0xFF6C63FF),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _loading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : Text(
                                AppText.t("add_employee"),
                                style: const TextStyle(color: Colors.white),
                              ),
                      ),
                    ),
                  ],
                ),
              ),

              Positioned(
                top: 10,
                left: 10,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
