import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/supabase_service.dart';
import 'package:attendix/features/language/app_language.dart';

class EmployeeDetailsScreen extends StatefulWidget {
  final dynamic employee;

  const EmployeeDetailsScreen({super.key, required this.employee});

  @override
  State<EmployeeDetailsScreen> createState() => _EmployeeDetailsScreenState();
}

class _EmployeeDetailsScreenState extends State<EmployeeDetailsScreen> {
  final supabase = SupabaseService.client;

  late TextEditingController salaryCtrl;
  late TextEditingController hourlyCtrl;
  late TextEditingController hoursCtrl;
  late TextEditingController positionCtrl;

  Timer? _debounce;

  bool saving = false;
  String? imageUrl;

  @override
  void initState() {
    super.initState();

    final e = widget.employee;

    salaryCtrl = TextEditingController(text: "${e['salary'] ?? 0}");
    hourlyCtrl = TextEditingController(text: "${e['hourly_rate'] ?? 0}");
    hoursCtrl = TextEditingController(text: "${e['work_hours'] ?? 0}");
    positionCtrl = TextEditingController(text: e['position'] ?? "");

    salaryCtrl.addListener(_onChange);
    hourlyCtrl.addListener(_onChange);
    hoursCtrl.addListener(_onChange);
    positionCtrl.addListener(_onChange);

    loadCache();
    loadImageFast();

    AppText.langNotifier.addListener(() {
      if (mounted) setState(() {});
    });
  }

  void _onChange() {
    _debounce?.cancel();

    _debounce = Timer(const Duration(milliseconds: 700), () {
      saveChanges(silent: true);
      saveCache();
    });
  }

  String get cacheKey => "employee_${widget.employee['id']}";

  Future<void> saveCache() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString("${cacheKey}_salary", salaryCtrl.text);
    await prefs.setString("${cacheKey}_hourly", hourlyCtrl.text);
    await prefs.setString("${cacheKey}_hours", hoursCtrl.text);
    await prefs.setString("${cacheKey}_position", positionCtrl.text);
  }

  Future<void> loadCache() async {
    final prefs = await SharedPreferences.getInstance();

    salaryCtrl.text = prefs.getString("${cacheKey}_salary") ?? salaryCtrl.text;
    hourlyCtrl.text = prefs.getString("${cacheKey}_hourly") ?? hourlyCtrl.text;
    hoursCtrl.text = prefs.getString("${cacheKey}_hours") ?? hoursCtrl.text;
    positionCtrl.text =
        prefs.getString("${cacheKey}_position") ?? positionCtrl.text;

    if (mounted) setState(() {});
  }

  Future<void> loadImageFast() async {
    try {
      final profile = await supabase
          .from('profiles')
          .select('avatar_url')
          .eq('id', widget.employee['user_id'])
          .maybeSingle();

      final path = profile?['avatar_url'];

      if (!mounted) return;

      if (path != null && path.toString().isNotEmpty) {
        imageUrl = path.startsWith('http')
            ? path
            : supabase.storage.from('avatars').getPublicUrl(path);
      }

      setState(() {});
    } catch (_) {}
  }

  Future<void> saveChanges({bool silent = false}) async {
    try {
      if (!silent && mounted) {
        setState(() => saving = true);
      }

      await supabase
          .from('employees')
          .update({
            'salary': double.tryParse(salaryCtrl.text) ?? 0,
            'hourly_rate': double.tryParse(hourlyCtrl.text) ?? 0,
            'work_hours': int.tryParse(hoursCtrl.text) ?? 0,
            'position': positionCtrl.text,
          })
          .eq('id', widget.employee['id']);

      if (!silent && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(AppText.t("saved_success"))));
      }
    } catch (e) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("${AppText.t("error")}: $e")));
      }
    }

    if (mounted) {
      setState(() => saving = false);
    }
  }

  Future<void> deleteEmployee() async {
    final confirm = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        title: Text(
          AppText.t("delete_employee"),
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          AppText.t("delete_confirm"),
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppText.t("cancel")),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              AppText.t("delete"),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final id = widget.employee['id'];
      final userId = widget.employee['user_id'];

      await supabase.from('attendance').delete().eq('employee_id', id);
      await supabase.from('employees').delete().eq('id', id);
      await supabase.from('profiles').delete().eq('id', userId);

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppText.t("employee_deleted"))));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("${AppText.t("delete")} ${AppText.t("error")}: $e"),
          ),
        );
      }
    }
  }

  Widget field(String title, TextEditingController ctrl, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: ctrl,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: title,
          labelStyle: const TextStyle(color: Colors.white70),
          prefixIcon: Icon(icon, color: Colors.white70),
          filled: true,
          fillColor: Colors.white.withOpacity(0.07),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    salaryCtrl.dispose();
    hourlyCtrl.dispose();
    hoursCtrl.dispose();
    positionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.employee;

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0033), Color(0xFF2A0287)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.08),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: const Icon(
                                  Icons.arrow_back_ios_new,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: deleteEmployee,
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 25),

                        CircleAvatar(
                          radius: 48,
                          backgroundColor: Colors.white.withOpacity(0.10),
                          backgroundImage: imageUrl != null
                              ? NetworkImage(imageUrl!)
                              : null,
                          child: imageUrl == null
                              ? Text(
                                  e['name'][0],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 30,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),

                        const SizedBox(height: 14),

                        Text(
                          e['name'],
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 30),

                        field(
                          AppText.t("position"),
                          positionCtrl,
                          Icons.work_outline,
                        ),
                        field(
                          AppText.t("monthly_salary"),
                          salaryCtrl,
                          Icons.payments_outlined,
                        ),
                        field(
                          AppText.t("hourly_rate"),
                          hourlyCtrl,
                          Icons.attach_money,
                        ),
                        field(
                          AppText.t("work_hours_day"),
                          hoursCtrl,
                          Icons.timer_outlined,
                        ),

                        const SizedBox(height: 18),

                        Container(
                          width: double.infinity,
                          height: 56,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6C63FF), Color(0xFF9C27B0)],
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: saving ? null : () => saveChanges(),
                              child: Center(
                                child: saving
                                    ? const CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      )
                                    : Text(
                                        AppText.t("save_changes"),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
