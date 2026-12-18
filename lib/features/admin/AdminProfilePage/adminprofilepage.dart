import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:attendix/features/auth/login/login_screen.dart';
import 'package:attendix/features/language/app_language.dart';
import 'package:attendix/services/location_service.dart';
import '../AdminProfilePage/admin_select_location.dart';

class AdminProfilePage extends StatefulWidget {
  final Function(int)? onTabChange;

  const AdminProfilePage({super.key, this.onTabChange});

  @override
  State<AdminProfilePage> createState() => _AdminProfilePageState();
}

class _AdminProfilePageState extends State<AdminProfilePage> {
  final supabase = Supabase.instance.client;
  double? lat;
  double? lng;
  int radius = 100;
  bool loading = false;
  bool saving = false;
  String currentLang = "EN";
  String email = "";
  String companyName = "";
  String companyCode = "";
  String avatarUrl = "";
  int employeesCount = 0;
  final emailController = TextEditingController();
  final companyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadCache();
    loadDataBackground();
    AppText.langNotifier.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    companyController.dispose();

    super.dispose();
  }
  // ضيف هاي الدالة داخل نفس الكلاس _AdminProfilePageState

  Future<void> pickWorkLocation() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final profile = await supabase
        .from('profiles')
        .select('company_id')
        .eq('id', user.id)
        .single();

    final companyId = profile['company_id'];

    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminSelectLocationPage()),
    );

    if (result == null) return;

    lat = result['lat'];
    lng = result['lng'];
    radius = result['radius'];

    await supabase
        .from('companies')
        .update({'lat': lat, 'lng': lng, 'radius': radius})
        .eq('id', companyId);

    if (!mounted) return;

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Location Saved Successfully")),
    );
  }

  Future<void> saveCompanyLocation(String companyId) async {
    final pos = await LocationService.getCurrentLocation();

    if (pos == null) return;

    await supabase
        .from('companies')
        .update({'lat': pos.latitude, 'lng': pos.longitude, 'radius': 100})
        .eq('id', companyId);
  }

  Future<void> loadCache() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      companyName = prefs.getString('company_name') ?? "";
      employeesCount = prefs.getInt('employees_count') ?? 0;
      companyController.text = companyName;
    });
  }

  Future<void> saveCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('company_name', companyName);
    await prefs.setInt('employees_count', employeesCount);
  }

  void changeLanguage(String lang) async {
    await AppText.changeLanguage(lang.toLowerCase());

    setState(() {
      currentLang = lang.toUpperCase();
    });
  }

  Future<void> loadDataBackground() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final profile = await supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();

      final company = await supabase
          .from('companies')
          .select()
          .eq('id', profile['company_id'])
          .single();

      final employees = await supabase
          .from('employees')
          .select()
          .eq('company_id', company['id']);

      if (!mounted) return;

      setState(() {
        email = profile['email'] ?? "";
        avatarUrl = profile['avatar_url'] ?? "";
        companyName = company['name'];
        companyCode = company['company_id'];
        employeesCount = employees.length;
        companyController.text = companyName;
      });

      saveCache();
    } catch (e) {}
    setState(() {
      emailController.text = email;
    });
  }

  void openEmployees() {
    widget.onTabChange?.call(1);
  }

  void openDashboard() {
    widget.onTabChange?.call(0);
  }

  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final file = File(picked.path);
    final user = supabase.auth.currentUser;
    if (user == null) return;
    final path = "avatars/${user!.id}.jpg";

    await supabase.storage
        .from('avatars')
        .upload(path, file, fileOptions: const FileOptions(upsert: true));

    final url =
        "${supabase.storage.from('avatars').getPublicUrl(path)}?t=${DateTime.now().millisecondsSinceEpoch}";

    await supabase
        .from('profiles')
        .update({'avatar_url': url})
        .eq('id', user.id);
    if (!mounted) return;
    setState(() => avatarUrl = url);
  }

  Future<void> save() async {
    setState(() => saving = true);

    final user = supabase.auth.currentUser;

    final profile = await supabase
        .from('profiles')
        .select()
        .eq('id', user!.id)
        .single();

    await supabase
        .from('companies')
        .update({'name': companyController.text})
        .eq('id', profile['company_id']);

    setState(() {
      saving = false;
      companyName = companyController.text;
    });

    saveCache();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(AppText.t("saved_success"))));
  }

  Future<void> logout() async {
    final confirm = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(AppText.t("logout_title")),
        content: Text(AppText.t("logout_msg")),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppText.t("cancel")),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppText.t("logout")),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    supabase.auth.signOut();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A0033), Color(0xFF2A0287)],
        ),
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // ================= TOP HEADER =================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color.fromARGB(173, 29, 0, 122),
                    Color.fromRGBO(42, 2, 135, 1),
                  ],
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(30),
                ),
              ),
              child: Column(
                children: [
                  /// LANGUAGE
                  Row(
                    children: [
                      const Spacer(),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          changeLanguage(value);
                        },
                        color: const Color(0xFF24124D),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: "EN",
                            child: Text(
                              AppText.t("english"),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          PopupMenuItem(
                            value: "AR",
                            child: Text(
                              AppText.t("arabic"),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            color: Colors.white.withOpacity(0.08),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.15),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.language,
                                color: Colors.white,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppText.lang.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.keyboard_arrow_down,
                                color: Colors.white70,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  /// COMPANY IMAGE
                  GestureDetector(
                    onTap: pickImage,
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.white,
                      backgroundImage: avatarUrl.isNotEmpty
                          ? NetworkImage(avatarUrl)
                          : null,
                      child: avatarUrl.isEmpty
                          ? const Icon(Icons.business, size: 40)
                          : null,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    companyName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: companyCode));
                    },
                    child: Text(
                      "ID: $companyCode",
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ),

            // ================= CARDS =================
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _card(
                    AppText.t("employees"),
                    "$employeesCount",
                    Icons.people,
                    openEmployees,
                  ),
                  const SizedBox(width: 10),
                  _card(
                    AppText.t("dashboard"),
                    AppText.t("view"),
                    Icons.bar_chart,
                    openDashboard,
                  ),
                ],
              ),
            ),

            // ================= FORM =================
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _input(AppText.t("company"), companyController),

                  const SizedBox(height: 10),

                  /// EMAIL
                  TextField(
                    enabled: false,
                    controller: emailController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: AppText.t("email"),
                      labelStyle: const TextStyle(color: Colors.white70),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  /// LOCATION BUTTON 🔥
                  GestureDetector(
                    onTap: pickWorkLocation,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.12),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: Colors.greenAccent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              lat == null
                                  ? "Choose Work Location"
                                  : "Location Saved (${radius}m)",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios,
                            color: Colors.white54,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// SAVE
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving ? null : save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6C63FF),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: saving
                          ? const CircularProgressIndicator()
                          : Text(
                              AppText.t("save_changes"),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// LOGOUT
                  GestureDetector(
                    onTap: logout,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.logout, color: Colors.red),
                          const SizedBox(width: 8),
                          Text(
                            AppText.t("logout"),
                            style: const TextStyle(color: Colors.red),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(String title, String value, IconData icon, Function() onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(title, style: const TextStyle(color: Colors.white70)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _input(String label, TextEditingController c) {
    return TextField(
      controller: c,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
      ),
    );
  }
}
