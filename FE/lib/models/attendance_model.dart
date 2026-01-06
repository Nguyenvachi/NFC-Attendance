import 'shift_model.dart';

class AttendanceModel {
  final int id;
  final int userId;
  final int shiftId;
  final String checkInTime;
  final String deviceInfo;
  final ShiftModel? shift; // Thông tin ca làm việc đi kèm

  AttendanceModel({
    required this.id,
    required this.userId,
    required this.shiftId,
    required this.checkInTime,
    required this.deviceInfo,
    this.shift,
  });

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: json['id'],
      userId: json['user_id'],
      shiftId: json['shift_id'],
      checkInTime: json['check_in_time'],
      deviceInfo: json['device_info'],
      shift: json['shift'] != null ? ShiftModel.fromJson(json['shift']) : null,
    );
  }
}
