import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/user_model.dart'; // Cần để parse user
import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'admin/user_management_screen.dart';
import 'manager/shift_management_screen.dart';
import 'manager/leave_approval_screen.dart';
import 'two_factor_setup_screen.dart';
import 'payroll_screen.dart';
import 'manual_attendance_screen.dart';
import 'admin/attendance_proofs_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _currentIndex = 3; // Bắt đầu ở tab Báo cáo

  // === GIAO DIỆN MỚI CHO TAB BÁO CÁO ===
  Widget _buildAdminAnalyticsTab() {
    final api = ApiService();

    return RefreshIndicator(
      onRefresh: () async => setState(() {}),
      child: FutureBuilder<List<dynamic>>(
        // Gộp các API call vào một Future.wait
        future: Future.wait([api.getTodayReport(), api.getUsers()]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return Center(child: Text("Lỗi tải dữ liệu: ${snapshot.error}"));
          }

          // Bóc tách dữ liệu
          final Map<String, dynamic> todayReport = snapshot.data![0];
          final List<UserModel> users = snapshot.data![1];

          final int attended = todayReport['attended'] ?? 0;
          final int absent = todayReport['absent'] ?? 0;
          final int totalStaffToday =
              todayReport['total_staff'] ?? (attended + absent);
          final double attendancePercentage = totalStaffToday > 0
              ? (attended / totalStaffToday)
              : 0;

          final int adminCount = users.where((u) => u.role == 'admin').length;
          final int managerCount = users
              .where((u) => u.role == 'manager')
              .length;
          final int staffCount = users.where((u) => u.role == 'staff').length;

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              // --- Header ---
              const Text(
                "Dashboard Quản Trị",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              Text(
                DateFormat('EEEE, dd MMMM, yyyy', 'vi').format(DateTime.now()),
                style: TextStyle(color: Colors.grey[600], fontSize: 16),
              ),
              const SizedBox(height: 24),

              // --- Lối tắt nhanh ---
              Text(
                "Lối Tắt Nhanh",
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _quickActionButton(
                      context,
                      "Báo Cáo Lương",
                      Icons.payments_outlined,
                      Colors.purple,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PayrollScreen(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _quickActionButton(
                      context,
                      "Chấm Công Bù",
                      Icons.edit_calendar_outlined,
                      Colors.teal,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ManualAttendanceScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // BỔ SUNG: Ảnh xác thực chống gian lận
              _quickActionButton(
                context,
                "Ảnh Xác Thực",
                Icons.photo_camera_back_outlined,
                Colors.indigo,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AttendanceProofsScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // --- Thống kê trong ngày ---
              Text(
                "Tổng Quan Hôm Nay",
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              _buildTodayOverviewCard(
                attended,
                totalStaffToday,
                attendancePercentage,
              ),
              const SizedBox(height: 24),

              // --- Cơ cấu nhân sự ---
              Text(
                "Cơ Cấu Nhân Sự",
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              GridView(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.5,
                ),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildStatCard(
                    "Tổng Nhân Viên",
                    users.length.toString(),
                    Icons.people_alt_outlined,
                    Colors.blue,
                  ),
                  _buildStatCard(
                    "Admin",
                    adminCount.toString(),
                    Icons.shield_outlined,
                    Colors.red,
                  ),
                  _buildStatCard(
                    "Manager",
                    managerCount.toString(),
                    Icons.supervisor_account_outlined,
                    Colors.orange,
                  ),
                  _buildStatCard(
                    "Staff",
                    staffCount.toString(),
                    Icons.badge_outlined,
                    Colors.green,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  // Widget con cho các Card thống kê
  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(title, style: TextStyle(color: color.withOpacity(0.8))),
            ],
          ),
        ],
      ),
    );
  }

  // Widget con cho Lối tắt
  Widget _quickActionButton(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  // Widget con cho card tổng quan hôm nay
  Widget _buildTodayOverviewCard(int attended, int total, double percentage) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Colors.blueAccent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Tỷ Lệ Chấm Công",
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                attended.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                " / ",
                style: TextStyle(color: Colors.white54, fontSize: 32),
              ),
              Text(
                total.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w300,
                ),
              ),
              const SizedBox(width: 8),
              const Text("nhân viên", style: TextStyle(color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 12,
              backgroundColor: Colors.white.withOpacity(0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.bottomRight,
            child: Text(
              "${(percentage * 100).toStringAsFixed(0)}%",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      const UserManagementScreen(),
      const ShiftManagementScreen(),
      const LeaveApprovalScreen(),
      _buildAdminAnalyticsTab(), // Tab báo cáo đã được làm mới
    ];
    final List<String> titles = [
      "Quản Lý Nhân Sự",
      "Quản Lý Ca",
      "Duyệt Đơn Từ",
      "Dashboard Quản Trị",
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[_currentIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: const Icon(Icons.security),
            tooltip: "Cài đặt 2FA",
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TwoFactorSetupScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.red),
            tooltip: "Đăng xuất",
            onPressed: () async {
              await AuthService().logout();
              if (mounted)
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: tabs,
      ), // Dùng IndexedStack để giữ trạng thái các tab
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (idx) => setState(() => _currentIndex = idx),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF1565C0),
        unselectedItemColor: Colors.grey[600],
        backgroundColor: Colors.white,
        elevation: 5,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.people_alt_outlined),
            activeIcon: Icon(Icons.people_alt),
            label: "Nhân sự",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            activeIcon: Icon(Icons.calendar_month),
            label: "Ca làm",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.approval_outlined),
            activeIcon: Icon(Icons.approval),
            label: "Duyệt đơn",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            activeIcon: Icon(Icons.bar_chart),
            label: "Báo cáo",
          ),
        ],
      ),
    );
  }
}
