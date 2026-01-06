import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:nfc_manager/nfc_manager.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';
import '../../services/nfc_service.dart';
import '../../widgets/app_search_field.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final ApiService _apiService = ApiService();
  final NfcService _nfcService = NfcService();
  List<UserModel> _users = [];
  List<UserModel> _filteredUsers = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUsers();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    String query = _searchController.text.toLowerCase();
    setState(() {
      _filteredUsers = _users.where((user) {
        return user.name.toLowerCase().contains(query) ||
            user.email.toLowerCase().contains(query);
      }).toList();
    });
  }

  Future<void> _fetchUsers() async {
    setState(() => _isLoading = true);
    try {
      final users = await _apiService.getUsers();
      setState(() {
        _users = users;
        _filteredUsers = users;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi tải danh sách: ${e.toString()}')),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  // === MỚI: PHÁT HÀNH THẺ NFC (GHI NDEF) ===
  Future<void> _issueNfcPayload(int userId) async {
    try {
      if (!await NfcManager.instance.isAvailable()) {
        _showErrorDialog('Thiết bị không hỗ trợ NFC.');
        return;
      }
    } catch (e) {
      _showErrorDialog('Không thể kiểm tra NFC: $e');
      return;
    }

    String? payloadToWrite;
    try {
      final res = await _apiService.issueNfcPayload(userId);
      // Backend trả về: { status, message, data: { payload: "NCTNFC:v1:..." } }
      final data = res['data'];
      if (data is Map && data['payload'] is String) {
        payloadToWrite = data['payload'] as String;
      } else if (res['payload'] is String) {
        // fallback nếu backend trả payload ở root
        payloadToWrite = res['payload'] as String;
      }
    } catch (e) {
      _showErrorDialog('Lỗi lấy payload NFC: $e');
      return;
    }

    if (!mounted || payloadToWrite == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        title: Text('Ghi thẻ NFC (NDEF)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.nfc, size: 50, color: Colors.blue),
            SizedBox(height: 20),
            Text(
              'Đang chờ thẻ...',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Text('Vui lòng chạm thẻ NFC vào mặt sau thiết bị để ghi dữ liệu.'),
          ],
        ),
      ),
    );

    NfcManager.instance.startSession(
      pollingOptions: {NfcPollingOption.iso14443, NfcPollingOption.iso15693},
      onDiscovered: (NfcTag tag) async {
        try {
          await _nfcService.writeNdefTextToTag(tag, payloadToWrite!);

          if (mounted) {
            Navigator.pop(context);
            _showSuccessDialog('Đã ghi thẻ thành công!');
          }
          NfcManager.instance.stopSession();
        } catch (e) {
          if (mounted) {
            Navigator.pop(context);
            _showErrorDialog("Lỗi ghi thẻ: $e");
          }
          NfcManager.instance.stopSession(errorMessageIos: e.toString());
        }
      },
    );
  }

  // === ĐĂNG KÝ NFC (UID CŨ) ===
  Future<void> _registerNFC(int userId) async {
    try {
      if (!await NfcManager.instance.isAvailable()) {
        _showErrorDialog('Thiết bị không hỗ trợ NFC.');
        return;
      }
    } catch (e) {
      _showErrorDialog('Không thể kiểm tra NFC: $e');
      return;
    }

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        title: Text('Đăng ký thẻ NFC (UID)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text('Vui lòng quẹt thẻ NFC của nhân viên...'),
          ],
        ),
      ),
    );

    NfcManager.instance
        .startSession(
          pollingOptions: {
            NfcPollingOption.iso14443,
            NfcPollingOption.iso15693,
          },
          onDiscovered: (NfcTag tag) async {
            try {
              // nfc_manager ^4: tag.data là protected Object, không truy cập trực tiếp.
              // Dùng NfcService để lấy UID hex (AA:BB:..).
              final nfcCode = _nfcService.tryGetUidHexWithColons(tag);
              if (nfcCode != null) {
                await _apiService.updateUserNfcCode(userId, nfcCode);

                if (mounted) {
                  Navigator.pop(context);
                  _showSuccessDialog('Đã gán thẻ NFC ($nfcCode) thành công!');
                  _fetchUsers();
                }
              } else {
                throw 'Không tìm thấy ID thẻ. Hãy thử loại thẻ khác.';
              }
            } catch (e) {
              debugPrint("❌ NFC Error: $e");
              if (mounted) {
                Navigator.pop(context);
                _showErrorDialog("Lỗi đọc thẻ: $e");
              }
            } finally {
              NfcManager.instance.stopSession();
            }
          },
        )
        .catchError((e) {
          if (mounted) {
            Navigator.pop(context);
            _showErrorDialog('Lỗi NFC Session: $e');
          }
        });
  }

  void _showErrorDialog(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  void _showSuccessDialog(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.green),
      );
    }
  }

  // === MỚI: Toggle Active/Inactive ===
  Future<void> _toggleUserStatus(UserModel user) async {
    // Nếu đang active thì sẽ khóa, ngược lại mở khóa
    bool newStatus = !user.isActive;
    String? reason;

    if (!newStatus) {
      // Nếu sắp khóa -> hỏi lý do
      reason = await showDialog<String>(
        context: context,
        builder: (ctx) {
          final reasonController = TextEditingController();
          return AlertDialog(
            title: const Text('Khóa tài khoản?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Người dùng này sẽ không thể đăng nhập.'),
                const SizedBox(height: 10),
                TextField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Lý do (Tùy chọn)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, reasonController.text),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text(
                  'Khóa',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          );
        },
      );
      if (reason == null) return; // Hủy bỏ
    } else {
      // Xác nhận mở khóa
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Mở khóa tài khoản?'),
          content: const Text('Người dùng này sẽ có thể đăng nhập lại.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text(
                'Mở khóa',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    // Gọi API
    try {
      _showLoading();
      await _apiService.updateUserStatus(user.id, newStatus, reason: reason);
      Navigator.pop(context); // Tắt loading
      _showSuccessDialog(
        newStatus ? 'Đã mở khóa tài khoản' : 'Đã khóa tài khoản',
      );
      _fetchUsers();
    } catch (e) {
      Navigator.pop(context); // Tắt loading
      _showErrorDialog(e.toString());
    }
  }

  // === QUẢN LÝ USER: THÊM / SỬA / XÓA ===
  void _showUserDialog({UserModel? user}) {
    final bool isEditing = user != null;
    final nameController = TextEditingController(text: user?.name ?? '');
    final emailController = TextEditingController(text: user?.email ?? '');
    final phoneController = TextEditingController(text: user?.phone ?? '');
    final passwordController = TextEditingController();
    String selectedRole = user?.role ?? 'staff';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text(
            isEditing ? 'Sửa thông tin nhân viên' : 'Thêm nhân viên mới',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Họ và tên',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  enabled: !isEditing,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Số điện thoại',
                    prefixIcon: Icon(Icons.phone),
                  ),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Vai trò',
                    prefixIcon: Icon(Icons.security),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'admin', child: Text('Admin')),
                    DropdownMenuItem(value: 'manager', child: Text('Manager')),
                    DropdownMenuItem(value: 'staff', child: Text('Staff')),
                  ],
                  onChanged: (val) => setStateDialog(() => selectedRole = val!),
                ),
                const SizedBox(height: 10),
                if (!isEditing)
                  TextField(
                    controller: passwordController,
                    decoration: const InputDecoration(
                      labelText: 'Mật khẩu',
                      prefixIcon: Icon(Icons.lock),
                    ),
                    obscureText: true,
                  ),
                if (isEditing)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      'Để trống mật khẩu nếu không muốn thay đổi',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                if (isEditing)
                  TextField(
                    controller: passwordController,
                    decoration: const InputDecoration(
                      labelText: 'Mật khẩu mới (Tùy chọn)',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    obscureText: true,
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.isEmpty ||
                    emailController.text.isEmpty ||
                    (!isEditing && passwordController.text.isEmpty)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Vui lòng điền đầy đủ thông tin bắt buộc'),
                    ),
                  );
                  return;
                }

                final Map<String, dynamic> data = {
                  'name': nameController.text,
                  'email': emailController.text,
                  'phone': phoneController.text,
                  'role': selectedRole,
                };

                if (passwordController.text.isNotEmpty) {
                  data['password'] = passwordController.text;
                }

                if (!isEditing) data['hourly_rate'] = 25000;

                try {
                  Navigator.pop(ctx);
                  _showLoading();

                  if (isEditing) {
                    await _apiService.updateUser(user.id, data);
                    _showSuccessDialog('Cập nhật nhân viên thành công');
                  } else {
                    await _apiService.createUser(data);
                    _showSuccessDialog('Thêm nhân viên thành công');
                  }

                  _fetchUsers();
                } catch (e) {
                  Navigator.pop(context);
                  _showErrorDialog(e.toString());
                }
              },
              child: Text(isEditing ? 'Lưu thay đổi' : 'Thêm mới'),
            ),
          ],
        ),
      ),
    );
  }

  void _showLoading() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
  }

  void _deleteUser(int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa', style: TextStyle(color: Colors.red)),
        content: const Text(
          'Bạn có chắc chắn muốn xóa nhân viên này? Hành động này không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              _showLoading();
              try {
                await _apiService.deleteUser(id);
                Navigator.pop(context);
                _showSuccessDialog('Đã xóa nhân viên');
                _fetchUsers();
              } catch (e) {
                Navigator.pop(context);
                _showErrorDialog(e.toString());
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Xóa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // Helper: Màu sắc theo Role
  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return Colors.red.shade100;
      case 'manager':
        return Colors.blue.shade100;
      default:
        return Colors.grey.shade100;
    }
  }

  Color _getRoleTextColor(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return Colors.red.shade800;
      case 'manager':
        return Colors.blue.shade800;
      default:
        return Colors.grey.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      // backgroundColor cũ (giữ lại để đối chiếu, KHÔNG XOÁ):
      // backgroundColor: Colors.grey[50],
      backgroundColor: colorScheme.surface,
      body: Column(
        children: [
          // THANH TÌM KIẾM
          // UI cũ (giữ lại để đối chiếu, KHÔNG XOÁ):
          // Padding(
          //   padding: const EdgeInsets.all(16.0),
          //   child: TextField(
          //     controller: _searchController,
          //     decoration: InputDecoration(
          //       hintText: "Tìm theo tên hoặc email...",
          //       prefixIcon: const Icon(Icons.search),
          //       filled: true,
          //       fillColor: Colors.white,
          //       contentPadding: const EdgeInsets.symmetric(
          //         vertical: 0,
          //         horizontal: 20,
          //       ),
          //       border: OutlineInputBorder(
          //         borderRadius: BorderRadius.circular(30),
          //         borderSide: BorderSide.none,
          //       ),
          //       enabledBorder: OutlineInputBorder(
          //         borderRadius: BorderRadius.circular(30),
          //         borderSide: BorderSide(color: Colors.grey.shade200),
          //       ),
          //     ),
          //   ),
          // ),
          AppSearchField(
            controller: _searchController,
            hintText: 'Tìm theo tên hoặc email...',
          ),

          // DANH SÁCH USER
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredUsers.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.person_off_outlined,
                          size: 60,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "Không tìm thấy nhân viên nào",
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                    itemCount: _filteredUsers.length,
                    itemBuilder: (context, index) {
                      final user = _filteredUsers[index];
                      bool hasNfc =
                          user.nfcCode != null && user.nfcCode!.isNotEmpty;
                      // Nếu user bị khóa (isActive = false), hiển thị mờ đi hoặc style khác
                      final bool isLocked = !user.isActive;

                      return Opacity(
                        opacity: isLocked ? 0.6 : 1.0,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            // color cũ (giữ lại để đối chiếu, KHÔNG XOÁ):
                            // color: isLocked ? Colors.grey[200] : Colors.white,
                            color: isLocked
                                ? colorScheme.surfaceContainerHighest
                                : colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => _showUserDialog(user: user),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Row(
                                  children: [
                                    // AVATAR
                                    CircleAvatar(
                                      radius: 28,
                                      backgroundColor: isLocked
                                          ? Colors.grey
                                          : _getRoleColor(user.role),
                                      child: isLocked
                                          ? const Icon(
                                              Icons.lock,
                                              color: Colors.white,
                                            )
                                          : Text(
                                              user.name.isNotEmpty
                                                  ? user.name[0].toUpperCase()
                                                  : "?",
                                              style: TextStyle(
                                                color: _getRoleTextColor(
                                                  user.role,
                                                ),
                                                fontWeight: FontWeight.bold,
                                                fontSize: 20,
                                              ),
                                            ),
                                    ),
                                    const SizedBox(width: 16),

                                    // INFO
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  user.name,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              // Role Badge
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: _getRoleColor(
                                                    user.role,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  user.role.toUpperCase(),
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: _getRoleTextColor(
                                                      user.role,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            user.email,
                                            style: TextStyle(
                                              color: Colors.grey[600],
                                              fontSize: 13,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 8),

                                          // NFC CHIP & STATUS
                                          Row(
                                            children: [
                                              // NFC Badge
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: hasNfc
                                                      ? Colors.green
                                                            .withOpacity(0.1)
                                                      : Colors.orange
                                                            .withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  border: Border.all(
                                                    color: hasNfc
                                                        ? Colors.green
                                                              .withOpacity(0.3)
                                                        : Colors.orange
                                                              .withOpacity(0.3),
                                                    width: 1,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      hasNfc
                                                          ? Icons.nfc
                                                          : Icons.nfc_outlined,
                                                      size: 14,
                                                      color: hasNfc
                                                          ? Colors.green[700]
                                                          : Colors.orange[800],
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      hasNfc
                                                          ? "Đã có thẻ"
                                                          : "Chưa thẻ",
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: hasNfc
                                                            ? Colors.green[800]
                                                            : Colors
                                                                  .orange[900],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),

                                              const SizedBox(width: 8),

                                              // Active/Locked Badge
                                              if (isLocked)
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 4,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.red
                                                        .withOpacity(0.1),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          20,
                                                        ),
                                                    border: Border.all(
                                                      color: Colors.red
                                                          .withOpacity(0.3),
                                                    ),
                                                  ),
                                                  child: const Text(
                                                    "Đã khóa",
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),

                                    // MENU BUTTON
                                    PopupMenuButton<String>(
                                      icon: const Icon(
                                        Icons.more_vert,
                                        color: Colors.grey,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      itemBuilder: (context) => [
                                        const PopupMenuItem(
                                          value: 'edit',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.edit,
                                                size: 20,
                                                color: Colors.blue,
                                              ),
                                              SizedBox(width: 10),
                                              Text('Sửa thông tin'),
                                            ],
                                          ),
                                        ),
                                        // Menu Item cho khóa/mở khóa
                                        PopupMenuItem(
                                          value: 'toggle_status',
                                          child: Row(
                                            children: [
                                              Icon(
                                                isLocked
                                                    ? Icons.lock_open
                                                    : Icons.lock,
                                                size: 20,
                                                color: isLocked
                                                    ? Colors.green
                                                    : Colors.orange,
                                              ),
                                              const SizedBox(width: 10),
                                              Text(
                                                isLocked
                                                    ? 'Mở khóa tài khoản'
                                                    : 'Khóa tài khoản',
                                              ),
                                            ],
                                          ),
                                        ),
                                        const PopupMenuDivider(),
                                        // Menu Item cho Đăng ký UID cũ
                                        const PopupMenuItem(
                                          value: 'register_nfc_uid',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.nfc,
                                                size: 20,
                                                color: Colors.grey,
                                              ),
                                              SizedBox(width: 10),
                                              Text('Đăng ký NFC (UID)'),
                                            ],
                                          ),
                                        ),
                                        // Menu Item cho Ghi thẻ NDEF mới
                                        const PopupMenuItem(
                                          value: 'issue_nfc_payload',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.nfc,
                                                size: 20,
                                                color: Colors.purple,
                                              ),
                                              SizedBox(width: 10),
                                              Text(
                                                'Ghi thẻ (NDEF)',
                                                style: TextStyle(
                                                  color: Colors.purple,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const PopupMenuDivider(),
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.delete,
                                                size: 20,
                                                color: Colors.red,
                                              ),
                                              SizedBox(width: 10),
                                              Text(
                                                'Xóa nhân viên',
                                                style: TextStyle(
                                                  color: Colors.red,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      onSelected: (value) {
                                        if (value == 'edit')
                                          _showUserDialog(user: user);
                                        if (value == 'toggle_status')
                                          _toggleUserStatus(user);
                                        if (value == 'delete')
                                          _deleteUser(user.id);
                                        if (value == 'register_nfc_uid')
                                          _registerNFC(user.id);
                                        if (value == 'issue_nfc_payload')
                                          _issueNfcPayload(user.id);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _showUserDialog(),
        // backgroundColor cũ (giữ lại để đối chiếu, KHÔNG XOÁ):
        // backgroundColor: const Color(0xFF1565C0),
        backgroundColor: colorScheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          "Thêm Nhân Viên",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
