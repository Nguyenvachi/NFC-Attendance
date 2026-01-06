import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pinput/pinput.dart';
import '../services/api_service.dart';

class TwoFactorSetupScreen extends StatefulWidget {
  const TwoFactorSetupScreen({super.key});

  @override
  State<TwoFactorSetupScreen> createState() => _TwoFactorSetupScreenState();
}

class _TwoFactorSetupScreenState extends State<TwoFactorSetupScreen> {
  final ApiService _apiService = ApiService();
  bool _isEnabled = false;
  bool _isLoading = true;
  String? _qrCodeUrl;
  String? _secret;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    try {
      final status = await _apiService.get2FAStatus();
      setState(() {
        _isEnabled = status;
        _isLoading = false;
      });
    } catch (e) {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _setup2FA() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.setup2FA();
      setState(() {
        _isLoading = false;
        _qrCodeUrl = data['qr_code_url'];
        _secret = data['manual_entry_key']; // Hoặc 'secret' tùy API trả về
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _verify(String otpCode) async {
    try {
      await _apiService.verify2FA(otpCode);
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã bật bảo mật 2 lớp thành công'), backgroundColor: Colors.green),
      );
      // Reload lại trạng thái
      setState(() {
         _isEnabled = true;
         _qrCodeUrl = null; // Ẩn QR đi
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    }
  }

  Future<void> _disable(String otpCode) async {
    try {
      await _apiService.disable2FA(otpCode);
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã tắt bảo mật 2 lớp'), backgroundColor: Colors.orange),
      );
      setState(() {
        _isEnabled = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bảo mật 2 lớp (2FA)')),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _isEnabled ? _buildDisableView() : _buildEnableView(),
            ),
    );
  }

  Widget _buildEnableView() {
    // TH1: Chưa bấm nút Bật -> Hiện nút Bật
    if (_qrCodeUrl == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.security_update_warning, size: 80, color: Colors.grey),
            const SizedBox(height: 20),
            const Text('Tài khoản chưa bật bảo mật 2 lớp', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const Text('Sử dụng Google Authenticator để bảo vệ tài khoản tốt hơn.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: _setup2FA,
              icon: const Icon(Icons.shield),
              label: const Text('KÍCH HOẠT NGAY'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1565C0),
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
              ),
            ),
          ],
        ),
      );
    }

    // TH2: Đã bấm nút Bật -> Hiện QR Code để quét
    return Column(
      children: [
        const Text('Bước 1: Quét mã QR', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        const Text('Mở ứng dụng Google Authenticator và quét mã bên dưới:', textAlign: TextAlign.center),
        const SizedBox(height: 20),
        
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey.shade300)),
          child: QrImageView(
            data: _qrCodeUrl!,
            version: QrVersions.auto,
            size: 200.0,
          ),
        ),
        
        const SizedBox(height: 20),
        Text('Hoặc nhập thủ công: $_secret', style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
        const Divider(height: 40),
        
        const Text('Bước 2: Nhập mã xác nhận', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        const Text('Nhập 6 số từ ứng dụng Authenticator để hoàn tất:'),
        const SizedBox(height: 20),
        
        Pinput(
          length: 6,
          onCompleted: _verify,
          defaultPinTheme: PinTheme(
            width: 50, height: 50,
            decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }

  Widget _buildDisableView() {
    return Center(
      child: Column(
        children: [
          const Icon(Icons.verified_user, size: 80, color: Colors.green),
          const SizedBox(height: 20),
          const Text('Đã bật bảo mật 2 lớp', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
          const SizedBox(height: 10),
          const Text('Tài khoản của bạn đang được bảo vệ an toàn.', textAlign: TextAlign.center),
          const SizedBox(height: 40),
          
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                const Text('Muốn tắt bảo mật?', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                const SizedBox(height: 10),
                const Text('Nhập mã OTP hiện tại để xác nhận tắt:', style: TextStyle(fontSize: 13)),
                const SizedBox(height: 15),
                Pinput(
                  length: 6,
                  onCompleted: (pin) => _disable(pin),
                  defaultPinTheme: PinTheme(
                    width: 45, height: 45,
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.red.shade200), borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
