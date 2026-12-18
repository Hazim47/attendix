import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:attendix/features/language/app_language.dart';

class InfoPage extends StatefulWidget {
  const InfoPage({super.key});

  @override
  State<InfoPage> createState() => _InfoPageState();
}

class _InfoPageState extends State<InfoPage> {
  final supabase = Supabase.instance.client;

  bool isLoading = true;

  List<Map<String, dynamic>> attendance = [];

  double totalHours = 0;
  double totalEarnings = 0;
  double hourlyRate = 0;

  static const cacheKey = "info_cache";

  @override
  void initState() {
    super.initState();
    loadFromCache();
    initRealtime();
    listenNotifications();
  }

  // ================= CACHE LOAD =================
  Future<void> loadFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(cacheKey);

    if (data == null) return;

    final decoded = jsonDecode(data);

    setState(() {
      attendance = List<Map<String, dynamic>>.from(decoded['attendance'] ?? []);
      totalHours = (decoded['hours'] ?? 0).toDouble();
      totalEarnings = (decoded['earnings'] ?? 0).toDouble();
      isLoading = false;
    });
  }

  // ================= CACHE SAVE =================
  Future<void> saveToCache() async {
    final prefs = await SharedPreferences.getInstance();

    final data = {
      "attendance": attendance,
      "hours": totalHours,
      "earnings": totalEarnings,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
  }

  // ================= NOTIFICATIONS =================
  void listenNotifications() {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .listen((data) {
          final unread = data.where((n) => n['read'] == false).toList();

          if (unread.isNotEmpty && mounted) {
            final notif = unread.first;

            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: Text(notif['title'] ?? ""),
                content: Text(notif['message'] ?? ""),
                actions: [
                  TextButton(
                    onPressed: () async {
                      await supabase
                          .from('notifications')
                          .update({'read': true})
                          .eq('id', notif['id']);

                      Navigator.pop(context);
                    },
                    child: const Text("OK"),
                  ),
                ],
              ),
            );
          }
        });
  }

  // ================= REALTIME =================
  Future<void> initRealtime() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final employee = await supabase
        .from('employees')
        .select()
        .eq('user_id', user.id)
        .single();

    hourlyRate = (employee['hourly_rate'] ?? 0).toDouble();

    supabase
        .from('attendance')
        .stream(primaryKey: ['id'])
        .eq('employee_id', employee['id'])
        .listen((data) {
          attendance = List<Map<String, dynamic>>.from(
            data.where((e) => e['paid'] == false),
          );

          calculateTotals();

          if (mounted) {
            setState(() => isLoading = false);
          }

          saveToCache();
        });
  }

  // ================= CALC =================
  void calculateTotals() {
    totalHours = 0;

    for (var item in attendance) {
      totalHours += getHours(item);
    }

    totalEarnings = totalHours * hourlyRate;
  }

  double getHours(Map item) {
    if (item['check_in'] == null) return 0;

    final inTime = DateTime.tryParse(item['check_in'])?.toUtc();
    if (inTime == null) return 0;

    final outRaw = item['check_out'];

    final outTime = (outRaw != null && outRaw.toString().isNotEmpty)
        ? DateTime.tryParse(outRaw)?.toUtc()
        : DateTime.now().toUtc();

    if (outTime == null) return 0;

    return outTime.difference(inTime).inMinutes / 60;
  }

  // ================= FORMAT =================
  String formatTime(String? time) {
    if (time == null) return AppText.t("working");
    final dt = DateTime.parse(time).toLocal();
    return DateFormat('hh:mm a').format(dt);
  }

  String formatDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  String getDayName(DateTime d) {
    final days = AppText.lang == "ar"
        ? ["أحد", "اثنين", "ثلاثاء", "أربعاء", "خميس", "جمعة", "سبت"]
        : ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
    return days[d.weekday % 7];
  }

  // ================= UI =================
  Widget statCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color.fromARGB(173, 29, 0, 122),
              Color.fromRGBO(42, 2, 135, 1),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget attendanceItem(Map item) {
    final date = DateTime.parse(item['check_in']);

    final hours = getHours(item);
    final earnings = hours * hourlyRate;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(getDayName(date)), Text(formatDate(date))],
          ),
          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("🟢 ${formatTime(item['check_in'])}"),
              Text("🔴 ${formatTime(item['check_out'])}"),
            ],
          ),

          const Divider(),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("${hours.toStringAsFixed(2)} ${AppText.t("hours")}"),
              Text(
                "${earnings.toStringAsFixed(2)} JD",
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          if (item['check_out'] == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text("working", style: TextStyle(color: Colors.orange)),
            ),
        ],
      ),
    );
  }

  // ================= BUILD =================
  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.fromARGB(179, 51, 7, 194),
            Color.fromARGB(179, 51, 7, 194),
          ],
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),

          Row(
            children: [
              statCard(
                AppText.t("hours"),
                totalHours.toStringAsFixed(1),
                Icons.access_time,
              ),
              statCard(
                AppText.t("earnings"),
                "${totalEarnings.toStringAsFixed(2)} JD",
                Icons.attach_money,
              ),
            ],
          ),

          const SizedBox(height: 10),

          Expanded(
            child: ListView.builder(
              itemCount: attendance.length,
              itemBuilder: (_, i) => attendanceItem(attendance[i]),
            ),
          ),
        ],
      ),
    );
  }
}
