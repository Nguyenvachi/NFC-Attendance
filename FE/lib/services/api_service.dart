import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/shift_model.dart';
import '../models/attendance_model.dart';
import '../models/leave_request_model.dart';
import '../models/report_model.dart';

class ApiService {
  // IP LAN của máy tính chạy server Laravel (Thay đổi khi chạy máy thật)
  // static const String baseUrl = 'http://10.0.2.2:8000/api'; // Android Emulator
  static const String baseUrl =
      'http://172.20.10.4:8000/api'; // Máy thật (IP WiFi của bạn)

  // Timeout mặc định (best-effort). Riêng các request upload/stream sẽ override.
  static const Duration _defaultConnectTimeout = Duration(seconds: 15);
  static const Duration _defaultReceiveTimeout = Duration(seconds: 60);

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: _defaultConnectTimeout,
      receiveTimeout: _defaultReceiveTimeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  // Singleton instance cho SharedPreferences
  SharedPreferences? _prefs;

  // Singleton pattern cho ApiService
  static final ApiService _instance = ApiService._internal();

  factory ApiService() {
    return _instance;
  }

  ApiService._internal() {
    _initPrefs(); // Khởi tạo SharedPreferences
    _setupInterceptors();
  }

  Future<void> _initPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Đảm bảo _prefs đã được khởi tạo
          _prefs ??= await SharedPreferences.getInstance();

