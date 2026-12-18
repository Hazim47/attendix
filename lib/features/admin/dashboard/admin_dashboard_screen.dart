import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/supabase_service.dart';
import 'package:attendix/features/language/app_language.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final client = SupabaseService.client;

  String companyName = "";
  int online = 0;
  int total = 0;
  List employees = [];

  late final VoidCallback langListener;

  @override
  void initState() {
    super.initState();

    loadFromCache();
    loadFromServer();

    langListener = () {
      if (mounted) setState(() {});
    };

    AppText.langNotifier.addListener(langListener);
  }

  @override
  void dispose() {
    AppText.langNotifier.removeListener(langListener);
    super.dispose();
  }

  void changeLanguage(String lang) async {
    await AppText.changeLanguage(lang.toLowerCase());
    setState(() {});
  }

  Future<void> loadFromCache() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      companyName = prefs.getString('admin_company') ?? "";
      online = prefs.getInt('admin_online') ?? 0;
      total = prefs.getInt('admin_total') ?? 0;

      final list = prefs.getStringList('admin_employees') ?? [];

      employees = list.map((e) {
        final parts = e.split("|");

        return {
          "name": parts.isNotEmpty ? parts[0] : "Unknown",
          "check_in": parts.length > 1 ? parts[1] : "",
          "check_out": parts.length > 2 ? parts[2] : "",
        };
      }).toList();
    });
  }

  Future<void> saveToCache() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('admin_company', companyName);
    await prefs.setInt('admin_online', online);
    await prefs.setInt('admin_total', total);

    List<String> list = employees
        .map((e) => "${e['name']}|${e['check_in']}|${e['check_out']}")
        .toList();

    await prefs.setStringList('admin_employees', list);
  }

  Future<void> loadFromServer() async {
    final user = client.auth.currentUser;
    if (user == null) return;

    final profile = await client
        .from('profiles')
        .select('company_id')
        .eq('id', user.id)
        .single();

    final companyId = profile['company_id'];

    final company = await client
        .from('companies')
        .select('name')
        .eq('id', companyId)
        .single();

    final emps = await client
        .from('employees')
        .select()
        .eq('company_id', companyId);

    final attendance = await client
        .from('attendance')
        .select()
        .eq('company_id', companyId)
        .order('check_in', ascending: false);

    // 🔥 تحسين الأداء (بدل where داخل loop)
    final grouped = <String, List>{};

    for (var a in attendance) {
      grouped.putIfAbsent(a['employee_id'], () => []);
      grouped[a['employee_id']]!.add(a);
    }

    List temp = [];

    for (var emp in emps) {
      final empRecords = grouped[emp['id']] ?? [];

      if (empRecords.isEmpty) continue;

      final last = empRecords.first;

      if (last['check_out'] == null) {
        temp.add({
          "name": emp['name'] ?? "Unknown",
          "check_in": last['check_in'] ?? "",
          "check_out": last['check_out'],
        });
      }
    }

    if (!mounted) return;

    setState(() {
      companyName = company['name'] ?? "";
      total = emps.length;
      online = temp.length;
      employees = temp;
    });

    saveToCache();
  }

  String formatTime(String? time) {
    if (time == null || time.isEmpty) return "--";

    try {
      final t = DateTime.tryParse(time)?.toLocal();
      if (t == null) return "--";

      return "${t.hour}:${t.minute.toString().padLeft(2, '0')}";
    } catch (e) {
      return "--";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      child: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1A0033), Color(0xFF2A0287)],
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      companyName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      _box(AppText.t("online"), online, Colors.green),
                      _box(AppText.t("total"), total, Colors.deepPurpleAccent),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "🔥 ${AppText.t("employees_online")}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Expanded(
                    child: employees.isEmpty
                        ? Center(
                            child: Text(
                              AppText.t("no_one_online"),
                              style: const TextStyle(color: Colors.white70),
                            ),
                          )
                        : ListView.builder(
                            itemCount: employees.length,
                            itemBuilder: (context, i) {
                              final emp = employees[i];

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(25),
                                  color: Colors.white.withOpacity(0.05),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.1),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          emp['name'] ?? "Unknown",
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          "🟢 ${AppText.t("in")}: ${formatTime(emp['check_in'])}",
                                          style: const TextStyle(
                                            color: Colors.white70,
                                          ),
                                        ),
                                        Text(
                                          "🔴 ${AppText.t("out")}: ${formatTime(emp['check_out'])}",
                                          style: const TextStyle(
                                            color: Colors.white70,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const CircleAvatar(
                                      radius: 6,
                                      backgroundColor: Colors.green,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _box(String title, int value, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          color: Colors.white.withOpacity(0.05),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Text(title, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 10),
            Text(
              "$value",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
