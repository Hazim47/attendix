import 'package:flutter/material.dart';
import 'dashboard/admin_dashboard_screen.dart';
import 'employees/employees_screen.dart';
import 'AdminProfilePage/adminprofilepage.dart';
import 'SalaryScreen/salaryscreen.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int index = 0;

  late final List<Widget> screens;

  @override
  void initState() {
    super.initState();

    screens = [
      const AdminDashboardScreen(),
      const EmployeesScreen(),
      const SalaryScreen(),
      AdminProfilePage(onTabChange: changeTab),
    ];
  }

  void changeTab(int i) {
    setState(() => index = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          /// 🔥 الخلفية الأساسية
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1A0033), Color(0xFF2A0287)],
              ),
            ),
          ),

          SafeArea(
            child: IndexedStack(index: index, children: screens),
          ),
        ],
      ),

      /// 🔥 NAVBAR (صار جزء من الصفحة مش قطعة floating)
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1A0033),

            border: Border(
              top: BorderSide(color: Colors.white.withOpacity(0.08)),
            ),
          ),

          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _item(Icons.home_rounded, 0),
              _item(Icons.people_alt_rounded, 1),
              _item(Icons.payments_rounded, 2),
              _item(Icons.person_rounded, 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(IconData icon, int i) {
    final isActive = index == i;

    return GestureDetector(
      onTap: () => setState(() => index = i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          shape: BoxShape.circle,

          gradient: isActive
              ? const LinearGradient(
                  colors: [
                    Color.fromARGB(173, 29, 0, 122),
                    Color.fromRGBO(42, 2, 135, 1),
                  ],
                )
              : null,

          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: Colors.deepPurpleAccent.withOpacity(0.4),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ]
              : [],
        ),
        child: Icon(
          icon,
          size: 26,
          color: isActive ? Colors.white : Colors.white60,
        ),
      ),
    );
  }
}