          final token = _prefs?.getString('auth_token');

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
            debugPrint(
              '🔐 [API] Sending request to ${options.path} with Token: ${token.substring(0, 10)}...',
            );
          } else {
            debugPrint(
              '⚠️ [API] Sending request to ${options.path} WITHOUT Token',
            );
          }

          return handler.next(options);
        },
        onError: (DioException e, handler) {
          debugPrint('❌ [API Error] ${e.response?.statusCode}: ${e.message}');
          if (e.response?.statusCode == 401) {
            debugPrint('🚫 Unauthenticated - Token hết hạn hoặc không hợp lệ');
            // Có thể thêm logic logout tự động ở đây
          }
          // Thêm xử lý lỗi 403 Tài khoản bị khóa
          if (e.response?.statusCode == 403) {
            debugPrint('🚫 Forbidden - ${e.response?.data['message']}');
          }
          return handler.next(e);
        },
      ),
    );
  }

  String _handleError(DioException e) {
    if (e.response?.data is Map && e.response?.data['message'] != null) {
      return e.response!.data['message'];
    }
    return "Lỗi mạng hoặc server không phản hồi (${e.message})";
  }

  // === AUTHENTICATION ===
  Future<Map<String, dynamic>> login(
    String email,
    String password, {
    String? otpCode,
  }) async {
    try {
      final body = {'email': email, 'password': password};
      if (otpCode != null) body['otp_code'] = otpCode;

      final response = await _dio.post('/login', data: body);
      final responseData = response.data;

      // FIX: Tìm token ở cả 2 vị trí có thể xảy ra
      String? token = responseData['token'];
      if (token == null && responseData['data'] != null) {
        token = responseData['data']['token'];
      }

      if (token != null) {
        _prefs ??= await SharedPreferences.getInstance();
        await _prefs!.setString('auth_token', token);
        debugPrint(
          "✅ [LOGIN] Token saved successfully: ${token.substring(0, 10)}...",
        );

        // Lưu role
        final role =
            responseData['user']?['role'] ??
            responseData['data']?['user']?['role'];
        if (role != null) await _prefs!.setString('user_role', role);
      } else {
        debugPrint("⚠️ [LOGIN] Login success but NO TOKEN found in response!");
      }

      return responseData;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post('/logout');
    } catch (e) {
      // Ignore error
    } finally {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.remove('auth_token');
      await _prefs!.remove('user_role');
      debugPrint("👋 [LOGOUT] Token removed.");
    }
  }

  Future<Map<String, dynamic>> googleLogin(
    String email,
    String googleId,
    String name,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/google',
        data: {'email': email, 'google_id': googleId, 'name': name},
      );
      final responseData = response.data;

      // FIX: Tìm token cho Google Login
      String? token = responseData['token'];
      if (token == null && responseData['data'] != null) {
        token = responseData['data']['token'];
      }

      if (token != null) {
        _prefs ??= await SharedPreferences.getInstance();
        await _prefs!.setString('auth_token', token);
        debugPrint("✅ [GOOGLE LOGIN] Token saved successfully.");
      }

      return responseData;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // === USER MANAGEMENT ===
  Future<void> createUser(Map<String, dynamic> data) async {
    try {
      await _dio.post('/users', data: data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> updateUser(int id, Map<String, dynamic> data) async {
    try {
      await _dio.put('/users/$id', data: data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> deleteUser(int id) async {
    try {
      await _dio.delete('/users/$id');
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Mới: Cập nhật trạng thái người dùng (Khóa/Mở khóa)
  Future<void> updateUserStatus(int id, bool isActive, {String? reason}) async {
    try {
      await _dio.put(
        '/users/$id/status',
        data: {'is_active': isActive, 'reason': reason},
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Mới: Phát hành nội dung thẻ NFC (Payload)
  Future<Map<String, dynamic>> issueNfcPayload(int userId) async {
    try {
      final response = await _dio.post('/users/$userId/nfc/issue');
      return response.data; // Trả về { payload: "NCTNFC:v1:..." }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Mới: Đăng ký sinh trắc học (Staff)
  Future<Map<String, dynamic>> registerBiometric(String biometricId) async {
    try {
      final response = await _dio.post(
        '/users/biometric/register',
        data: {'biometric_id': biometricId},
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Mới: Cập nhật sinh trắc học cho user (Admin)
  Future<Map<String, dynamic>> updateUserBiometric(
    int userId,
    String biometricId,
  ) async {
    try {
      final response = await _dio.put(
        '/users/$userId/biometric',
        data: {'biometric_id': biometricId},
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // === KIOSK & NFC ===
  Future<Map<String, dynamic>> kioskCheckIn(
    String nfcCode, {
    String? biometricId,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (nfcCode.isNotEmpty) data['nfc_code'] = nfcCode;
      if (biometricId != null)
        data['biometric_id'] = biometricId; // Thêm hỗ trợ biometric

      final response = await _dio.post('/kiosk/attendance', data: data);
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // === ATTENDANCE PROOF (ANTI-FRAUD) ===
  // Kiosk upload ảnh xác thực (public endpoint, có thể bảo vệ bằng X-Kiosk-Token ở BE)
  static const String kioskProofToken =
      ''; // nếu BE set KIOSK_PROOF_TOKEN thì set tương ứng ở đây

  Future<Map<String, dynamic>> uploadKioskAttendanceProof({
    required File imageFile,
    required String method,
    required String action,
    DateTime? capturedAt,
    int? userId,
    int? attendanceId,
    Map<String, dynamic>? meta,
  }) async {
    try {
      final form = FormData.fromMap({
        'image': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.uri.pathSegments.isNotEmpty
              ? imageFile.uri.pathSegments.last
              : 'proof.jpg',
        ),
        'method': method,
        'action': action,
        if (capturedAt != null) 'captured_at': capturedAt.toIso8601String(),
        if (userId != null) 'user_id': userId,
        if (attendanceId != null) 'attendance_id': attendanceId,
        if (meta != null) 'meta': jsonEncode(meta),
      });

      final extraHeaders = <String, dynamic>{};
      if (kioskProofToken.isNotEmpty) {
        extraHeaders['X-Kiosk-Token'] = kioskProofToken;
      }

      final response = await _dio.post(
        '/kiosk/attendance-proof',
        data: form,
        options: Options(
          headers: extraHeaders,
          contentType: 'multipart/form-data',
          // Upload ảnh có thể chậm hơn bình thường (wifi yếu, file lớn).
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Admin fetch list ảnh xác thực
  Future<Map<String, dynamic>> getAttendanceProofs({
    String? date,
    int? userId,
    int perPage = 20,
  }) async {
    try {
      final params = <String, dynamic>{'per_page': perPage};
      if (date != null && date.isNotEmpty) params['date'] = date;
      if (userId != null) params['user_id'] = userId;

      final response = await _dio.get(
        '/attendance-proofs',
        queryParameters: params,
        options: Options(receiveTimeout: const Duration(seconds: 30)),
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Realtime stream (SSE) cho ảnh xác thực chấm công (admin).
  /// - Fail-safe: nếu stream lỗi/timeout thì UI có thể reconnect.
  /// - Dùng chung interceptor nên vẫn gửi Bearer token như các API khác.
  Stream<Map<String, dynamic>> attendanceProofStream({
    int sinceId = 0,
    int timeoutSeconds = 60,
  }) {
    final controller = StreamController<Map<String, dynamic>>();

    unawaited(() async {
      try {
        final response = await _dio.get<ResponseBody>(
          '/attendance-proofs/stream',
          queryParameters: {'since_id': sinceId, 'timeout': timeoutSeconds},
          options: Options(
            responseType: ResponseType.stream,
            headers: {'Accept': 'text/event-stream'},
            // SSE là request dài; tắt receiveTimeout để tránh bị abort (Duration.zero = no timeout).
            receiveTimeout: Duration.zero,
          ),
        );

        final body = response.data;
        if (body == null) {
          return;
        }

        String buffer = '';
        await for (final chunk in utf8.decoder.bind(body.stream)) {
          buffer += chunk;

          while (true) {
            final idx = buffer.indexOf('\n\n');
            if (idx == -1) break;

            final raw = buffer.substring(0, idx);
            buffer = buffer.substring(idx + 2);

            final parsed = _parseAttendanceProofSse(raw);
            if (parsed != null) {
              controller.add(parsed);
            }
          }
        }
      } catch (e) {
        if (!controller.isClosed) {
          controller.addError(e);
        }
      } finally {
        await controller.close();
      }
    }());

    return controller.stream;
  }

  Map<String, dynamic>? _parseAttendanceProofSse(String raw) {
    String? eventName;
    int? eventId;
    final dataLines = <String>[];

    for (final line in raw.split('\n')) {
      final trimmed = line.trimRight();
      if (trimmed.startsWith('event:')) {
        eventName = trimmed.substring('event:'.length).trim();
      } else if (trimmed.startsWith('id:')) {
        eventId = int.tryParse(trimmed.substring('id:'.length).trim());
      } else if (trimmed.startsWith('data:')) {
        dataLines.add(trimmed.substring('data:'.length).trimLeft());
      }
    }

    if (eventName != 'attendance_proof') return null;

    final dataStr = dataLines.join('\n').trim();
    if (dataStr.isEmpty) return null;

    final decoded = jsonDecode(dataStr);
    if (decoded is Map) {
      final map = Map<String, dynamic>.from(decoded);
      if (eventId != null && map['id'] == null) {
        map['id'] = eventId;
      }
      return map;
    }

    return <String, dynamic>{
      if (eventId != null) 'id': eventId,
      'data': decoded,
    };
  }

  Future<void> updateUserNfcCode(int userId, String nfcCode) async {
    try {
      await _dio.put('/users/$userId/nfc', data: {'nfc_uid': nfcCode});
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // === ADMIN & PAYROLL ===
  Future<void> manualAttendance(Map<String, dynamic> data) async {
    try {
      await _dio.post('/admin/manual-attendance', data: data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<List<dynamic>> getPayrollReport(int month, int year) async {
    try {
      final response = await _dio.get(
        '/payroll/report',
        queryParameters: {'month': month, 'year': year},
      );
      return response.data['data'];
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Mới: Payroll theo tuần
  Future<List<dynamic>> getPayrollWeekly(int week, int year) async {
    try {
      final response = await _dio.get(
        '/payroll/weekly',
        queryParameters: {'week': week, 'year': year},
      );
      return response.data['data'];
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> sendPayrollEmail(int month, int year) async {
    try {
      await _dio.post(
        '/payroll/send-email',
        data: {'month': month, 'year': year},
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Mới: Gửi email theo kỳ (tuần/quý/năm)
  Future<Map<String, dynamic>> sendPayrollPeriodEmail(
    String period,
    int year, {
    int? week,
    int? quarter,
  }) async {
    try {
      final body = {'period': period, 'year': year};
      if (week != null) body['week'] = week;
      if (quarter != null) body['quarter'] = quarter;

      final response = await _dio.post(
        '/payroll/send-period-email',
        data: body,
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Mới: Gửi email thống kê
  Future<Map<String, dynamic>> sendStatisticsEmail({
    required String period,
    required int year,
    int? week,
    int? month,
    int? quarter,
    List<int>? userIds,
  }) async {
    try {
      final body = {'period': period, 'year': year};
      if (week != null) body['week'] = week;
      if (month != null) body['month'] = month;
      if (quarter != null) body['quarter'] = quarter;
      if (userIds != null) body['user_ids'] = userIds;

      final response = await _dio.post(
        '/reports/send-statistics-email',
        data: body,
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // --- 2FA ---
  Future<bool> get2FAStatus() async {
    try {
      final response = await _dio.get('/2fa/status');
      final data = response.data['data'];
      return data['enabled'] ?? data['is_enabled'] ?? false;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> setup2FA() async {
    try {
      final response = await _dio.get('/2fa/setup');
      return response.data['data'];
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> verify2FA(String otpCode) async {
    try {
      await _dio.post('/2fa/verify', data: {'otp_code': otpCode});
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> disable2FA(String otpCode) async {
    try {
      await _dio.post('/2fa/disable', data: {'otp_code': otpCode});
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // --- DATA FETCHING ---
  Future<List<UserModel>> getUsers() async {
    try {
      final response = await _dio.get('/users');
      return (response.data['data'] as List)
          .map((e) => UserModel.fromJson(e))
          .toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<List<ShiftModel>> getShifts() async {
    try {
      final response = await _dio.get('/shifts');
      return (response.data['data'] as List)
          .map((e) => ShiftModel.fromJson(e))
          .toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<List<LeaveRequestModel>> getLeaves() async {
    try {
      final response = await _dio.get('/leaves');
      return (response.data['data'] as List)
          .map((e) => LeaveRequestModel.fromJson(e))
          .toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // --- ACTIONS ---
  Future<ShiftModel> createShift(
    String name,
    String startTime,
    String endTime, {
    double? lat,
    double? long,
    int? radius,
  }) async {
    try {
      final response = await _dio.post(
        '/shifts',
        data: {
          'name': name,
          'start_time': startTime,
          'end_time': endTime,
          'latitude': lat,
          'longitude': long,
          'radius': radius,
        },
      );
      return ShiftModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<AttendanceModel> attendance(
    String code,
    String deviceInfo, {
    double? lat,
    double? long,
  }) async {
    try {
      final response = await _dio.post(
        '/attendance',
        data: {
          'code': code,
          'device_info': deviceInfo,
          'latitude': lat,
          'longitude': long,
        },
      );
      return AttendanceModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Mới: Staff Check-out
  Future<Map<String, dynamic>> staffCheckout() async {
    try {
      final response = await _dio.post('/attendance/checkout');
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> createLeaveRequest(
    String type,
    String reason,
    String startDate,
    String endDate,
  ) async {
    try {
      await _dio.post(
        '/leaves',
        data: {
          'type': type,
          'reason': reason,
          'start_date': startDate,
          'end_date': endDate,
        },
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> updateLeaveStatus(int id, String status, String note) async {
    try {
      await _dio.put(
        '/leaves/$id/status',
        data: {'status': status, 'admin_note': note},
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // --- REPORTS ---
  Future<MonthlyReportModel> getMonthlyReport(int month, int year) async {
    try {
      final response = await _dio.get(
        '/reports/monthly',
        queryParameters: {'month': month, 'year': year},
      );
      return MonthlyReportModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Mới: Báo cáo tuần (trả về AttendanceReport)
  Future<BaseReportModel> getWeeklyReport(
    int week,
    int year, {
    int? userId,
  }) async {
    try {
      final params = {'week': week, 'year': year};
      if (userId != null) params['user_id'] = userId;
      final response = await _dio.get(
        '/reports/weekly',
        queryParameters: params,
      );
      return BaseReportModel.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Mới: Báo cáo quý
  Future<BaseReportModel> getQuarterlyReport(
    int quarter,
    int year, {
    int? userId,
  }) async {
    try {
      final params = {'quarter': quarter, 'year': year};
      if (userId != null) params['user_id'] = userId;
      final response = await _dio.get(
        '/reports/quarterly',
        queryParameters: params,
      );
      return BaseReportModel.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Mới: Báo cáo năm
  Future<BaseReportModel> getYearlyReport(int year, {int? userId}) async {
    try {
      final params = {'year': year};
      if (userId != null) params['user_id'] = userId;
      final response = await _dio.get(
        '/reports/yearly',
        queryParameters: params,
      );
      return BaseReportModel.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getTodayReport() async {
    try {
      final response = await _dio.get('/reports/today');
      return response.data['data'];
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }
}
