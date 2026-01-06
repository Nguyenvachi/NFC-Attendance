import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../models/user_model.dart';

class PayrollScreen extends StatefulWidget {
  const PayrollScreen({super.key});

  @override
  State<PayrollScreen> createState() => _PayrollScreenState();
}

class _PayrollScreenState extends State<PayrollScreen> with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  List<dynamic> _reportData = [];
  List<UserModel> _users = [];
  bool _isLoading = false;

  late TabController _tabController;
  
  // Biến cho Monthly Payroll
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  // Biến cho Weekly Payroll
  int _selectedWeek = 1;
  int _selectedWeekYear = DateTime.now().year;
  
  // Biến cho Send Email Period (Lương & Thống kê)
  String _emailPeriod = 'monthly'; // monthly, weekly, quarterly, yearly
  int _emailYear = DateTime.now().year;
  int _emailMonth = DateTime.now().month;
  int _emailWeek = 1;
  int _emailQuarter = 1;
  
  // Biến cho Email Thống Kê
  List<int> _selectedUserIds = []; // Empty = All users

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    
    // Tính tuần hiện tại
    _selectedWeek = _getCurrentWeek(DateTime.now());
    _emailWeek = _selectedWeek;
    _emailQuarter = ((DateTime.now().month - 1) / 3).floor() + 1;
    
    _loadMonthlyReport();
    _loadUsers();
    
    // Khi đổi tab thì load lại dữ liệu tương ứng
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        if (_tabController.index == 0) _loadMonthlyReport();
        else _loadWeeklyReport();
      }
    });
  }
  
  int _getCurrentWeek(DateTime date) {
    int dayOfYear = int.parse(DateFormat("D").format(date));
    return ((dayOfYear - date.weekday + 10) / 7).floor();
  }

  Future<void> _loadUsers() async {
     try {
       final users = await _apiService.getUsers();
       if(mounted) setState(() => _users = users);
     } catch (e) {
       debugPrint("Lỗi tải users: $e");
     }
  }

  Future<void> _loadMonthlyReport() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.getPayrollReport(_selectedMonth, _selectedYear);
      if(mounted) setState(() { _reportData = data; _isLoading = false; });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi tải báo cáo tháng: ${e.toString()}"), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _loadWeeklyReport() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.getPayrollWeekly(_selectedWeek, _selectedWeekYear);
      if(mounted) setState(() { _reportData = data; _isLoading = false; });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi tải báo cáo tuần: ${e.toString()}"), backgroundColor: Colors.red));
      }
    }
  }

  // --- DIALOG GỬI EMAIL CHUNG ---
  Future<void> _showSendEmailDialog({required bool isStatistics}) async {
    // Reset selection
    _selectedUserIds.clear();
    
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text(isStatistics ? 'Gửi Email Thống Kê' : 'Gửi Email Báo Cáo Lương'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Chọn kỳ báo cáo:", style: TextStyle(fontWeight: FontWeight.bold)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _emailPeriod,
                    items: const [
                      DropdownMenuItem(value: 'monthly', child: Text("Theo Tháng")),
                      DropdownMenuItem(value: 'weekly', child: Text("Theo Tuần")),
                      DropdownMenuItem(value: 'quarterly', child: Text("Theo Quý")),
                      DropdownMenuItem(value: 'yearly', child: Text("Theo Năm")),
                    ],
                    onChanged: (val) => setStateDialog(() => _emailPeriod = val!),
                  ),
                  const SizedBox(height: 10),
                  
                  // YEAR SELECTOR
                  DropdownButtonFormField<int>(
                    decoration: const InputDecoration(labelText: "Năm", contentPadding: EdgeInsets.symmetric(horizontal: 10)),
                    value: _emailYear,
                    items: List.generate(5, (i) => DropdownMenuItem(value: DateTime.now().year - i, child: Text("${DateTime.now().year - i}"))),
                    onChanged: (val) => setStateDialog(() => _emailYear = val!),
                  ),
                  
                  // MONTH SELECTOR
                  if (_emailPeriod == 'monthly')
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(labelText: "Tháng", contentPadding: EdgeInsets.symmetric(horizontal: 10)),
                      value: _emailMonth,
                      items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text("Tháng ${i + 1}"))),
                      onChanged: (val) => setStateDialog(() => _emailMonth = val!),
                    ),

                  // WEEK SELECTOR
                  if (_emailPeriod == 'weekly')
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(labelText: "Tuần", contentPadding: EdgeInsets.symmetric(horizontal: 10)),
                      value: _emailWeek,
                      items: List.generate(53, (i) => DropdownMenuItem(value: i + 1, child: Text("Tuần ${i + 1}"))),
                      onChanged: (val) => setStateDialog(() => _emailWeek = val!),
                    ),
                    
                  // QUARTER SELECTOR
                  if (_emailPeriod == 'quarterly')
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(labelText: "Quý", contentPadding: EdgeInsets.symmetric(horizontal: 10)),
                      value: _emailQuarter,
                      items: List.generate(4, (i) => DropdownMenuItem(value: i + 1, child: Text("Quý ${i + 1}"))),
                      onChanged: (val) => setStateDialog(() => _emailQuarter = val!),
                    ),
                  
                  if (isStatistics) ...[
                    const SizedBox(height: 20),
                    const Text("Chọn nhân viên (Mặc định: Tất cả):", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 5),
                    Container(
                      height: 150,
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300)),
                      child: ListView.builder(
                        itemCount: _users.length,
                        itemBuilder: (context, index) {
                          final user = _users[index];
                          final isSelected = _selectedUserIds.contains(user.id);
                          return CheckboxListTile(
                            title: Text(user.name),
                            value: isSelected,
                            onChanged: (val) {
                              setStateDialog(() {
                                if (val == true) {
                                  _selectedUserIds.add(user.id);
                                } else {
                                  _selectedUserIds.remove(user.id);
                                }
                              });
                            },
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                          );
                        },
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),
                  Text(
                    isStatistics 
                      ? "Gửi báo cáo số ngày làm việc/đi trễ cho nhân viên."
                      : "Gửi phiếu lương chi tiết cho nhân viên.", 
                    style: const TextStyle(color: Colors.grey, fontSize: 12)
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                if (isStatistics) {
                   _performSendStatisticsEmail();
                } else {
                   _performSendPayrollEmail();
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1565C0)),
              child: const Text('Gửi Email', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
  
  // Gửi Email Lương
  Future<void> _performSendPayrollEmail() async {
    setState(() => _isLoading = true);
    try {
      int? week = (_emailPeriod == 'weekly') ? _emailWeek : null;
      int? quarter = (_emailPeriod == 'quarterly') ? _emailQuarter : null;
      
      if (_emailPeriod == 'monthly') {
         await _apiService.sendPayrollEmail(_emailMonth, _emailYear);
      } else {
         await _apiService.sendPayrollPeriodEmail(_emailPeriod, _emailYear, week: week, quarter: quarter);
      }

      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đã gửi email báo cáo lương $_emailPeriod thành công!'), backgroundColor: Colors.green));
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    }
    setState(() => _isLoading = false);
  }
  
  // Gửi Email Thống Kê
  Future<void> _performSendStatisticsEmail() async {
    setState(() => _isLoading = true);
    try {
      int? week = (_emailPeriod == 'weekly') ? _emailWeek : null;
      int? quarter = (_emailPeriod == 'quarterly') ? _emailQuarter : null;
      int? month = (_emailPeriod == 'monthly') ? _emailMonth : null;
      
      await _apiService.sendStatisticsEmail(
        period: _emailPeriod,
        year: _emailYear,
        week: week,
        month: month,
        quarter: quarter,
        userIds: _selectedUserIds.isNotEmpty ? _selectedUserIds : null
      );

      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đã gửi email thống kê $_emailPeriod thành công!'), backgroundColor: Colors.green));
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    }
    setState(() => _isLoading = false);
  }
  
  num _parseNum(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value;
    if (value is String) return num.tryParse(value) ?? 0;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Quản Lý Lương & Báo Cáo'),
        backgroundColor: Colors.white,
        elevation: 1,
        actions: [
          // Menu Gửi Email
          PopupMenuButton<String>(
            icon: const Icon(Icons.email_outlined, color: Color(0xFF1565C0)),
            onSelected: (val) {
               if (val == 'payroll') _showSendEmailDialog(isStatistics: false);
               if (val == 'statistics') _showSendEmailDialog(isStatistics: true);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'payroll', child: Row(children: [Icon(Icons.monetization_on, color: Colors.green), SizedBox(width: 10), Text("Gửi Báo Cáo Lương")])),
              const PopupMenuItem(value: 'statistics', child: Row(children: [Icon(Icons.bar_chart, color: Colors.blue), SizedBox(width: 10), Text("Gửi Báo Cáo Thống Kê")])),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF1565C0),
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: "Lương Tháng"),
            Tab(text: "Lương Tuần"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(), // Tránh swipe nhầm
        children: [
          // TAB 1: MONTHLY
          _buildPayrollList(isWeekly: false),
          // TAB 2: WEEKLY
          _buildPayrollList(isWeekly: true),
        ],
      ),
    );
  }
  
  Widget _buildPayrollList({required bool isWeekly}) {
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    
    return Column(
      children: [
        // Filter Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))]),
          child: Row(
            children: [
              if (!isWeekly) ...[
                 const Text("Tháng:", style: TextStyle(color: Colors.grey)),
                 const SizedBox(width: 10),
                 Expanded(
                    child: DropdownButton<int>(
                      isExpanded: true,
                      value: _selectedMonth,
                      items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text("Tháng ${i + 1}"))),
                      onChanged: (val) => setState(() => _selectedMonth = val!),
                    ),
                 ),
                 const SizedBox(width: 10),
                 DropdownButton<int>(
                    value: _selectedYear,
                    items: List.generate(5, (i) => DropdownMenuItem(value: DateTime.now().year - i, child: Text("${DateTime.now().year - i}"))),
                    onChanged: (val) => setState(() => _selectedYear = val!),
                 ),
              ] else ...[
                 const Text("Tuần:", style: TextStyle(color: Colors.grey)),
                 const SizedBox(width: 10),
                 Expanded(
                    child: DropdownButton<int>(
                      isExpanded: true,
                      value: _selectedWeek,
                      items: List.generate(53, (i) => DropdownMenuItem(value: i + 1, child: Text("Tuần ${i + 1}"))),
                      onChanged: (val) => setState(() => _selectedWeek = val!),
                    ),
                 ),
                 const SizedBox(width: 10),
                 DropdownButton<int>(
                    value: _selectedWeekYear,
                    items: List.generate(5, (i) => DropdownMenuItem(value: DateTime.now().year - i, child: Text("${DateTime.now().year - i}"))),
                    onChanged: (val) => setState(() => _selectedWeekYear = val!),
                 ),
              ],
              
              const SizedBox(width: 10),
              IconButton.filled(
                icon: const Icon(Icons.search, color: Colors.white),
                onPressed: isWeekly ? _loadWeeklyReport : _loadMonthlyReport,
                style: IconButton.styleFrom(backgroundColor: const Color(0xFF1565C0)),
              ),
            ],
          ),
        ),

        // List Data
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _reportData.isEmpty
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.receipt_long_outlined, size: 60, color: Colors.grey[300]), const SizedBox(height: 10), const Text("Không có dữ liệu.")]))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _reportData.length,
                      itemBuilder: (context, index) {
                        final employee = _reportData[index];
                        
                        final totalSalary = _parseNum(employee['total_salary']);
                        final hourlyRate = _parseNum(employee['hourly_rate']);
                        final totalHours = _parseNum(employee['total_work_hours']);
                        final workDays = _parseNum(employee['total_days_worked']); // Có thể null ở weekly report tùy backend trả về

                        return Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            leading: CircleAvatar(radius: 24, child: Text(employee['user_name']?[0] ?? '?')),
                            title: Text(employee['user_name'] ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(
                              'Lương: ${currencyFormat.format(totalSalary)}',
                              style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            children: [
                              Container(
                                color: Colors.grey.withOpacity(0.05),
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                                child: Column(
                                  children: [
                                    _detailRow("Lương/giờ:", currencyFormat.format(hourlyRate)),
                                    _detailRow("Tổng giờ làm:", "${totalHours.toStringAsFixed(2)} giờ"),
                                    if (!isWeekly) _detailRow("Số ngày công:", "$workDays ngày"), // Chỉ hiện ngày công ở tháng nếu muốn
                                  ],
                                ),
                              )
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        ],
      ),
    );
  }
}
