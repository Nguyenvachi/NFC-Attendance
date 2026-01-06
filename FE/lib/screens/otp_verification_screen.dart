import 'package:flutter/material.dart';
import 'package:pinput/pinput.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'admin_dashboard.dart';
import 'manager_dashboard.dart';
import 'staff_dashboard.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;
  final String password;

  const OtpVerificationScreen({
    super.key,
    required this.email,
    required this.password,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  Future<void> _verifyOTP(String otpCode) async {
    setState(() => _isLoading = true);
    
    try {
      // Gọi API login lần 2 kèm OTP
      final response = await _apiService.login(
        widget.email,
        widget.password,
        otpCode: otpCode,
      );

      if (response['status'] == 'success') {
        final data = response['data'];
        final String token = data['token'];
        final user = UserModel.fromJson(data['user']);

        await _authService.saveToken(token);
        await _authService.saveUser(user);

        if (!mounted) return;
        _navigateBasedOnRole(user.role);
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text(response['message'] ?? 'Mã xác thực không đúng'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _navigateBasedOnRole(String role) {
    Widget nextScreen;
    switch (role) {
      case 'admin':
        nextScreen = const AdminDashboard();
        break;
      case 'manager':
        nextScreen = const ManagerDashboard();
        break;
      case 'staff':
        nextScreen = const StaffDashboard();
        break;
      default:
        nextScreen = const Scaffold(body: Center(child: Text("Role không hợp lệ")));
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => nextScreen),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Xác thực 2 lớp")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.security, size: 80, color: Color(0xFF1565C0)),
              const SizedBox(height: 20),
              const Text(
                'Nhập mã 6 số từ Google Authenticator',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 30),
              Pinput(
                length: 6,
                onCompleted: _verifyOTP,
                defaultPinTheme: PinTheme(
                  width: 56,
                  height: 56,
                  textStyle: const TextStyle(fontSize: 20, color: Color.fromRGBO(30, 60, 87, 1), fontWeight: FontWeight.w600),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color.fromRGBO(234, 239, 243, 1)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                focusedPinTheme: PinTheme(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFF1565C0)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              if (_isLoading) 
                const CircularProgressIndicator()
              else
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Quay lại đăng nhập"),
                )
            ],
          ),
        ),
      ),
    );
  }
}
