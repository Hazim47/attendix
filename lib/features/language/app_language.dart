import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppText {
  static String lang = "en";

  static final ValueNotifier<String> langNotifier = ValueNotifier<String>(lang);

  static Future<void> loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    lang = prefs.getString("lang") ?? "en";
    langNotifier.value = lang;
  }

  static Future<void> changeLanguage(String newLang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("lang", newLang);

    lang = newLang;
    langNotifier.value = newLang;
  }

  static String t(String key) {
    return texts[lang]?[key] ?? key;
  }

  static const Map<String, Map<String, String>> texts = {
    "en": {
      "loading": "Loading...",
      "error": "Error",
      "hours": "Hours",
      "earnings": "Earnings",
      "working": "Working",
      "name": "Name",
      "position": "Position",
      "save_changes": "Save Changes",
      "saved_success": "Saved Successfully",
      "logout": "Logout",
      "logout_title": "Logout",
      "logout_msg": "Are you sure you want to logout?",
      "cancel": "Cancel",
      "english": "English",
      "arabic": "Arabic",
      "check_in": "Check In",
      "check_out": "Check Out",
      "company": "Company",
      "ok": "OK",
      "add_employee": "Add Employee",
      "employee_created": "Employee Created",
      "full_name": "Full Name",
      "password": "Password",
      "monthly_salary": "Monthly Salary",
      "hourly_rate": "Hourly Rate",
      "work_hours_day": "Work Hours / Day",
      "vacation_days": "Vacation Days",
      "delete_employee": "Delete Employee",
      "delete_confirm": "Are you sure?",
      "delete": "Delete",
      "employee_deleted": "Employee Deleted",
      // إضافات ناقصة عندك 👇
      "employees": "Employees",
      "dashboard": "Dashboard",
      "view": "View",
      "online": "Online",
      "total": "Total",
      "employees_online": "Employees Online",
      "no_one_online": "No one is online",
      "in": "In",
      "out": "Out",
      "email": "Email",
      "pay_reset": "Pay & Reset",
      "login": "Login",
      "login_failed": "Login failed",
      "reset_password": "Reset Password",
      "enter_email": "Enter your email",

      "send": "Send",
      "reset_sent": "Password reset email sent",
      "reset_failed": "Failed to send email",
      "smart_system": "Smart Attendance System",
      "forgot_password": "Forgot Password?",
      "no_company": "No company yet? ",
      "create_one": "Create One",
      "app_name": "Attendix",
      "create_company": "Create Your Company",
      "create_account": "Create Account",
      "company_name": "Company Name",
      "company_code": "Company Code",
      "select_company_image": "Please select a company image",
      "something_went_wrong": "Something went wrong",
    },

    "ar": {
      "login": "تسجيل الدخول",
      "login_failed": "فشل تسجيل الدخول",
      "reset_password": "إعادة تعيين كلمة المرور",
      "enter_email": "أدخل بريدك الإلكتروني",
      "cancel": "إلغاء",
      "send": "إرسال",
      "reset_sent": "تم إرسال رابط إعادة التعيين",
      "reset_failed": "فشل إرسال الرابط",
      "smart_system": "نظام الحضور الذكي",
      "forgot_password": "نسيت كلمة المرور؟",
      "no_company": "لا يوجد شركة؟ ",
      "create_one": "إنشاء واحدة",
      "email": "البريد الإلكتروني",
      "password": "كلمة المرور",
      "add_employee": "إضافة موظف",
      "employee_created": "تم إنشاء الموظف",
      "full_name": "الاسم الكامل",
      "app_name": "Attendix",
      "create_company": "إنشاء شركة جديدة",
      "create_account": "إنشاء حساب",
      "company_name": "اسم الشركة",
      "company_code": "كود الشركة",
      "select_company_image": "يرجى اختيار صورة للشركة",
      "something_went_wrong": "حدث خطأ ما",
      "monthly_salary": "الراتب الشهري",
      "hourly_rate": "الأجر بالساعة",
      "work_hours_day": "ساعات العمل يومياً",
      "vacation_days": "أيام الإجازة",
      "delete_employee": "حذف الموظف",
      "delete_confirm": "هل أنت متأكد؟",
      "delete": "حذف",
      "employee_deleted": "تم حذف الموظف",
      "loading": "جاري التحميل...",
      "error": "خطأ",
      "hours": "الساعات",
      "earnings": "الأرباح",
      "working": "قيد العمل",
      "name": "الاسم",
      "position": "الوظيفة",
      "save_changes": "حفظ التغييرات",
      "saved_success": "تم الحفظ بنجاح",
      "logout": "تسجيل الخروج",
      "logout_title": "تسجيل الخروج",
      "logout_msg": "هل أنت متأكد أنك تريد تسجيل الخروج؟",

      "english": "الإنجليزية",
      "arabic": "العربية",
      "check_in": "تسجيل دخول",
      "check_out": "تسجيل خروج",
      "company": "الشركة",
      "ok": "موافق",

      // إضافات عربية 👇
      "employees": "الموظفين",
      "dashboard": "لوحة التحكم",
      "view": "عرض",
      "online": "متصل",
      "total": "الإجمالي",
      "employees_online": "الموظفين المتصلين",
      "no_one_online": "لا يوجد أحد متصل",
      "in": "دخول",
      "out": "خروج",
      "pay_reset": "دفع وإعادة تعيين",
    },
  };
}
