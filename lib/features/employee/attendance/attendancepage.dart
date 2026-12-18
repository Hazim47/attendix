import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  final supabase = Supabase.instance.client;

  List attendanceList = [];
  List filteredList = [];

  bool isLoading = true;

  DateTime? startDate;
  DateTime? endDate;

  double totalHours = 0;

  @override
  void initState() {
    super.initState();
    loadAttendance();
  }

  /// 📥 تحميل البيانات
  Future<void> loadAttendance() async {
    try {
      final user = supabase.auth.currentUser;

      // 🔴 حماية من null crash
      if (user == null) {
        setState(() => isLoading = false);
        return;
      }

      final employee = await supabase
          .from('employees')
          .select('id')
          .eq('user_id', user.id)
          .maybeSingle();

      if (employee == null) {
        setState(() => isLoading = false);
        return;
      }

      final data = await supabase
          .from('attendance')
          .select()
          .eq('employee_id', employee['id'])
          .order('date', ascending: false);

      attendanceList = List.from(data);
      filteredList = List.from(data);

      calculateTotal();

      if (mounted) {
        setState(() => isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to load attendance")),
        );
      }
    }
  }

  /// 🧮 حساب مجموع الساعات
  void calculateTotal() {
    totalHours = 0;

    for (var item in filteredList) {
      final value = item['hours_worked'];

      if (value != null) {
        totalHours += double.tryParse(value.toString()) ?? 0;
      }
    }
  }

  /// 📅 فلترة
  void applyFilter() {
    if (startDate == null || endDate == null) return;

    filteredList = attendanceList.where((item) {
      try {
        DateTime date = DateTime.parse(item['date']);

        return date.isAfter(startDate!.subtract(const Duration(days: 1))) &&
            date.isBefore(endDate!.add(const Duration(days: 1)));
      } catch (_) {
        return false;
      }
    }).toList();

    calculateTotal();

    setState(() {});
  }

  /// ⏱️ وقت
  String formatTime(String? time) {
    if (time == null) return "--";

    try {
      final dt = DateTime.parse(time);
      return "${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
    } catch (_) {
      return "--";
    }
  }

  /// 📅 تاريخ
  String formatDate(String date) {
    try {
      final dt = DateTime.parse(date);
      return "${dt.year}-${dt.month}-${dt.day}";
    } catch (_) {
      return date;
    }
  }

  /// 🎨 لون الكارد
  Color getCardColor(Map item) {
    return item['check_out'] == null
        ? Colors.orange.shade100
        : Colors.green.shade100;
  }

  /// 📊 رسم بياني
  Widget buildChart() {
    if (filteredList.isEmpty) {
      return const SizedBox(height: 150, child: Center(child: Text("No data")));
    }

    return SizedBox(
      height: 150,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: filteredList.length,
        itemBuilder: (context, index) {
          double hours =
              double.tryParse(
                filteredList[index]['hours_worked']?.toString() ?? "0",
              ) ??
              0;

          return Container(
            width: 40,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  height: (hours * 8).clamp(5.0, 120.0),
                  width: 20,
                  color: Colors.blue,
                ),
                const SizedBox(height: 5),
                Text(
                  (() {
                    try {
                      return DateTime.parse(
                        filteredList[index]['date'],
                      ).day.toString();
                    } catch (_) {
                      return "--";
                    }
                  })(),
                  style: const TextStyle(fontSize: 10),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// 🎯 عنصر
  Widget buildItem(Map item) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: getCardColor(item),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("📅 ${formatDate(item['date'])}"),

          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                children: [
                  const Text("دخول"),
                  Text(formatTime(item['check_in'])),
                ],
              ),
              Column(
                children: [
                  const Text("خروج"),
                  Text(formatTime(item['check_out'])),
                ],
              ),
              Column(
                children: [
                  const Text("ساعات"),
                  Text(
                    item['hours_worked'] != null
                        ? (double.tryParse(item['hours_worked'].toString()) ??
                                  0)
                              .toStringAsFixed(2)
                        : "--",
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 📅 اختيار تاريخ
  Future<void> pickDate(bool isStart) async {
    try {
      DateTime? picked = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime(2023),
        lastDate: DateTime(2100),
      );

      if (picked != null) {
        setState(() {
          if (isStart) {
            startDate = picked;
          } else {
            endDate = picked;
          }
        });
      }
    } catch (_) {}
  }

  /// 🖥️ UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("سجل الدوام"), centerTitle: true),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    "⏱ مجموع الساعات: ${totalHours.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    ElevatedButton(
                      onPressed: () => pickDate(true),
                      child: Text(
                        startDate == null
                            ? "من تاريخ"
                            : startDate.toString().substring(0, 10),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => pickDate(false),
                      child: Text(
                        endDate == null
                            ? "إلى تاريخ"
                            : endDate.toString().substring(0, 10),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: applyFilter,
                      child: const Text("فلترة"),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                buildChart(),

                const SizedBox(height: 10),

                Expanded(
                  child: filteredList.isEmpty
                      ? const Center(child: Text("No attendance data"))
                      : ListView.builder(
                          itemCount: filteredList.length,
                          itemBuilder: (context, index) {
                            return buildItem(filteredList[index]);
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
