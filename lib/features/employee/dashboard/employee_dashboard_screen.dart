import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:attendix/features/employee/info/infopage.dart';
import 'package:attendix/features/employee/profile/profile_page.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import '../dashboard/employee_navbar.dart';
import 'package:geolocator/geolocator.dart';

class EmployeeHomePage extends StatefulWidget {
  const EmployeeHomePage({super.key});

  @override
  State<EmployeeHomePage> createState() => _EmployeeHomePageState();
}

class _EmployeeHomePageState extends State<EmployeeHomePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final supabase = Supabase.instance.client;

  final ValueNotifier<bool> isCheckedIn = ValueNotifier(false);
  final ValueNotifier<bool> isLoading = ValueNotifier(false);
  final ValueNotifier<Duration> workedDuration = ValueNotifier(Duration.zero);
  final ValueNotifier<String> companyName = ValueNotifier("Loading...");

  DateTime? checkInTime;
  Timer? timer;
  int currentIndex = 0;

  late AnimationController pulseController;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
      lowerBound: 0.9,
      upperBound: 1.1,
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      loadCompanyFromCache(); // 🔥 كاش أول
      restoreSession();
      startTimer();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    pulseController.dispose();
    isCheckedIn.dispose();
    isLoading.dispose();
    workedDuration.dispose();
    companyName.dispose();
    super.dispose();
  }

  // ================= CACHE =================
  Future<void> loadCompanyFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('company_name');

    if (name != null) {
      companyName.value = name;
    }
  }

  Future<void> saveCompanyToCache(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('company_name', name);
  }

  Future<Position?> getLocationSafe() async {
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }

    if (permission == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition();
  }

  // ================= TIMER =================
  void startTimer() {
    timer?.cancel();

    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isCheckedIn.value || checkInTime == null) return;

      workedDuration.value = DateTime.now().toUtc().difference(checkInTime!);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      restoreSession();
      startTimer();
    } else if (state == AppLifecycleState.paused) {
      timer?.cancel();
    }
  }

  // ================= RESTORE =================
  Future<void> restoreSession() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final employee = await supabase
        .from('employees')
        .select('id, company_id, companies(name)')
        .eq('user_id', user.id)
        .single();

    // 🔥 اسم الشركة
    final company = employee['companies']['name'];
    companyName.value = company;
    saveCompanyToCache(company);

    final record = await supabase
        .from('attendance')
        .select()
        .eq('employee_id', employee['id'])
        .isFilter('check_out', null)
        .maybeSingle();

    if (record != null) {
      final time = DateTime.parse(record['check_in']).toUtc();

      isCheckedIn.value = true;
      checkInTime = time;
      workedDuration.value = DateTime.now().toUtc().difference(time);
    } else {
      isCheckedIn.value = false;
      checkInTime = null;
      workedDuration.value = Duration.zero;
    }
  }

  // ================= FORMAT =================
  String formatDuration(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return "${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}";
  }

  // ================= ACTION =================
  Future<void> handleAttendance() async {
    isLoading.value = true;

    try {
      final user = supabase.auth.currentUser;
      if (user == null) {
        isLoading.value = false;
        return;
      }

      final employee = await supabase
          .from('employees')
          .select('id, company_id')
          .eq('user_id', user.id)
          .single();

      final company = await supabase
          .from('companies')
          .select('lat,lng,radius')
          .eq('id', employee['company_id'])
          .single();

      final pos = await getLocationSafe();
      if (pos == null) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Location permission denied")),
        );

        isLoading.value = false;
        return;
      }

      final lat = (company['lat'] as num).toDouble();
      final lng = (company['lng'] as num).toDouble();
      final radius = (company['radius'] as num).toDouble();

      double distance = Geolocator.distanceBetween(
        pos.latitude,
        pos.longitude,
        lat,
        lng,
      );

      if (distance > radius) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("You are outside work location")),
        );

        isLoading.value = false;
        return;
      }

      // ================= CHECK IN =================
      if (!isCheckedIn.value) {
        final now = DateTime.now().toUtc();

        await supabase.from('attendance').insert({
          'employee_id': employee['id'],
          'company_id': employee['company_id'],
          'check_in': now.toIso8601String(),
        });

        checkInTime = now;
        isCheckedIn.value = true;
      }
      // ================= CHECK OUT =================
      else {
        final now = DateTime.now().toUtc();

        if (checkInTime == null) {
          isLoading.value = false;
          return;
        }

        await supabase
            .from('attendance')
            .update({
              'check_out': now.toIso8601String(),
              'hours_worked': now.difference(checkInTime!).inMinutes / 60.0,
            })
            .eq('employee_id', employee['id'])
            .isFilter('check_out', null);

        isCheckedIn.value = false;
        checkInTime = null;
        workedDuration.value = Duration.zero;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Error")));
      }
    } finally {
      isLoading.value = false;
    }
  }

  // ================= UI =================
  Widget buildMainUI() {
    return Center(
      // 👈 خلي المحتوى بالنص
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          /// ⏱️ العداد
          ValueListenableBuilder<Duration>(
            valueListenable: workedDuration,
            builder: (context, d, _) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  color: Colors.white.withOpacity(0.08),
                  border: Border.all(color: Colors.white.withOpacity(0.15)),
                ),
                child: Text(
                  formatDuration(d),
                  style: const TextStyle(
                    fontSize: 40,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 50),

          /// زر البصمة
          ValueListenableBuilder2<bool, bool>(
            first: isCheckedIn,
            second: isLoading,
            builder: (context, checked, loading, _) {
              return ScaleTransition(
                scale: pulseController,
                child: GestureDetector(
                  onTap: loading ? null : handleAttendance,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 230,
                    height: 230,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: checked
                            ? [Colors.red, Colors.deepOrange]
                            : [Colors.green, Colors.teal],
                      ),
                    ),
                    child: const Icon(
                      Icons.fingerprint,
                      size: 85,
                      color: Colors.white,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget getPage() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 0.95, end: 1.0).animate(animation),
            child: child,
          ),
        );
      },
      child: Container(
        key: ValueKey(currentIndex),
        child: currentIndex == 0
            ? buildMainUI()
            : currentIndex == 1
            ? const InfoPage()
            : const ProfilePage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          /// الخلفية + الصفحات
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color.fromARGB(173, 29, 0, 122),
                    Color.fromRGBO(42, 2, 135, 1),
                  ],
                ),
              ),
              child: SafeArea(child: SizedBox.expand(child: getPage())),
            ),
          ),

          /// 🔥 اسم الشركة (TOP LEFT حقيقي)
          if (currentIndex == 0)
            Positioned(
              top: 40,
              left: 16,
              child: ValueListenableBuilder<String>(
                valueListenable: companyName,
                builder: (context, name, _) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: Colors.white.withOpacity(0.08),
                      border: Border.all(color: Colors.white.withOpacity(0.12)),
                    ),
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  );
                },
              ),
            ),

          /// Navbar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: EmployeeNavBar(
              currentIndex: currentIndex,
              onTap: (i) => setState(() => currentIndex = i),
            ),
          ),
        ],
      ),
    );
  }
}

/// 🔥 helper (حل مشكلة ValueListenableBuilder2)
class ValueListenableBuilder2<A, B> extends StatelessWidget {
  final ValueNotifier<A> first;
  final ValueNotifier<B> second;
  final Widget Function(BuildContext, A, B, Widget?) builder;

  const ValueListenableBuilder2({
    super.key,
    required this.first,
    required this.second,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<A>(
      valueListenable: first,
      builder: (context, a, _) {
        return ValueListenableBuilder<B>(
          valueListenable: second,
          builder: (context, b, _) {
            return builder(context, a, b, null);
          },
        );
      },
    );
  }
}
