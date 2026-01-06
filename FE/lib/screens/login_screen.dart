import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'admin_dashboard.dart';
import 'manager_dashboard.dart';
import 'staff_dashboard.dart';
import 'otp_verification_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController(text: 'admin@test.com');
  final _passController = TextEditingController(text: '123456');
  bool _isLoading = false;
  bool _obscurePassword = true;
  
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    // Tự động clear token cũ khi vào màn hình login để tránh xung đột
    _clearSession();
  }

  Future<void> _clearSession() async {
    await _authService.logout();
    debugPrint("SESSION CLEARED: Token cũ đã bị xóa.");
  }

  // Xử lý đăng nhập thường
  void _handleLogin() async {
    if (_emailController.text.isEmpty || _passController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập đầy đủ thông tin'), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isLoading = true);
    FocusScope.of(context).unfocus();

    try {
      debugPrint("LOGIN START: ${_emailController.text}");
      final response = await _apiService.login(_emailController.text.trim(), _passController.text.trim());

      if (response['status'] == 'require_2fa') {
        if (!mounted) return;
        Navigator.push(context, MaterialPageRoute(builder: (_) => OtpVerificationScreen(email: _emailController.text.trim(), password: _passController.text.trim())));
        return;
      }

      if (response['status'] == 'success') {
        final data = response['data'];
        final token = data['token']; // Lấy token từ response
        
        debugPrint("LOGIN SUCCESS: Token nhận được = ${token.toString().substring(0, 10)}...");
        
        // Lưu token và user (ApiService đã lưu token, nhưng lưu thêm bằng AuthService để chắc chắn đồng bộ)
        await _authService.saveToken(token);
        await _authService.saveUser(UserModel.fromJson(data['user']));
        
        if (!mounted) return;
        _navigateBasedOnRole(data['user']['role']);
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response['message'] ?? 'Đăng nhập thất bại'), backgroundColor: Colors.red));
      }
    } catch (e) {
      debugPrint("LOGIN ERROR: $e");
      if (!mounted) return;
      
      // Xử lý hiển thị lỗi, đặc biệt là lỗi 403 (Tài khoản bị khóa)
      String errorMessage = "Lỗi đăng nhập: $e";
      
      // Nếu là lỗi tài khoản bị khóa (thường server trả về message trong exception nếu ApiService throw string)
      if (e.toString().contains('khóa') || e.toString().contains('inactive') || e.toString().contains('bị khóa')) {
        _showLockedAccountDialog(e.toString());
        return; // Dừng lại, không show snackbar nữa
      }
      
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showLockedAccountDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [Icon(Icons.lock, color: Colors.red), SizedBox(width: 10), Text('Tài khoản bị khóa')]),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          )
        ],
      ),
    );
  }

  // Xử lý đăng nhập Google
  void _handleGoogleLogin() async {
    setState(() => _isLoading = true);
    try {
      final response = await _authService.signInWithGoogle();
      if (response != null && response['status'] == 'success') {
        final data = response['data'];
        await _authService.saveToken(data['token']);
        await _authService.saveUser(UserModel.fromJson(data['user']));
        if (!mounted) return;
        _navigateBasedOnRole(data['user']['role']);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi đăng nhập Google hoặc user hủy"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _navigateBasedOnRole(String role) {
    Widget nextScreen;
    switch (role) {
      case 'admin': nextScreen = const AdminDashboard(); break;
      case 'manager': nextScreen = const ManagerDashboard(); break;
      case 'staff': nextScreen = const StaffDashboard(); break;
      default: nextScreen = const Scaffold(body: Center(child: Text("Role không hợp lệ")));
    }
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => nextScreen));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  height: size.height * 0.35,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF00BFA5)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.only(bottomLeft: Radius.circular(80)),
                  ),
                ),
                Positioned(
                  top: 60, left: 30,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle), child: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 40)),
                      const SizedBox(height: 15),
                      const Text("NCT\nAttendance", style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold, height: 1.2)),
                      const SizedBox(height: 5),
                      const Text("Hệ thống điểm danh thông minh", style: TextStyle(color: Colors.white70, fontSize: 14)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: const Color(0xFF1565C0).withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 10))]),
                    child: Column(
                      children: [
                        TextField(controller: _emailController, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(hintText: "Email đăng nhập", prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFF1565C0)), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none), filled: true, fillColor: Colors.grey.shade50)),
                        const Divider(height: 1, indent: 20, endIndent: 20),
                        TextField(controller: _passController, obscureText: _obscurePassword, decoration: InputDecoration(hintText: "Mật khẩu", prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF1565C0)), suffixIcon: IconButton(icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey), onPressed: () => setState(() => _obscurePassword = !_obscurePassword)), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none), filled: true, fillColor: Colors.grey.shade50)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity, height: 55,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1565C0), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)), elevation: 5),
                      child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("ĐĂNG NHẬP", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // GOOGLE LOGIN BUTTON
                  OutlinedButton.icon(
                    onPressed: _isLoading ? null : _handleGoogleLogin,
                    icon: Image.network('https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/1200px-Google_%22G%22_logo.svg.png', height: 24),
                    label: const Text("Đăng nhập bằng Google", style: TextStyle(color: Colors.black87, fontSize: 16)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),

                  const SizedBox(height: 15),
                  TextButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Liên hệ Admin để cấp lại mật khẩu"))), child: const Text("Quên mật khẩu?", style: TextStyle(color: Colors.grey))),
                ],
              ),
            ),
            SizedBox(height: size.height * 0.05),
            const Text("© 2025 Developed by Nguyễn Chí Thanh", style: TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
