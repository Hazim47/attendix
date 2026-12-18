import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/supabase_service.dart';
import 'employee_detail_sscreen.dart';
import 'package:attendix/features/language/app_language.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  List employees = [];
  List filtered = [];

  final search = TextEditingController();

  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _init();

    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) _silentRefresh();
    });

    AppText.langNotifier.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    search.dispose();
    super.dispose();
  }

  // ================= INIT =================
  Future<void> _init() async {
    await _loadCache();
    await _loadFromServer();
  }

  // ================= CACHE =================
  Future<void> _loadCache() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('employees_cache');

    if (cached == null || cached.isEmpty) return;

    try {
      final decoded = jsonDecode(cached);

      if (decoded is List) {
        setState(() {
          employees = decoded;
          filtered = decoded;
        });
      }
    } catch (_) {
      // تجاهل الكاش إذا خربان
    }
  }

  Future<void> _saveCache(List data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('employees_cache', jsonEncode(data));
  }

  // ================= SERVER =================
  Future<void> _loadFromServer() async {
    final client = SupabaseService.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    final profile = await client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (profile == null) return;

    final companyId = profile['company_id'];
    final today = DateTime.now().toIso8601String().split('T')[0];

    final emp = await client
        .from('employees')
        .select('*, profiles(avatar_url)')
        .eq('company_id', companyId);

    final attendance = await client
        .from('attendance')
        .select()
        .eq('company_id', companyId)
        .eq('date', today);

    for (var e in emp) {
      e['online'] = attendance.any(
        (a) => a['employee_id'] == e['id'] && a['check_out'] == null,
      );
    }

    if (!mounted) return;

    setState(() {
      employees = List.from(emp);
      filtered = List.from(emp);
    });

    _saveCache(emp);
  }

  // ================= SILENT REFRESH =================
  Future<void> _silentRefresh() async {
    await _loadFromServer();
  }

  // ================= SEARCH =================
  void onSearch(String value) {
    final query = value.trim().toLowerCase();

    setState(() {
      filtered = employees.where((e) {
        final name = (e['name'] ?? "").toString().toLowerCase();
        return name.contains(query);
      }).toList();
    });
  }

  // ================= UI =================
  Widget employeeCard(dynamic e) {
    final online = e['online'] == true;
    final imagePath = e['profiles']?['avatar_url'];

    String? imageUrl;

    if (imagePath != null && imagePath.toString().isNotEmpty) {
      imageUrl = imagePath.toString().startsWith('http')
          ? imagePath
          : SupabaseService.client.storage
                .from('avatars')
                .getPublicUrl(imagePath);
    }

    final name = (e['name'] ?? "?").toString();

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => EmployeeDetailsScreen(employee: e),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color.fromARGB(173, 29, 0, 122),
              Color.fromRGBO(42, 2, 135, 1),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundImage: imageUrl != null
                      ? NetworkImage(imageUrl)
                      : null,
                  child: imageUrl == null
                      ? Text(
                          name.isNotEmpty ? name[0] : "?",
                          style: const TextStyle(color: Colors.white),
                        )
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: online ? Colors.green : Colors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(width: 12),

            Column(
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
                  (e['position'] ?? "").toString(),
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),

            const Spacer(),

            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.white70,
            ),
          ],
        ),
      ),
    );
  }

  // ================= BUILD =================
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
          child: Column(
            children: [
              const SizedBox(height: 10),

              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: search,
                  onChanged: onSearch,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: AppText.t("search_employee"),
                    hintStyle: const TextStyle(color: Colors.white54),
                    prefixIcon: const Icon(Icons.search, color: Colors.white70),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.08),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              Expanded(
                child: ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) {
                    return employeeCard(filtered[i]);
                  },
                ),
              ),
            ],
          ),
        ),
      ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF6C63FF),
        child: const Icon(Icons.add),
        onPressed: () async {
          await Navigator.pushNamed(context, '/add-employee');
          _loadFromServer();
        },
      ),
    );
  }
}
