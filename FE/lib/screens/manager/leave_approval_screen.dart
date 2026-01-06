import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/leave_request_model.dart';
import '../../services/api_service.dart';

class LeaveApprovalScreen extends StatefulWidget {
  const LeaveApprovalScreen({super.key});

  @override
  State<LeaveApprovalScreen> createState() => _LeaveApprovalScreenState();
}

class _LeaveApprovalScreenState extends State<LeaveApprovalScreen> with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  List<LeaveRequestModel> _leaves = [];
  bool _isLoading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchLeaves();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchLeaves() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.getLeaves();
      setState(() {
        _leaves = data;
        _isLoading = false;
      });
    } catch (e) {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(int id, String status) async {
    final noteController = TextEditingController();
    final isApprove = status == 'approved';
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isApprove ? 'Duyệt Đơn Này?' : 'Từ Chối Đơn Này?',
          style: TextStyle(color: isApprove ? Colors.green : Colors.red, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(isApprove 
              ? "Bạn xác nhận cho phép nhân viên này nghỉ phép?" 
              : "Vui lòng nhập lý do từ chối (bắt buộc nếu có)."),
            const SizedBox(height: 15),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Ghi chú / Lý do',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: isApprove ? Colors.green : Colors.red),
            child: const Text('Xác nhận', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _apiService.updateLeaveStatus(id, status, noteController.text);
      _fetchLeaves();
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(isApprove ? "Đã duyệt đơn thành công" : "Đã từ chối đơn"),
        backgroundColor: isApprove ? Colors.green : Colors.orange,
      ));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    }
  }

  List<LeaveRequestModel> _filterLeaves(String status) {
    return _leaves.where((l) => l.status == status).toList();
  }

  Widget _buildLeaveList(List<LeaveRequestModel> list) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_turned_in_outlined, size: 60, color: Colors.grey[300]),
            const SizedBox(height: 10),
            Text("Không có dữ liệu", style: TextStyle(color: Colors.grey[500])),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: list.length,
      itemBuilder: (ctx, i) {
        final item = list[i];
        final isPending = item.status == 'pending';
        Color statusColor = isPending ? Colors.orange : (item.status == 'approved' ? Colors.green : Colors.red);
        String statusText = isPending ? "Chờ duyệt" : (item.status == 'approved' ? "Đã duyệt" : "Đã từ chối");

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.blue.shade100,
                      child: Text(item.user?.name != null ? item.user!.name[0] : "?", style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.user?.name ?? 'Không rõ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(item.type, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                      child: Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12)),
                    )
                  ],
                ),
                const Divider(height: 24),
                
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Lý do:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text(item.reason, style: TextStyle(color: Colors.grey[800])),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text("Thời gian:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text("${item.startDate}\n➔ ${item.endDate}", textAlign: TextAlign.right, style: TextStyle(color: Colors.grey[800], fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),

                if (isPending) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _updateStatus(item.id, 'rejected'),
                          icon: const Icon(Icons.close, size: 18),
                          label: const Text("Từ chối"),
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _updateStatus(item.id, 'approved'),
                          icon: const Icon(Icons.check, size: 18, color: Colors.white),
                          label: const Text("Duyệt", style: TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                        ),
                      ),
                    ],
                  )
                ]
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      // Xóa AppBar vì đã có ở AdminDashboard
      // Sử dụng Column để chứa TabBar và TabBarView
      body: Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: const Color(0xFF1565C0),
              unselectedLabelColor: Colors.grey,
              indicatorColor: const Color(0xFF1565C0),
              tabs: const [
                Tab(text: "Chờ duyệt"),
                Tab(text: "Đã duyệt"),
                Tab(text: "Từ chối"),
              ],
            ),
          ),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildLeaveList(_filterLeaves('pending')),
                    _buildLeaveList(_filterLeaves('approved')),
                    _buildLeaveList(_filterLeaves('rejected')),
                  ],
                ),
          ),
        ],
      ),
    );
  }
}
