import 'dart:convert';
import 'dart:typed_data';

import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';
import 'package:nfc_manager/nfc_manager_ios.dart';
import 'package:nfc_manager/ndef_record.dart';

/// NfcService
/// File con: lib/services/nfc_service.dart
/// Mục tiêu: 1 luồng NFC chuẩn, không cast sai kiểu.
/// - Ưu tiên đọc NDEF Text (payload) -> dùng cho BE dạng: NCTNFC:v1:<user_id>:<token>
/// - Fallback UID (hex, dạng AA:BB:CC...) -> tương thích ngược với đăng ký UID
class NfcService {
  /// Đọc "nfc_code" dùng cho BE.
  /// - Nếu thẻ có NDEF Text => trả về nội dung text (payload)
  /// - Nếu không có => trả về UID dạng hex có dấu ':'
  Future<String?> readNfcCodeFromTag(NfcTag tag) async {
    final ndefText = await tryReadNdefText(tag);
    if (ndefText != null && ndefText.trim().isNotEmpty) {
      return ndefText.trim();
    }

    return tryGetUidHexWithColons(tag);
  }

  /// Thử đọc NDEF Text record.
  /// Ưu tiên cachedMessage, nếu null thì gọi read().
  Future<String?> tryReadNdefText(NfcTag tag) async {
    try {
      // Android
      final ndefAndroid = NdefAndroid.from(tag);
      if (ndefAndroid != null) {
        NdefMessage? message = ndefAndroid.cachedNdefMessage;
        message ??= await ndefAndroid.getNdefMessage();
        if (message == null || message.records.isEmpty) return null;
        return decodeNdefTextRecord(message.records.first);
      }

      // iOS
      final ndefIos = NdefIos.from(tag);
      if (ndefIos != null) {
        NdefMessage? message = ndefIos.cachedNdefMessage;
        message ??= await ndefIos.readNdef();
        if (message == null || message.records.isEmpty) return null;
        return decodeNdefTextRecord(message.records.first);
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  /// Decode chuẩn NDEF Well-known Text record.
  String? decodeNdefTextRecord(NdefRecord record) {
    try {
      if (record.typeNameFormat != TypeNameFormat.wellKnown) return null;
      if (utf8.decode(record.type) != 'T') return null;

      final payload = record.payload;
      if (payload.isEmpty) return null;

      final status = payload[0];
      final langLen = status & 0x3F;

      if (payload.length < 1 + langLen) return null;

      final textBytes = payload.sublist(1 + langLen);
      // Dự án chỉ cần UTF-8 (payload NCTNFC:v1:...). Nếu gặp UTF-16 hiếm, vẫn decode UTF-8 để tránh crash.
      return utf8.decode(textBytes);
    } catch (_) {
      return null;
    }
  }

  /// Lấy UID dạng hex có dấu ':' (AA:BB:CC...).
  /// Không throw, nếu không có thì trả null.
  String? tryGetUidHexWithColons(NfcTag tag) {
    // nfc_manager ^4: tag.data là protected Object, không truy cập trực tiếp.
    // Dùng NfcTagAndroid để lấy id.
    final aTag = NfcTagAndroid.from(tag);
    if (aTag == null) return null;

    return _bytesToHexWithColons(aTag.id);
  }

  /// Ghi NDEF Text vào thẻ trong session hiện tại.
  /// Dùng khi bạn đã startSession ở màn hình.
  Future<void> writeNdefTextToTag(NfcTag tag, String text) async {
    final record = _buildWellKnownTextRecord(text);
    final message = NdefMessage(records: [record]);

    // Android
    final ndefAndroid = NdefAndroid.from(tag);
    if (ndefAndroid != null) {
      if (!ndefAndroid.isWritable) {
        throw Exception('Thẻ không ghi được (có thể bị khóa)');
      }
      await ndefAndroid.writeNdefMessage(message);
      return;
    }

    // iOS
    final ndefIos = NdefIos.from(tag);
    if (ndefIos != null) {
      if (ndefIos.status != NdefStatusIos.readWrite) {
        throw Exception('Thẻ không ghi được (read-only hoặc không hỗ trợ)');
      }
      await ndefIos.writeNdef(message);
      return;
    }

    throw Exception('Thẻ không hỗ trợ NDEF');
  }

  NdefRecord _buildWellKnownTextRecord(String text, {String lang = 'en'}) {
    final langBytes = utf8.encode(lang);
    final textBytes = utf8.encode(text);

    // status: bit7=0 (UTF-8) + lang length
    final status = langBytes.length & 0x3F;

    final payload = Uint8List.fromList([status, ...langBytes, ...textBytes]);

    return NdefRecord(
      typeNameFormat: TypeNameFormat.wellKnown,
      type: Uint8List.fromList(utf8.encode('T')),
      identifier: Uint8List(0),
      payload: payload,
    );
  }

  String _bytesToHexWithColons(Uint8List bytes) {
    return bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(':');
  }
}
