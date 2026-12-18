import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();

    /// 🎬 Animation Setup
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();

    _fade = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _scale = Tween<double>(
      begin: 0.8,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    _start();
  }

  /// ⚡ FAST BOOT LOGIC
  Future<void> _start() async {
    final client = Supabase.instance.client;

    final session = client.auth.currentSession;

    if (!mounted) return;

    if (session == null) {
      _go('/login');
      return;
    }

    try {
      /// 🚀 fetch role FAST (no loading UI delay)
      final user = session.user;

      final profile = await client
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .single();

      final role = profile['role'];

      if (role == 'admin') {
        _go('/admin');
      } else {
        _go('/employee');
      }
    } catch (e) {
      /// fallback safety
      _go('/login');
    }
  }

  void _go(String route) {
    if (!mounted) return;

    Navigator.pushReplacementNamed(context, route);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A0033), Color(0xFF2A0287)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),

        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Opacity(
                opacity: _fade.value,
                child: Transform.scale(
                  scale: _scale.value,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      /// 🔐 Logo (غيره لاحقاً لصورة)
                      Icon(Icons.fingerprint, size: 90, color: Colors.white),

                      SizedBox(height: 20),

                      Text(
                        "Attendix",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),

                      SizedBox(height: 10),

                      Text(
                        "Smart Attendance System",
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ],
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
