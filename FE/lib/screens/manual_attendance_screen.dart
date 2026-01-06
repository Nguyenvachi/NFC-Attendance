import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class ManualAttendanceScreen extends StatefulWidget {
  const ManualAttendanceScreen({super.key});

  @override
  State<ManualAttendanceScreen> createState() => _ManualAttendanceScreenState();
}

class _ManualAttendanceScreenState extends State<ManualAttendanceScreen> {
  final ApiService _apiService = ApiService();
  List<UserModel> _users = [];
  UserModel? _selectedUser;
  DateTime _checkInTime = DateTime.now();
  DateTime? _checkOutTime;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      final users = await _apiService.getUsers();
      setState(() {
        _users = users;
        _isLoading = false;
      });
    } catch (e) {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submit() async {
    if (_selectedUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng chọn nhân viên')));
      return;
    }
    
    setState(() => _isLoading = true);
    try {
      await _apiService.manualAttendance({
        'user_id': _selectedUser!.id,
        'check_in': _checkInTime.toIso8601String(),
        'check_out': _checkOutTime?.toIso8601String(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chấm công thủ công thành công!'), backgroundColor: Colors.green));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chấm Công Thủ Công')),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // User Selector
                  DropdownButtonFormField<UserModel>(
                    value: _selectedUser,
                    decoration: const InputDecoration(labelText: 'Chọn nhân viên', border: OutlineInputBorder()),
                    items: _users.map((user) => DropdownMenuItem(value: user, child: Text(user.name))).toList(),
                    onChanged: (val) => setState(() => _selectedUser = val),
                  ),
                  const SizedBox(height: 20),
                  
                  // Check-in Time
                  ListTile(
                    title: const Text('Giờ vào (Check-in)'),
                    subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(_checkInTime)),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: () async {
                      DateTime? date = await showDatePicker(context: context, initialDate: _checkInTime, firstDate: DateTime(2020), lastDate: DateTime(2030));
                      if (date == null) return;
                      TimeOfDay? time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_checkInTime));
                      if (time == null) return;
                      setState(() {
                        _checkInTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                      });
                    },
                  ),
                  
                  // Check-out Time
                  ListTile(
                    title: const Text('Giờ ra (Check-out)'),
                    subtitle: Text(_checkOutTime == null ? 'Chưa có' : DateFormat('dd/MM/yyyy HH:mm').format(_checkOutTime!)),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: () async {
                      DateTime? date = await showDatePicker(context: context, initialDate: _checkOutTime ?? _checkInTime, firstDate: DateTime(2020), lastDate: DateTime(2030));
                      if (date == null) return;
                      TimeOfDay? time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_checkOutTime ?? _checkInTime));
                      if (time == null) return;
                      setState(() {
                        _checkOutTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                      });
                    },
                  ),
                  const SizedBox(height: 30),
                  
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      child: const Text('LƯU CHẤM CÔNG'),
                    ),
                  )
                ],
              ),
            ),
    );
  }
}
