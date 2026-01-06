import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'staff/qr_scanner_screen.dart';
import 'staff/my_leaves_screen.dart';
import 'staff/my_report_screen.dart';
import 'two_factor_setup_screen.dart'; 

class StaffDashboard extends StatefulWidget {
  const StaffDashboard({super.key});

  @override
  State<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> {
  int _currentIndex = 0;
  final ApiService _apiService = ApiService();
  final LocalAuthentication _localAuth = LocalAuthentication();

  final List<Widget> _tabs = [
    const QrScannerScreen(),
    const MyLeavesScreen(),
    const MyReportScreen(),
  ];

  final List<String> _titles = ["Chấm Công", "Đơn Từ", "Lịch Sử"];

  Future<void> _registerBiometric() async {
    try {
      final bool canAuthenticateWithBiometrics = await _localAuth.canCheckBiometrics;
      final bool canAuthenticate = canAuthenticateWithBiometrics || await _localAuth.isDeviceSupported();

      if (!canAuthenticate) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thiết bị không hỗ trợ xác thực sinh trắc học.')));
        return;
      }

      // Xác thực với OS để lấy niềm tin (thực tế local_auth không trả hash vân tay raw vì bảo mật)
      // Ta sẽ dùng một UUID tự sinh hoặc hash từ user_id + device_id làm "biometric_id" giả định
      // Vì đề bài yêu cầu "vân tay đã đăng ký", ta sẽ giả lập quy trình này:
      // 1. User xác thực thành công trên máy
      // 2. App gửi một token định danh thiết bị này lên server làm "biometric_id"
      
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Xác thực để đăng ký vân tay/khuôn mặt',
        options: const AuthenticationOptions(biometricOnly: true),
      );

      if (didAuthenticate) {
        // Trong thực tế, cần cơ chế Device ID ổn định. Ở đây dùng giả lập.
        // Ví dụ: "BIO_DEVICE_<Timestamp>" hoặc lấy unique ID thật nếu dùng package device_info_plus
        // Để đơn giản và demo, ta dùng thời gian hiện tại làm ID unique cho lần đăng ký này.
        String fakeBiometricHash = "BIO_HASH_${DateTime.now().millisecondsSinceEpoch}";
        
        await _apiService.registerBiometric(fakeBiometricHash);
        
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đăng ký sinh trắc học thành công!'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi: $e"), backgroundColor: Colors.red));
    }
  }

  void _showSettingsDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Cài đặt tài khoản", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.security, color: Colors.blue),
              title: const Text("Cài đặt xác thực 2 bước (2FA)"),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const TwoFactorSetupScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.fingerprint, color: Colors.purple),
              title: const Text("Đăng ký Vân tay / Khuôn mặt"),
              subtitle: const Text("Dùng để chấm công tại Kiosk"),
              onTap: () {
                Navigator.pop(ctx);
                _registerBiometric();
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text("Đăng xuất", style: TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(ctx);
                await AuthService().logout();
                if (!mounted) return;
                Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: "Cài đặt",
            onPressed: _showSettingsDialog,
          ),
        ],
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1565C0), Color(0xFF00BFA5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: NetworkImage("https://img.freepik.com/free-vector/white-abstract-background_23-2148810113.jpg"), 
            fit: BoxFit.cover,
            opacity: 0.1
          )
        ),
        child: SafeArea(child: _tabs[_currentIndex]),
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (idx) => setState(() => _currentIndex = idx),
            backgroundColor: Colors.white,
            selectedItemColor: const Color(0xFF1565C0),
            unselectedItemColor: Colors.grey.shade400,
            showUnselectedLabels: false,
            type: BottomNavigationBarType.fixed,
            elevation: 0,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.qr_code_scanner_rounded), 
                label: "Chấm công",
                activeIcon: Icon(Icons.qr_code_scanner_rounded, size: 30),
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.assignment_rounded), 
                label: "Đơn từ",
                activeIcon: Icon(Icons.assignment_rounded, size: 30),
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.history_rounded), 
                label: "Lịch sử",
                activeIcon: Icon(Icons.history_rounded, size: 30),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
