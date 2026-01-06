import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'screens/kiosk_screen.dart'; // Màn hình chính mới
import 'screens/login_screen.dart';
import 'screens/admin_dashboard.dart';
// Import các màn hình khác nếu cần

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('vi', null);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NCT Attendance Kiosk',
      debugShowCheckedModeBanner: false,
      // theme cũ (giữ lại để đối chiếu, KHÔNG XOÁ):
      // theme: ThemeData(
      //   useMaterial3: true,
      //   colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
      // ),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      // Màn hình chính là Kiosk
      initialRoute: '/kiosk',
      routes: {
        // Login cũ vẫn giữ lại để admin đăng nhập lần đầu
        '/login': (context) => const LoginScreen(),
        '/kiosk': (context) => const KioskScreen(),
        '/admin-dashboard': (context) => const AdminDashboard(),
        // Thêm các routes khác ở đây nếu cần
        // '/payroll': (context) => PayrollScreen(),
      },
    );
  }
}
