import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../services/auth_service.dart';
import 'package:attendix/features/language/app_language.dart';

class RegisterAdminScreen extends StatefulWidget {
  const RegisterAdminScreen({super.key});

  @override
  State<RegisterAdminScreen> createState() => _RegisterAdminScreenState();
}

class _RegisterAdminScreenState extends State<RegisterAdminScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final companyName = TextEditingController();
  final companyCode = TextEditingController();

  final auth = AuthService();

  final ValueNotifier<bool> isLoading = ValueNotifier(false);
  final ValueNotifier<File?> image = ValueNotifier(null);

  final picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    AppText.langNotifier.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    companyName.dispose();
    companyCode.dispose();
    isLoading.dispose();
    image.dispose();
    super.dispose();
  }

  Future pickImage() async {
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (picked != null) {
      image.value = File(picked.path);
    }
  }

  Future<void> register() async {
    if (image.value == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppText.t("select_company_image"))),
      );
      return;
    }

    isLoading.value = true;

    try {
      await auth.registerAdmin(
        email: email.text.trim(),
        password: password.text.trim(),
        companyName: companyName.text.trim(),
        companyCode: companyCode.text.trim(),
        image: image.value!,
      );

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppText.t("something_went_wrong"))),
      );
    }

    isLoading.value = false;
  }

  InputDecoration fieldStyle(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: Colors.deepPurple),
      filled: true,
      fillColor: Colors.white.withOpacity(0.9),
      contentPadding: const EdgeInsets.symmetric(vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.fromARGB(173, 29, 0, 122),
              Color.fromRGBO(42, 2, 135, 1),
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 25,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppText.t("app_name"),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.5,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    AppText.t("create_company"),
                    style: const TextStyle(color: Colors.white70),
                  ),

                  const SizedBox(height: 25),

                  /// Image
                  ValueListenableBuilder<File?>(
                    valueListenable: image,
                    builder: (context, img, _) {
                      return GestureDetector(
                        onTap: pickImage,
                        child: CircleAvatar(
                          radius: 45,
                          backgroundColor: Colors.white24,
                          backgroundImage: img != null ? FileImage(img) : null,
                          child: img == null
                              ? const Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 25),

                  TextField(
                    controller: companyName,
                    decoration: fieldStyle(
                      AppText.t("company_name"),
                      Icons.business,
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextField(
                    controller: companyCode,
                    decoration: fieldStyle(
                      AppText.t("company_code"),
                      Icons.code,
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextField(
                    controller: email,
                    decoration: fieldStyle(AppText.t("email"), Icons.email),
                  ),

                  const SizedBox(height: 12),

                  TextField(
                    controller: password,
                    obscureText: true,
                    decoration: fieldStyle(AppText.t("password"), Icons.lock),
                  ),

                  const SizedBox(height: 25),

                  ValueListenableBuilder<bool>(
                    valueListenable: isLoading,
                    builder: (context, loading, _) {
                      return SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: loading ? null : register,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: loading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                )
                              : Text(
                                  AppText.t("create_account"),
                                  style: const TextStyle(color: Colors.white),
                                ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
