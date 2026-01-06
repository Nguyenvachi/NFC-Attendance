import 'dart:convert';
import 'dart:io';
import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import 'api_service.dart';

/// AttendanceProofService
/// File con: lib/services/attendance_proof_service.dart
/// Mục tiêu: chụp ảnh xác thực NGẦM mỗi lần check-in/out thành công.
/// - Fail-safe: không throw ra UI, không block luồng chấm công.
/// - Lưu local: app documents/attendance_proofs/YYYY-MM-DD/*.jpg + *.json
/// - KHÔNG đụng vào NFC hiện tại.
class AttendanceProofService {
  AttendanceProofService._internal();

  static final AttendanceProofService instance =
      AttendanceProofService._internal();

  CameraController? _controller;
  CameraDescription? _camera;
  bool _initializing = false;
  bool _capturing = false;

  Future<void> ensureReady() async {
    if (_controller != null && _controller!.value.isInitialized) return;
    if (_initializing) return;

    _initializing = true;
    try {
      final perm = await Permission.camera.request();
      if (!perm.isGranted) {
        debugPrint('[AttendanceProof] Camera permission not granted.');
        return;
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        debugPrint('[AttendanceProof] No cameras available.');
        return;
      }

      // Ưu tiên camera trước (selfie) để xác thực mặt.
      _camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        _camera!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await controller.initialize();
      _controller = controller;

      debugPrint('[AttendanceProof] Camera ready: ${_camera!.name}');
    } catch (e) {
      debugPrint('[AttendanceProof] ensureReady failed: $e');
    } finally {
      _initializing = false;
    }
  }

  Future<void> captureAndStore({
    required String method,
    required String action,
    Map<String, dynamic>? meta,
  }) async {
    if (_capturing) return;

    _capturing = true;
    try {
      await ensureReady();

      final controller = _controller;
      if (controller == null || !controller.value.isInitialized) {
        return;
      }

      final xfile = await controller.takePicture();

      final now = DateTime.now();
      final dayDir = await _ensureDayDirectory(now);

      final safeMethod = _safeToken(method);
      final safeAction = _safeToken(action);
      final stamp = _stamp(now);

      final baseName = 'proof_${stamp}_${safeMethod}_${safeAction}';
      final jpgPath = p.join(dayDir.path, '$baseName.jpg');
      final jsonPath = p.join(dayDir.path, '$baseName.json');

      await File(xfile.path).copy(jpgPath);

      final payload = <String, dynamic>{
        'captured_at': now.toIso8601String(),
        'method': method,
        'action': action,
        if (meta != null) 'meta': meta,
        'file': p.basename(jpgPath),
      };

      await File(jsonPath).writeAsString(jsonEncode(payload));

      debugPrint('[AttendanceProof] Saved: $jpgPath');

      // BỔ SUNG: Upload ảnh lên BE để Admin xem được (best-effort)
      // Không await để không block luồng chấm công; nuốt lỗi để không crash.
      final userIdRaw = meta?['user_id'];
      final attendanceIdRaw = meta?['attendance_id'];
      final userId = (userIdRaw is int)
          ? userIdRaw
          : (userIdRaw is String ? int.tryParse(userIdRaw) : null);
      final attendanceId = (attendanceIdRaw is int)
          ? attendanceIdRaw
          : (attendanceIdRaw is String ? int.tryParse(attendanceIdRaw) : null);

      unawaited(() async {
        try {
          await ApiService().uploadKioskAttendanceProof(
            imageFile: File(jpgPath),
            method: method,
            action: action,
            capturedAt: now,
            userId: userId,
            attendanceId: attendanceId,
            meta: meta,
          );
        } catch (e) {
          debugPrint('[AttendanceProof] Upload failed: $e');
        }
      }());
    } catch (e) {
      debugPrint('[AttendanceProof] captureAndStore failed: $e');
    } finally {
      _capturing = false;
    }
  }

  Future<Directory> _ensureDayDirectory(DateTime now) async {
    final root = await getApplicationDocumentsDirectory();
    final day =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final dir = Directory(p.join(root.path, 'attendance_proofs', day));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  String _stamp(DateTime now) {
    return '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
  }

  String _safeToken(String input) {
    return input
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');
  }

  Future<void> dispose() async {
    try {
      await _controller?.dispose();
    } catch (_) {
      // ignore
    } finally {
      _controller = null;
      _camera = null;
    }
  }
}
