import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/report_model.dart';
import '../../services/api_service.dart';

class MyReportScreen extends StatefulWidget {
  const MyReportScreen({super.key});

  @override
  State<MyReportScreen> createState() => _MyReportScreenState();
}

class _MyReportScreenState extends State<MyReportScreen> with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  // Dùng BaseReportModel thay vì MonthlyReportModel
  BaseReportModel? _report;
  bool _isLoading = true;
  late TabController _tabController;

  // Cấu hình lương giả lập (Frontend Config)
  final double dailySalary = 500000; // 500k/ngày
  final double latePenalty = 50000;  // Phạt 50k/lần muộn
  
  // Bộ lọc thời gian
  String _reportType = 'monthly'; // monthly, weekly, quarterly, yearly
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  int _selectedWeek = 1; // Tuần hiện tại (tính sơ bộ)
  int _selectedQuarter = 1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Tính tuần hiện tại
    _selectedWeek = _getCurrentWeek(DateTime.now());
    _selectedQuarter = ((DateTime.now().month - 1) / 3).floor() + 1;
    _fetchReport();
  }
  
  int _getCurrentWeek(DateTime date) {
    // Cách tính tuần đơn giản: ngày trong năm / 7
    int dayOfYear = int.parse(DateFormat("D").format(date));
    return ((dayOfYear - date.weekday + 10) / 7).floor();
  }

  Future<void> _fetchReport() async {
    setState(() => _isLoading = true);
    try {
      dynamic data;
      // Gọi API tương ứng với loại báo cáo
      if (_reportType == 'monthly') {
        data = await _apiService.getMonthlyReport(_selectedMonth, _selectedYear);
      } else if (_reportType == 'weekly') {
        final res = await _apiService.getWeeklyReport(_selectedWeek, _selectedYear);
        data = res;
      } else if (_reportType == 'quarterly') {
        final res = await _apiService.getQuarterlyReport(_selectedQuarter, _selectedYear);
        data = res;
      } else if (_reportType == 'yearly') {
        final res = await _apiService.getYearlyReport(_selectedYear);
        data = res;
      }

      if (mounted) {
        setState(() {
          _report = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching report: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // FILTER SECTION
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              // Chọn loại báo cáo
              Row(
                children: [
                  const Text("Loại báo cáo: ", style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _reportType,
                      underline: Container(height: 1, color: Colors.blue),
                      items: const [
                        DropdownMenuItem(value: 'weekly', child: Text("Theo Tuần")),
                        DropdownMenuItem(value: 'monthly', child: Text("Theo Tháng")),
                        DropdownMenuItem(value: 'quarterly', child: Text("Theo Quý")),
                        DropdownMenuItem(value: 'yearly', child: Text("Theo Năm")),
                      ],
                      onChanged: (val) {
                        setState(() {
                          _reportType = val!;
                          _fetchReport();
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              
              // Bộ lọc thời gian (thay đổi tùy loại)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    // YEAR SELECTOR (Luôn hiện)
                    DropdownButton<int>(
                      value: _selectedYear,
                      items: List.generate(5, (i) => DropdownMenuItem(value: DateTime.now().year - i, child: Text("${DateTime.now().year - i}"))),
                      onChanged: (val) => setState(() { _selectedYear = val!; _fetchReport(); }),
                    ),
                    const SizedBox(width: 10),
                    
                    // MONTH SELECTOR
                    if (_reportType == 'monthly')
                      DropdownButton<int>(
                        value: _selectedMonth,
                        items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text("Tháng ${i + 1}"))),
                        onChanged: (val) => setState(() { _selectedMonth = val!; _fetchReport(); }),
                      ),

                    // WEEK SELECTOR
                    if (_reportType == 'weekly')
                      DropdownButton<int>(
                        value: _selectedWeek,
                        // Giả sử 1 năm có 53 tuần
                        items: List.generate(53, (i) => DropdownMenuItem(value: i + 1, child: Text("Tuần ${i + 1}"))),
                        onChanged: (val) => setState(() { _selectedWeek = val!; _fetchReport(); }),
                      ),
                      
                    // QUARTER SELECTOR
                    if (_reportType == 'quarterly')
                      DropdownButton<int>(
                        value: _selectedQuarter,
                        items: List.generate(4, (i) => DropdownMenuItem(value: i + 1, child: Text("Quý ${i + 1}"))),
                        onChanged: (val) => setState(() { _selectedQuarter = val!; _fetchReport(); }),
                      ),
                      
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: _fetchReport,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1565C0),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        minimumSize: const Size(0, 36)
                      ),
                      child: const Text("Xem", style: TextStyle(color: Colors.white)),
                    )
                  ],
                ),
              )
            ],
          ),
        ),
        
        // TAB BAR
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: const Color(0xFF1565C0),
            unselectedLabelColor: Colors.grey,
            indicatorColor: const Color(0xFF1565C0),
            tabs: const [
              Tab(text: "Bảng Công"),
              Tab(text: "Phiếu Lương (Tạm tính)"),
            ],
          ),
        ),
        
        // CONTENT
        Expanded(
          child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : _report == null 
                  ? const Center(child: Text("Không có dữ liệu"))
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildTimeSheetTab(),
                        _buildPayslipTab(),
                      ],
                    ),
        ),
      ],
    );
  }

  // TAB 1: BẢNG CÔNG
  Widget _buildTimeSheetTab() {
    return RefreshIndicator(
      onRefresh: _fetchReport,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Hiển thị Range nếu có (tuần/quý)
          if (_report?.meta?.range != null)
             Padding(
               padding: const EdgeInsets.only(bottom: 10),
               child: Center(child: Text("Thời gian: ${_report!.meta!.range}", style: TextStyle(color: Colors.grey[700], fontStyle: FontStyle.italic))),
             ),
          
          // Thống kê nhanh
          Row(
            children: [
              Expanded(child: _statCard("Ngày công", "${_report!.totalWorkDays}", Colors.blue, Icons.work)),
              const SizedBox(width: 10),
              Expanded(child: _statCard("Đi muộn", "${_report!.lateDays}", Colors.orange, Icons.warning)),
            ],
          ),
          const SizedBox(height: 20),
          const Text("Chi tiết chấm công", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          
          if (_report!.details.isEmpty)
             const Padding(padding: EdgeInsets.all(20), child: Center(child: Text("Chưa có dữ liệu chấm công"))),

          // Danh sách chi tiết
          ..._report!.details.map((d) {
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: d.isLate ? Colors.orange.shade50 : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(d.isLate ? Icons.history : Icons.check, color: d.isLate ? Colors.orange : Colors.green),
                ),
                title: Text(d.date), // Backend trả về string date format sẵn hoặc raw
                subtitle: Text("Vào: ${d.checkIn}${d.checkOut != null ? ' - Ra: ${d.checkOut}' : ''} (Ca: ${d.shiftStart})"),
                trailing: d.isLate 
                    ? Text("-${d.lateMinutes}p", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))
                    : const Text("Đủ công", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
              ),
            );
          }).toList()
        ],
      ),
    );
  }

  // TAB 2: PHIẾU LƯƠNG
  Widget _buildPayslipTab() {
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final double grossSalary = _report!.totalWorkDays * dailySalary;
    final double totalPenalty = _report!.lateDays * latePenalty;
    final double netSalary = grossSalary - totalPenalty;

    String periodText = "";
    if (_reportType == 'monthly') periodText = "Tháng $_selectedMonth/$_selectedYear";
    else if (_reportType == 'weekly') periodText = "Tuần $_selectedWeek - $_selectedYear";
    else if (_reportType == 'quarterly') periodText = "Quý $_selectedQuarter/$_selectedYear";
    else periodText = "Năm $_selectedYear";

    return RefreshIndicator(
      onRefresh: _fetchReport,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF0D47A1)]),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 5))],
              ),
              child: Column(
                children: [
                  const Text("THỰC LĨNH (TẠM TÍNH)", style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 10),
                  Text(currencyFormat.format(netSalary), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                  const Divider(color: Colors.white24, height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Kỳ lương:", style: TextStyle(color: Colors.white)),
                      Text(periodText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Chi tiết thu nhập", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),
                    _salaryRow("Công chuẩn (${_report!.totalWorkDays} ngày)", currencyFormat.format(grossSalary), isPlus: true),
                    const Divider(),
                    _salaryRow("Phạt đi muộn (${_report!.lateDays} lần)", currencyFormat.format(totalPenalty), isPlus: false),
                    const Divider(),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Tổng cộng", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(currencyFormat.format(netSalary), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1565C0))),
                      ],
                    )
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text("* Số liệu chỉ mang tính chất tham khảo dựa trên chấm công.", style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey))
          ],
        ),
      ),
    );
  }

  Widget _salaryRow(String label, String value, {required bool isPlus}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            "${isPlus ? '+' : '-'}$value", 
            style: TextStyle(color: isPlus ? Colors.green : Colors.red, fontWeight: FontWeight.bold)
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, MaterialColor color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.shade100),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color.shade800)),
          Text(label, style: TextStyle(color: color.shade600)),
        ],
      ),
    );
  }
}
