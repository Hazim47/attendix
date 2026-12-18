import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:attendix/services/supabase_service.dart';

class EmployeeDashboardScreen extends StatefulWidget {
  const EmployeeDashboardScreen({super.key});

  @override
  State<EmployeeDashboardScreen> createState() =>
      _EmployeeDashboardScreenState();
}

class _EmployeeDashboardScreenState extends State<EmployeeDashboardScreen> {
  bool isCheckedIn = false;
  List records = [];

  @override
  void initState() {
    super.initState();
    loadFromCache(); // 🔥 فوري
    loadFromServer(); // 🔥 بالخلفية
  }

  // ================= CACHE =================
  Future<void> loadFromCache() async {
    final prefs = await SharedPreferences.getInstance();

    final list = prefs.getStringList('attendance_records') ?? [];

    setState(() {
      records = list.map((e) {
        final parts = e.split("|");
        return {"date": parts[0], "check_in": parts[1]};
      }).toList();
    });
  }

  Future<void> saveToCache() async {
    final prefs = await SharedPreferences.getInstance();

    List<String> list = records
        .map((e) => "${e['date']}|${e['check_in']}")
        .toList();

    await prefs.setStringList('attendance_records', list);
  }

  // ================= SERVER =================
  Future<void> loadFromServer() async {
    final user = SupabaseService.currentUser;

    final data = await SupabaseService.client
        .from('attendance')
        .select()
        .eq('employee_id', user!.id)
        .order('check_in', ascending: false);

    if (!mounted) return;

    setState(() {
      records = data;
    });

    saveToCache();
  }

  // ================= ACTION =================
  Future<void> checkIn() async {
    final user = SupabaseService.currentUser;

    await SupabaseService.client.from('attendance').insert({
      'employee_id': user!.id,
      'check_in': DateTime.now().toIso8601String(),
    });

    setState(() => isCheckedIn = true);

    loadFromServer(); // 🔥 تحديث بدون loading
  }

  Future<void> checkOut() async {
    await SupabaseService.client
        .from('attendance')
        .update({'check_out': DateTime.now().toIso8601String()})
        .eq('employee_id', SupabaseService.currentUser!.id)
        .isFilter('check_out', null);

    setState(() => isCheckedIn = false);

    loadFromServer();
  }

  // ================= FORMAT =================
  String formatTime(String? time) {
    if (time == null || time.isEmpty) return "--";

    try {
      final t = DateTime.parse(time).toLocal();
      return "${t.hour}:${t.minute.toString().padLeft(2, '0')}";
    } catch (e) {
      return "--"; // 🔥 يمنع الكراش
    }
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,

      child: Stack(
        children: [
          /// 🔥 الخلفية نفس البروفايل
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
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Attendance",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// ===== BUTTONS =====
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isCheckedIn ? null : checkIn,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: const Text("Check In"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isCheckedIn ? checkOut : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: const Text("Check Out"),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  /// ===== LIST =====
                  Expanded(
                    child: records.isEmpty
                        ? const Center(
                            child: Text(
                              "No records yet",
                              style: TextStyle(color: Colors.white70),
                            ),
                          )
                        : ListView.builder(
                            itemCount: records.length,
                            itemBuilder: (context, index) {
                              final rec = records[index];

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
                                          "📅 ${rec['date'] ?? ''}",
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          "🟢 ${formatTime(rec['check_in'])}",
                                          style: const TextStyle(
                                            color: Colors.white70,
                                          ),
                                        ),
                                      ],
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
}
