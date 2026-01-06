import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'manager/shift_management_screen.dart';
import 'manager/leave_approval_screen.dart';
import 'two_factor_setup_screen.dart'; // MỚI

class ManagerDashboard extends StatefulWidget {
  const ManagerDashboard({super.key});

  @override
  State<ManagerDashboard> createState() => _ManagerDashboardState();
}

class _ManagerDashboardState extends State<ManagerDashboard> {
  int _currentIndex = 0;
  
  // TAB 3: BÁO CÁO
  Widget _buildReportTab() {
    final ApiService api = ApiService();
    return FutureBuilder<Map<String, dynamic>>(
      future: api.getTodayReport(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Text("Lỗi: ${snapshot.error}"));
        
        final data = snapshot.data!;
        final absentList = data['absent_list'] as List;
        final int total = data['total_staff'];
        final int attended = data['attended'];
        final int absent = data['absent'];
        final double attendanceRate = total > 0 ? attended / total : 0.0;

        return RefreshIndicator(
          onRefresh: () async { setState(() {}); },
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Text("Tỷ lệ đi làm hôm nay", style: TextStyle(fontSize: 16, color: Colors.grey)),
                      const SizedBox(height: 10),
                      Text("${(attendanceRate * 100).toInt()}%", style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: attendanceRate,
                          minHeight: 15,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF1565C0)),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _statItem("Tổng NV", "$total", Colors.black),
                          _statItem("Có mặt", "$attended", Colors.green),
                          _statItem("Vắng", "$absent", Colors.red),
                        ],
                      )
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 25),
              const Text("Danh sách vắng mặt", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              
              if (absentList.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 10),
                      Text("Tuyệt vời! Hôm nay đủ quân số.", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    ],
                  ),
                )
              else
                ...absentList.map((u) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.red.shade100,
                      child: Text(u['name'][0], style: const TextStyle(color: Colors.red)),
                    ),
                    title: Text(u['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(u['email']),
                    trailing: IconButton(
                      icon: const Icon(Icons.phone, color: Colors.green),
                      onPressed: () {
                         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gọi cho ${u['name']}...")));
                      },
                    ),
                  ),
                )).toList()
            ],
          ),
        );
      },
    );
  }

  Widget _statItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      const ShiftManagementScreen(),
      const LeaveApprovalScreen(),
      _buildReportTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentIndex == 0 ? "Quản Lý Ca" : (_currentIndex == 1 ? "Duyệt Đơn" : "Báo Cáo Ngày")),
        actions: [
          IconButton(
            icon: const Icon(Icons.security),
            tooltip: "Cài đặt 2FA",
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const TwoFactorSetupScreen()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().logout();
              if(!mounted) return;
              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
            },
          )
        ],
      ),
      body: tabs[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (idx) => setState(() => _currentIndex = idx),
        selectedItemColor: const Color(0xFF1565C0),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month), label: "Ca làm"),
          BottomNavigationBarItem(icon: Icon(Icons.approval), label: "Duyệt đơn"),
          BottomNavigationBarItem(icon: Icon(Icons.pie_chart), label: "Báo cáo"),
        ],
      ),
    );
  }
}
