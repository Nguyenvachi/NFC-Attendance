import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:local_auth/local_auth.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../services/attendance_proof_service.dart';
import '../services/nfc_service.dart';
import 'admin_dashboard.dart';
import 'login_screen.dart';

class KioskScreen extends StatefulWidget {
  const KioskScreen({super.key});

  @override
  State<KioskScreen> createState() => _KioskScreenState();
}

class _KioskScreenState extends State<KioskScreen>
    with TickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  final LocalAuthentication _localAuth = LocalAuthentication();
  final NfcService _nfcService = NfcService();

  String _statusMessage = 'Quẹt thẻ hoặc Chấm công vân tay';
  String _currentTime = '';
  Timer? _timer;
  bool _isProcessing = false;

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _initializeKiosk();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  Future<void> _initializeKiosk() async {
    WakelockPlus.enable();

    // BỔ SUNG: Chuẩn bị camera chụp ảnh xác thực (best-effort, không block UI)
    unawaited(AttendanceProofService.instance.ensureReady());

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted)
        setState(
          () => _currentTime = DateFormat('HH:mm:ss').format(DateTime.now()),
        );
    });

    try {
      if (await NfcManager.instance.isAvailable()) {
        _startNfcSession();
      } else {
        if (mounted)
          setState(() => _statusMessage = 'NFC không khả dụng. Dùng Vân tay.');
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Lỗi khởi động NFC');
    }
  }

  void _startNfcSession() {
    NfcManager.instance
        .startSession(
          pollingOptions: {
            NfcPollingOption.iso14443,
            NfcPollingOption.iso15693,
          },
          onDiscovered: (NfcTag tag) async {
            if (_isProcessing) return;
            setState(() {
              _statusMessage = 'Đang xử lý thẻ...';
              _isProcessing = true;
            });

            String? nfcCode;

            try {
              // NFC chuẩn: ưu tiên đọc NDEF Text payload (NCTNFC:v1:...), fallback UID dạng AA:BB:..
              // Chỉ BỔ SUNG và giữ tương thích ngược với UID cũ.
              nfcCode = await _nfcService.readNfcCodeFromTag(tag);

              if (nfcCode != null) {
                await _processAttendance(nfcCode: nfcCode);
              } else {
                throw 'Không đọc được thẻ NFC (NDEF/UID).';
              }
            } catch (e) {
              if (mounted)
                _showResultDialog(isSuccess: false, message: e.toString());
            } finally {
              Future.delayed(const Duration(seconds: 3), () {
                if (mounted) {
                  setState(() {
                    _isProcessing = false;
                    _statusMessage = 'Quẹt thẻ hoặc Chấm công vân tay';
                  });
                }
              });
            }
          },
        )
        .catchError((e) {
          if (mounted) {
            setState(() => _statusMessage = 'Lỗi NFC: $e');
          }
        });
  }

  Future<void> _processAttendance({
    String? nfcCode,
    String? biometricId,
  }) async {
    try {
      final response = await _apiService.kioskCheckIn(
        nfcCode ?? '',
        biometricId: biometricId,
      );
      if (response['status'] == 'success') {
        // BỔ SUNG: Chuẩn hoá response từ BE để màn hình hiển thị đúng
        // - BE: `type` ở root: check_in | check_out
        // - BE: thời gian nằm trong `check_in_time` hoặc `check_out_time`
        final rawData = (response['data'] is Map)
            ? Map<String, dynamic>.from(response['data'])
            : <String, dynamic>{};

        // BỔ SUNG: đảm bảo có đủ user_id/user_name/attendance_id để upload proof.
        // BE mới trả các field này trong `data`, nhưng giữ fail-safe cho cấu trúc cũ.
        if (rawData['user_id'] == null && response['user_id'] != null) {
          rawData['user_id'] = response['user_id'];
        }
        if (rawData['user_name'] == null && response['user_name'] != null) {
          rawData['user_name'] = response['user_name'];
        }
        if (rawData['attendance_id'] == null &&
            response['attendance_id'] != null) {
          rawData['attendance_id'] = response['attendance_id'];
        }

        final type = response['type'] ?? rawData['type'];
        if (type != null && rawData['type'] == null) {
          rawData['type'] = type;
        }

        if (rawData['time'] == null) {
          if (type == 'check_in') {
            rawData['time'] = rawData['check_in_time'];
          } else if (type == 'check_out') {
            rawData['time'] = rawData['check_out_time'];
          }
        }

        // BỔ SUNG: Chụp ảnh xác thực NGẦM sau khi chấm công thành công.
        // Không await để tránh ảnh hưởng tốc độ/luồng NFC.
        final method = (biometricId != null && biometricId.isNotEmpty)
            ? 'biometric'
            : ((nfcCode != null && nfcCode.isNotEmpty) ? 'nfc' : 'unknown');
        final action = (type == 'check_out') ? 'check_out' : 'check_in';
        unawaited(
          AttendanceProofService.instance.captureAndStore(
            method: method,
            action: action,
            meta: <String, dynamic>{
              if (rawData['user_id'] != null) 'user_id': rawData['user_id'],
              if (rawData['user_name'] != null)
                'user_name': rawData['user_name'],
              if (rawData['attendance_id'] != null)
                'attendance_id': rawData['attendance_id'],
              'source': 'kiosk_screen',
            },
          ),
        );

        if (mounted) _showResultDialog(isSuccess: true, data: rawData);
      } else {
        throw response['message'] ?? 'Lỗi không xác định từ server';
      }
    } catch (e) {
      if (mounted) _showResultDialog(isSuccess: false, message: e.toString());
    }
  }

  Future<void> _startBiometricAttendance() async {
    try {
      bool canCheckBiometrics = await _localAuth.canCheckBiometrics;
      if (!canCheckBiometrics) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Thiết bị này không hỗ trợ sinh trắc học!"),
            ),
          );
        return;
      }

      bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Xác thực để chấm công',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      if (didAuthenticate && mounted) {
        _showBiometricUserSelection();
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Lỗi: $e")));
    }
  }

  void _showBiometricUserSelection() {
    final TextEditingController _idController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xác thực Sinh trắc học"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Máy đã xác thực vân tay thành công!"),
            const SizedBox(height: 10),
            const Text("(Mô phỏng: Nhập mã định danh sinh trắc học/ID)"),
            TextField(
              controller: _idController,
              decoration: const InputDecoration(
                labelText: "Biometric Hash / User ID",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Hủy"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (_idController.text.isNotEmpty) {
                _processAttendance(biometricId: _idController.text);
              }
            },
            child: const Text("Gửi chấm công"),
          ),
        ],
      ),
    );
  }

  void _showResultDialog({
    required bool isSuccess,
    String? message,
    Map<String, dynamic>? data,
  }) {
    if (!mounted) return;

    bool isCheckIn = data?['type'] == 'check-in';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        Future.delayed(const Duration(seconds: 3), () {
          if (context.mounted && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        });

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSuccess
                    ? (isCheckIn ? Icons.login : Icons.logout)
                    : Icons.error,
                color: isSuccess
                    ? (isCheckIn ? Colors.green : Colors.orange)
                    : Colors.red,
                size: 80,
              ),
              const SizedBox(height: 20),
              Text(
                isSuccess ? (data?['user_name'] ?? 'Unknown') : 'Thất bại',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isSuccess
                    ? (isCheckIn
                          ? "CHECK-IN lúc ${data?['time']}"
                          : "CHECK-OUT lúc ${data?['time']}\nTổng giờ: ${data?['work_hours']}")
                    : message ?? 'Có lỗi xảy ra',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _authenticateAndNavigate() async {
    try {
      final bool canAuthenticateWithBiometrics =
          await _localAuth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await _localAuth.isDeviceSupported();

      if (!canAuthenticate) {
        _checkTokenAndNavigate();
        return;
      }

      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Vui lòng xác thực để truy cập cài đặt Admin',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );

      if (didAuthenticate && mounted) {
        _checkTokenAndNavigate();
      }
    } on PlatformException catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Lỗi xác thực: ${e.message}')));
    }
  }

  Future<void> _checkTokenAndNavigate() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (!mounted) return;

    if (token != null && token.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AdminDashboard()),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D47A1), Color(0xFF42A5F5)],
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    icon: const Icon(
                      Icons.settings,
                      color: Colors.white70,
                      size: 32,
                    ),
                    tooltip: "Admin Settings",
                    onPressed: _authenticateAndNavigate,
                  ),
                ),
              ),
              const Spacer(),
              const Text(
                "NCT ATTENDANCE",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                DateFormat('EEEE, dd/MM/yyyy', 'vi').format(DateTime.now()),
                style: const TextStyle(color: Colors.white70, fontSize: 18),
              ),
              Text(
                _currentTime,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 64,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              FadeTransition(
                opacity: _pulseController,
                child: Column(
                  children: [
                    Icon(
                      Icons.nfc,
                      color: Colors.white.withOpacity(0.8),
                      size: 100,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _statusMessage,
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: _startBiometricAttendance,
                icon: const Icon(Icons.fingerprint, size: 28),
                label: const Text(
                  "Chấm công Vân tay / FaceID",
                  style: TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.blue[800],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                "Developed by Nguyễn Chí Thanh",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    NfcManager.instance.stopSession();
    WakelockPlus.disable();
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }
}
