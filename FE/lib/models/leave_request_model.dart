import 'user_model.dart';

class LeaveRequestModel {
  final int id;
  final int userId;
  final String type;
  final String reason;
  final String startDate;
  final String endDate;
  final String status; // pending, approved, rejected
  final String? adminNote;
  final UserModel? user; // Người gửi đơn
  final UserModel? approver; // Người duyệt

  LeaveRequestModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.reason,
    required this.startDate,
    required this.endDate,
    required this.status,
    this.adminNote,
    this.user,
    this.approver,
  });

  factory LeaveRequestModel.fromJson(Map<String, dynamic> json) {
    return LeaveRequestModel(
      id: json['id'],
      userId: json['user_id'],
      type: json['type'],
      reason: json['reason'],
      startDate: json['start_date'],
      endDate: json['end_date'],
      status: json['status'],
      adminNote: json['admin_note'],
      user: json['user'] != null ? UserModel.fromJson(json['user']) : null,
      approver: json['approver'] != null ? UserModel.fromJson(json['approver']) : null,
    );
  }
}
