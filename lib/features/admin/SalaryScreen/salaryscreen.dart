import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/supabase_service.dart';
import 'package:attendix/features/language/app_language.dart';

class SalaryScreen extends StatefulWidget {
  const SalaryScreen({super.key});

  @override
  State<SalaryScreen> createState() => _SalaryScreenState();
}

class _SalaryScreenState extends State<SalaryScreen> {
  final supabase = SupabaseService.client;

  List employees = [];
  Map<String, double> salaries = {};

  bool loading = true;

  static const cacheKey = 'salary_cache_v1';

  @override
  void initState() {
    super.initState();
    loadCache();
    initRealtime();

    AppText.langNotifier.addListener(_onLangChange);
  }

  void _onLangChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AppText.langNotifier.removeListener(_onLangChange);
    super.dispose();
  }

  // ================= CACHE =================
  Future<void> loadCache() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(cacheKey);

    if (cached != null) {
      try {
        final decoded = jsonDecode(cached);

        if (!mounted) return;

        setState(() {
          employees = decoded['employees'] ?? [];
          salaries = Map<String, double>.from(
            (decoded['salaries'] ?? {}).map(
              (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
            ),
          );
          loading = false;
        });
      } catch (_) {}
    }

    await loadFromServer();
  }

  Future<void> saveCache() async {
    final prefs = await SharedPreferences.getInstance();

    final data = {"employees": employees, "salaries": salaries};

    await prefs.setString(cacheKey, jsonEncode(data));
  }

  // ================= REALTIME =================
  void initRealtime() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final profile = await supabase
          .from('profiles')
          .select('company_id')
          .eq('id', user.id)
          .single();

      final companyId = profile['company_id'];

      supabase
          .from('attendance')
          .stream(primaryKey: ['id'])
          .eq('company_id', companyId)
          .listen((event) {
            if (!mounted) return;
            calculate(event, companyId);
          });
    } catch (_) {}
  }

  // ================= LOAD =================
  Future<void> loadFromServer() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final profile = await supabase
          .from('profiles')
          .select('company_id')
          .eq('id', user.id)
          .single();

      final companyId = profile['company_id'];

      final emps = await supabase
          .from('employees')
          .select('id, name, position, hourly_rate, profiles(avatar_url)')
          .eq('company_id', companyId);

      final attendance = await supabase
          .from('attendance')
          .select()
          .eq('company_id', companyId);

      calculate(attendance, companyId, employeesData: emps);
    } catch (_) {}
  }

  // ================= CALCULATE =================
  void calculate(List data, String companyId, {List? employeesData}) async {
    try {
      Map<String, double> temp = {};

      final emps =
          employeesData ??
          await supabase
              .from('employees')
              .select('id, name, position, hourly_rate, profiles(avatar_url)')
              .eq('company_id', companyId);

      final Map<String, dynamic> map = {
        for (var e in emps) e['id'].toString(): e,
      };

      for (var row in data) {
        if (row['paid'] == true) continue;

        final empId = row['employee_id'].toString();
        final emp = map[empId];

        if (emp == null || row['check_in'] == null) continue;

        final rate = (emp['hourly_rate'] ?? 0).toDouble();

        final inTime = DateTime.parse(row['check_in']).toUtc();

        final outTime = row['check_out'] != null
            ? DateTime.parse(row['check_out']).toUtc()
            : DateTime.now().toUtc();

        final hours = outTime.difference(inTime).inMinutes / 60.0;

        temp[empId] = (temp[empId] ?? 0) + (hours * rate);
      }

      if (!mounted) return;

      setState(() {
        employees = emps;
        salaries = temp;
        loading = false;
      });

      await saveCache();
    } catch (_) {}
  }

  // ================= RESET =================
  Future<void> resetEmployee(String id) async {
    try {
      await supabase
          .from('attendance')
          .update({'paid': true, 'paid_at': DateTime.now().toIso8601String()})
          .eq('employee_id', id)
          .eq('paid', false);

      await loadFromServer();
    } catch (_) {}
  }

  void changeLanguage(String lang) async {
    await AppText.changeLanguage(lang.toLowerCase());
    if (mounted) setState(() {});
  }

  // ================= CARD =================
  Widget buildCard(dynamic emp) {
    final id = emp['id'].toString();
    final name = emp['name'];
    final position = emp['position'];
    final avatar = emp['profiles']?['avatar_url'];

    final amount = salaries[id] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundImage: avatar != null ? NetworkImage(avatar) : null,
                child: avatar == null ? const Icon(Icons.person) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      position ?? "",
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Text(
                "${amount.toStringAsFixed(2)} JD",
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: amount <= 0 ? null : () => resetEmployee(id),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurpleAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(AppText.t("pay_reset")),
            ),
          ),
        ],
      ),
    );
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A0033), Color(0xFF2A0287)],
        ),
      ),
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ListView.builder(
                  itemCount: employees.length,
                  itemBuilder: (context, i) => buildCard(employees[i]),
                ),
              ),
            ),
    );
  }
}
