class UserModel {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final String role;
  final String? nfcCode;
  
  // Feature: User Status (Lock/Unlock)
  final bool isActive;
  final String? deactivatedAt;
  final int? deactivatedBy;
  final String? deactivatedReason;

  // Feature: Biometrics
  final String? biometricId;
  final String? biometricRegisteredAt;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.role,
    this.nfcCode,
    this.isActive = true,
    this.deactivatedAt,
    this.deactivatedBy,
    this.deactivatedReason,
    this.biometricId,
    this.biometricRegisteredAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      phone: json['phone'],
      role: json['role'],
      nfcCode: json['nfc_uid'],
      
      // User Status parsing
      isActive: json['is_active'] == 1 || json['is_active'] == true,
      deactivatedAt: json['deactivated_at'],
      deactivatedBy: json['deactivated_by'],
      deactivatedReason: json['deactivated_reason'],
      
      // Biometrics parsing
      biometricId: json['biometric_id'],
      biometricRegisteredAt: json['biometric_registered_at'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'nfc_uid': nfcCode,
      'is_active': isActive,
      'deactivated_at': deactivatedAt,
      'deactivated_by': deactivatedBy,
      'deactivated_reason': deactivatedReason,
      'biometric_id': biometricId,
      'biometric_registered_at': biometricRegisteredAt,
    };
  }
}
