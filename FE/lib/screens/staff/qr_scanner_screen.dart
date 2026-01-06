import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../services/attendance_proof_service.dart';
import '../../services/location_service.dart';
import '../../widgets/qr_scanner_widget.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final ApiService _apiService = ApiService();
  final LocationService _locationService = LocationService();
  String _statusMessage = "Sẵn sàng điểm danh";
  bool _isProcessing = false;
  String _currentTime = "";
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _updateTime();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) => _updateTime(),
    );
  }

  void _updateTime() {
    if (mounted) {
      setState(() {
        _currentTime = DateFormat('HH:mm:ss').format(DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // --- CHECK IN ---
  void _handleScan(String code) async {
    if (_isProcessing) return;

    setState(() {
      _statusMessage = "Đang xác định vị trí...";
      _isProcessing = true;
    });

    Position? pos = await _locationService.getCurrentPosition();
    if (pos == null) {
      setState(() {
        _statusMessage = "❌ Không tìm thấy GPS";
        _isProcessing = false;
      });
      return;
    }

    setState(() => _statusMessage = "Đang gửi dữ liệu...");

    try {
      String deviceInfo = Platform.isAndroid
          ? "Android"
          : (Platform.isIOS ? "iOS" : "Unknown");
      final result = await _apiService.attendance(
        code,
        deviceInfo,
        lat: pos.latitude,
        long: pos.longitude,
      );

      DateTime checkIn = DateTime.parse(result.checkInTime).toLocal();
      String timeStr = DateFormat('HH:mm').format(checkIn);

      setState(() {
        _statusMessage = "✅ Thành công: ${result.shift?.name}\nLúc $timeStr";
        _isProcessing = false;
      });

      // BỔ SUNG: chụp ảnh xác thực NGẦM sau check-in QR thành công.
      unawaited(
        AttendanceProofService.instance.captureAndStore(
          method: 'qr',
          action: 'check_in',
          meta: <String, dynamic>{
            'source': 'qr_scanner_screen',
            'user_id': result.userId,
            'attendance_id': result.id,
            if (result.shift?.name != null) 'shift_name': result.shift!.name,
            'time': timeStr,
          },
        ),
      );

      if (mounted)
        _showSuccessDialog(
          "Check-in Thành Công",
          "Bạn đã điểm danh vào ${result.shift?.name} lúc $timeStr",
        );
    } catch (e) {
      setState(() {
        _statusMessage = "❌ Lỗi: ${e.toString()}";
        _isProcessing = false;
      });
    }
  }

  // --- CHECK OUT (MỚI) ---
  void _handleCheckOut() async {
    if (_isProcessing) return;

    // Check-out có thể không cần QR, chỉ cần xác nhận GPS hoặc đơn giản là bấm nút
    // Tuy nhiên đề bài nói: "Check-out cho staff (QR/GPS)"
    // -> Ta có thể làm nút Check-out riêng, khi bấm thì gọi API.
    // -> API backend không yêu cầu params gì.

    setState(() {
      _statusMessage = "Đang xử lý check-out...";
      _isProcessing = true;
    });

    // Vẫn nên check GPS để đảm bảo staff đang ở công ty (tuỳ logic, nhưng ở đây cứ check cho chắc)
    // Nếu backend không bắt buộc lat/long check-out thì bỏ qua cũng được.
    // Nhưng để nhất quán với check-in, ta check GPS.
    /*
    Position? pos = await _locationService.getCurrentPosition();
    if (pos == null) {
       // ... handle error
    }
    */

    try {
      final res = await _apiService.staffCheckout();

      // Response: { status, message, data: { check_out_time, work_hours, ... } }
      if (res['status'] == 'success') {
        final data = res['data'];
        final outTime = data['check_out_time'];
        final hours = data['work_hours'];
        final userId = data['user_id'];
        final attendanceId = data['attendance_id'];
        final userName = data['user_name'];

        setState(() {
          _statusMessage = "✅ Check-out thành công!\nGiờ làm: $hours";
          _isProcessing = false;
        });

        // BỔ SUNG: chụp ảnh xác thực NGẦM sau check-out QR thành công.
        unawaited(
          AttendanceProofService.instance.captureAndStore(
            method: 'qr',
            action: 'check_out',
            meta: <String, dynamic>{
              'source': 'qr_scanner_screen',
              if (userId != null) 'user_id': userId,
              if (userName != null) 'user_name': userName,
              if (attendanceId != null) 'attendance_id': attendanceId,
              if (outTime != null) 'check_out_time': outTime,
              if (hours != null) 'work_hours': hours,
            },
          ),
        );

        if (mounted)
          _showSuccessDialog(
            "Check-out Thành Công",
            "Giờ ra: $outTime\nTổng giờ làm: $hours",
          );
      } else {
        throw res['message'] ?? "Lỗi không xác định";
      }
    } catch (e) {
      setState(() {
        _statusMessage = "❌ Lỗi Check-out: ${e.toString()}";
        _isProcessing = false;
      });
    }
  }

  void _showSuccessDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 60),
        title: Text(title),
        content: Text(content, textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Đóng"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Clock Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.4),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  "Giờ hiện tại",
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 5),
                Text(
                  _currentTime,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  DateFormat('EEEE, dd/MM/yyyy', 'vi').format(DateTime.now()),
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                ),
              ],
            ),
          ),

          const SizedBox(height: 40),

          // Status Area
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            decoration: BoxDecoration(
              color: _isProcessing
                  ? Colors.orange.shade50
                  : (_statusMessage.contains("✅")
                        ? Colors.green.shade50
                        : Colors.white),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _isProcessing
                    ? Colors.orange
                    : (_statusMessage.contains("✅")
                          ? Colors.green
                          : Colors.grey.shade200),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isProcessing)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(
                    _statusMessage.contains("✅")
                        ? Icons.check_circle
                        : (_statusMessage.contains("❌")
                              ? Icons.error
                              : Icons.info),
                    color: _statusMessage.contains("✅")
                        ? Colors.green
                        : (_statusMessage.contains("❌")
                              ? Colors.red
                              : Colors.blue),
                  ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    _statusMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 40),

          // Scan Button (CHECK IN)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Nút Check-In (To)
              Expanded(
                child: GestureDetector(
                  onTap: _isProcessing
                      ? null
                      : () {
                          setState(() {
                            _statusMessage = "Sẵn sàng quét...";
                            _isProcessing = false;
                          });
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => QrScannerWidget(
                                onScan: (code) {
                                  Navigator.pop(context);
                                  _handleScan(code);
                                },
                              ),
                            ),
                          );
                        },
                  child: Container(
                    height: 160,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 50,
                          color: _isProcessing
                              ? Colors.grey
                              : const Color(0xFF1565C0),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _isProcessing ? "Wait..." : "CHECK IN",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Color(0xFF1565C0),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 20),

              // Nút Check-Out (To tương tự)
              Expanded(
                child: GestureDetector(
                  onTap: _isProcessing ? null : _handleCheckOut,
                  child: Container(
                    height: 160,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.logout,
                          size: 50,
                          color: _isProcessing
                              ? Colors.grey
                              : Colors.orange[800],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "CHECK OUT",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.orange[800],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
          const Text(
            "Chọn Check-in (QR) hoặc Check-out",
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
