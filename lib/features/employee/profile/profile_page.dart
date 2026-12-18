import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'package:attendix/features/auth/login/login_screen.dart';
import 'package:attendix/features/language/app_language.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final supabase = Supabase.instance.client;

  bool isSaving = false;

  String name = "";
  String email = "";
  String position = "";
  String avatarUrl = "";
  String currentLang = "EN";
  final nameController = TextEditingController();
  final positionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadFromCache(); // 🔥 فوري
    loadFromServer();
    // 🔥 بالخلفية
  }

  // ================= CACHE =================
  Future<void> loadFromCache() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      name = prefs.getString('name') ?? "";
      email = prefs.getString('email') ?? "";
      position = prefs.getString('position') ?? "";
      avatarUrl = prefs.getString('avatar') ?? "";

      nameController.text = name;
      positionController.text = position;
    });
  }

  void changeLanguage(String lang) async {
    await AppText.changeLanguage(lang.toLowerCase());

    setState(() {
      currentLang = lang.toUpperCase();
    });
  }

  Future<void> saveToCache() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('name', name);
    await prefs.setString('email', email);
    await prefs.setString('position', position);
    await prefs.setString('avatar', avatarUrl);
  }

  // ================= LOGOUT =================
  Future<void> logout() async {
    final confirm = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(AppText.t("logout")),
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

    await supabase.auth.signOut();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // ================= SERVER =================
  Future<void> loadFromServer() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final profileRes = await supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      final employeeRes = await supabase
          .from('employees')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        email = profileRes?['email'] ?? "";
        avatarUrl = profileRes?['avatar_url'] ?? "";
        name = employeeRes?['name'] ?? "";
        position = employeeRes?['position'] ?? "";

        nameController.text = name;
        positionController.text = position;
      });

      saveToCache();
    } catch (e) {
      debugPrint("loadFromServer error: $e");
    }
  }

  // ================= IMAGE =================
  Future<void> pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );

      if (picked == null) return;

      final file = File(picked.path);
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final path = "avatars/${user.id}.jpg";

      await supabase.storage
          .from('avatars')
          .upload(path, file, fileOptions: const FileOptions(upsert: true));

      final url = supabase.storage.from('avatars').getPublicUrl(path);

      await supabase
          .from('profiles')
          .update({'avatar_url': url})
          .eq('id', user.id);

      if (!mounted) return;

      setState(() => avatarUrl = url);
      saveToCache();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Image upload failed")));
    }
  }

  // ================= SAVE =================
  Future<void> saveProfile() async {
    setState(() => isSaving = true);

    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      await supabase
          .from('employees')
          .update({
            'name': nameController.text,
            'position': positionController.text,
          })
          .eq('user_id', user.id);

      if (!mounted) return;

      setState(() {
        isSaving = false;
        name = nameController.text;
        position = positionController.text;
      });

      saveToCache();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppText.t("saved_success"))));
    } catch (e) {
      if (!mounted) return;

      setState(() => isSaving = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Save failed")));
    }
  }

  // ================= UI =================
  Widget field(String label, TextEditingController c, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: c,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: Colors.white70),
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          filled: true,
          fillColor: Colors.white.withOpacity(0.06),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      child: Stack(
        children: [
          /// 🔥 الخلفية
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1A0033), Color(0xFF2A0287)],
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
              child: Column(
                children: [
                  /// 🔥 TOP BAR LANGUAGE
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
                        offset: const Offset(0, 55),
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: "EN",
                            child: Text(
                              AppText.t("english"),
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                          PopupMenuItem(
                            value: "AR",
                            child: Text(
                              AppText.t("arabic"),
                              style: TextStyle(color: Colors.white),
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
                                currentLang,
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

                  const SizedBox(height: 15),

                  /// 🔥 AVATAR
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 65,
                        backgroundImage: avatarUrl.isNotEmpty
                            ? NetworkImage(avatarUrl)
                            : null,
                        backgroundColor: Colors.white24,
                        child: avatarUrl.isEmpty
                            ? const Icon(
                                Icons.person,
                                size: 60,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      GestureDetector(
                        onTap: pickImage,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withOpacity(0.6),
                          ),
                          child: const Icon(
                            Icons.edit,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  Text(
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  Text(position, style: const TextStyle(color: Colors.white70)),

                  const SizedBox(height: 25),

                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      color: Colors.white.withOpacity(0.05),
                    ),
                    child: Column(
                      children: [
                        field(AppText.t("name"), nameController, Icons.person),
                        field(
                          AppText.t("position"),
                          positionController,
                          Icons.work,
                        ),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            email,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),

                        const SizedBox(height: 20),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: isSaving ? null : saveProfile,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurpleAccent,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: isSaving
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : Text(
                                    AppText.t("save_changes"),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 20),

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
                                Icon(Icons.logout, color: Colors.red),
                                SizedBox(width: 8),
                                Text(
                                  AppText.t("logout"),
                                  style: TextStyle(color: Colors.red),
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
          ),
        ],
      ),
    );
  }
}
