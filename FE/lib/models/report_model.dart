class ReportMeta {
  final String period;      // weekly|monthly|quarterly|yearly
  final int year;
  final int? week;
  final int? month;
  final int? quarter;
  final String? startDate;
  final String? endDate;

  ReportMeta({
    required this.period,
    required this.year,
    this.week,
    this.month,
    this.quarter,
    this.startDate,
    this.endDate,
  });

  factory ReportMeta.fromJson(Map<String, dynamic> json) {
    return ReportMeta(
      period: json['period'] ?? '',
      year: json['year'] ?? 0,
      week: json['week'],
      month: json['month'],
      quarter: json['quarter'],
      startDate: json['start_date'],
      endDate: json['end_date'],
    );
  }

  // Getter range để hiển thị
  String get range {
    if (startDate != null && endDate != null) {
      return "$startDate - $endDate";
    }
    return "";
  }
}

class BaseReportModel {
  final ReportMeta? meta; // Thêm meta data
  final int totalWorkDays;
  final int lateDays;
  final List<DailyReportDetail> details;

  BaseReportModel({
    this.meta,
    required this.totalWorkDays,
    required this.lateDays,
    required this.details,
  });

  factory BaseReportModel.fromJson(Map<String, dynamic> json) {
    // Trường hợp API mới: có 'meta' và 'data'
    if (json.containsKey('meta') && json.containsKey('data')) {
      final metaData = ReportMeta.fromJson(json['meta']);
      final data = json['data'];
      
      var list = (data['details'] ?? []) as List;
      List<DailyReportDetail> detailsList = list.map((i) => DailyReportDetail.fromJson(i)).toList();

      return BaseReportModel(
        meta: metaData,
        totalWorkDays: data['total_work_days'] ?? 0,
        lateDays: data['late_days'] ?? 0,
        details: detailsList,
      );
    }
    
    // Trường hợp API cũ (Monthly): root chứa dữ liệu
    var list = (json['details'] ?? []) as List;
    List<DailyReportDetail> detailsList = list.map((i) => DailyReportDetail.fromJson(i)).toList();
    
    return BaseReportModel(
      totalWorkDays: json['total_work_days'] ?? 0,
      lateDays: json['late_days'] ?? 0,
      details: detailsList,
    );
  }
}

class MonthlyReportModel extends BaseReportModel {
  MonthlyReportModel({super.meta, required super.totalWorkDays, required super.lateDays, required super.details});
  
  factory MonthlyReportModel.fromJson(Map<String, dynamic> json) {
    final base = BaseReportModel.fromJson(json);
    return MonthlyReportModel(meta: base.meta, totalWorkDays: base.totalWorkDays, lateDays: base.lateDays, details: base.details);
  }
}

class DailyReportDetail {
  final String date;
  final String checkIn;
  final String? checkOut;
  final String shiftStart;
  final bool isLate;
  final int lateMinutes;

  DailyReportDetail({
    required this.date,
    required this.checkIn,
    this.checkOut,
    required this.shiftStart,
    required this.isLate,
    required this.lateMinutes,
  });

  factory DailyReportDetail.fromJson(Map<String, dynamic> json) {
    return DailyReportDetail(
      date: json['date'] ?? '',
      checkIn: json['check_in'] ?? '',
      checkOut: json['check_out'],
      shiftStart: json['shift_start'] ?? '',
      isLate: json['is_late'] ?? false,
      lateMinutes: json['late_minutes'] ?? 0,
    );
  }
}
