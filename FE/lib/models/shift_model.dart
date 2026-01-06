class ShiftModel {
  final int id;
  final String name;
  final String startTime;
  final String endTime;
  final String? code;
  final double? latitude;   // Mới
  final double? longitude;  // Mới
  final int? radius;        // Mới

  ShiftModel({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    this.code,
    this.latitude,
    this.longitude,
    this.radius,
  });

  factory ShiftModel.fromJson(Map<String, dynamic> json) {
    return ShiftModel(
      id: json['id'],
      name: json['name'],
      startTime: json['start_time'],
      endTime: json['end_time'],
      code: json['code'],
      latitude: json['latitude'] != null ? double.tryParse(json['latitude'].toString()) : null,
      longitude: json['longitude'] != null ? double.tryParse(json['longitude'].toString()) : null,
      radius: json['radius'] != null ? int.tryParse(json['radius'].toString()) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'start_time': startTime,
      'end_time': endTime,
      'code': code,
      'latitude': latitude,
      'longitude': longitude,
      'radius': radius,
    };
  }
}
