import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';

class AttendanceProofsScreen extends StatefulWidget {
  const AttendanceProofsScreen({super.key});

  @override
  State<AttendanceProofsScreen> createState() => _AttendanceProofsScreenState();
}

class _AttendanceProofsScreenState extends State<AttendanceProofsScreen> {
  final ApiService _api = ApiService();
  StreamSubscription<Map<String, dynamic>>? _sub;
  Timer? _refreshDebounce;
  Timer? _reconnectTimer;
  Timer? _pollTimer;
  bool _disposed = false;
  int _lastId = 0;
  bool _streamStarted = false;
  late Future<List<Map<String, dynamic>>> _future;

  // Mặc định dùng polling để tránh nghẽn khi backend chạy kiểu single-connection.
  // Nếu bạn chạy BE qua Nginx/Apache/Octane (nhiều connection), có thể bật SSE bằng:
  // `--dart-define=ENABLE_PROOF_SSE=true`
  static const bool _enableSse = bool.fromEnvironment(
    'ENABLE_PROOF_SSE',
    defaultValue: false,
  );

  String _labelMethod(String raw) {
    switch (raw.toLowerCase()) {
      case 'nfc':
        return 'NFC';
      case 'qr':
        return 'QR';
      case 'biometric':
        return 'Sinh trắc';
      default:
        return raw.isEmpty ? 'Không rõ' : raw;
    }
  }

  String _labelAction(String raw) {
    final v = raw.toLowerCase();
    if (v == 'check_in' || v == 'checkin') return 'Check-in';
    if (v == 'check_out' || v == 'checkout') return 'Check-out';
    return raw.isEmpty ? 'Không rõ' : raw;
  }

  String _formatCapturedAt(String capturedAt) {
    if (capturedAt.trim().isEmpty) return '';
    try {
      final dt = DateTime.parse(capturedAt).toLocal();
      return DateFormat('HH:mm:ss dd/MM', 'vi').format(dt);
    } catch (_) {
      return capturedAt;
    }
  }

  String _resolveImageUrl(String raw) {
    final u = raw.trim();
    if (u.isEmpty) return u;

    // Base host từ ApiService.baseUrl: http://host:port/api -> http://host:port
    final base = Uri.tryParse(ApiService.baseUrl);
    final baseHost = (base == null)
        ? ''
        : '${base.scheme}://${base.host}${base.hasPort ? ':${base.port}' : ''}';

    final parsed = Uri.tryParse(u);

    // Nếu là relative /storage/... thì ghép vào host hiện tại.
    if (u.startsWith('/') && baseHost.isNotEmpty) {
      return baseHost + u;
    }

    // Nếu BE lỡ trả localhost/127.0.0.1/0.0.0.0 thì thay bằng host thật từ baseUrl.
    if (parsed != null && parsed.hasScheme && baseHost.isNotEmpty) {
      final h = parsed.host;
      if (h == 'localhost' || h == '127.0.0.1' || h == '0.0.0.0') {
        return baseHost +
            parsed.path +
            (parsed.hasQuery ? '?${parsed.query}' : '');
      }
    }

    return u;
  }

  void _showProofDetail(Map<String, dynamic> it) {
    final proofId = it['id'];
    final userId = it['user_id'];
    final attendanceId = it['attendance_id'];

    final rawUserName = (it['user_name'] ?? '').toString();
    final action = (it['action'] ?? '').toString();
    final method = (it['method'] ?? '').toString();
    final capturedAt = (it['captured_at'] ?? '').toString();
    final imageUrl = _resolveImageUrl((it['image_url'] ?? '').toString());

    final displayName = (rawUserName.trim().isEmpty)
        ? (userId is int ? 'User #$userId' : 'Unknown')
        : rawUserName;

    final methodLabel = _labelMethod(method);
    final actionLabel = _labelAction(action);
    final timeLabel = _formatCapturedAt(capturedAt);

    final subtitleParts = <String>[methodLabel, actionLabel];
    if (timeLabel.isNotEmpty) subtitleParts.add(timeLabel);
    final subtitle = subtitleParts.join(' • ');

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      displayName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: TextStyle(color: Colors.grey[700])),
              const SizedBox(height: 6),
              Text(
                'Proof #${proofId ?? '-'} • user_id: ${userId ?? '-'} • attendance_id: ${attendanceId ?? '-'}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              const SizedBox(height: 12),
              if (imageUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 4 / 5,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      loadingBuilder: (context, child, loading) {
                        if (loading == null) return child;
                        return Container(
                          color: Colors.grey.shade200,
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      },
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.grey.shade200,
                        child: const Center(child: Text('Không tải được ảnh')),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  height: 180,
                  color: Colors.grey.shade200,
                  child: const Center(child: Text('Không có URL ảnh')),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final res = await _api.getAttendanceProofs(perPage: 30);
    final data = res['data'];

    // BE trả paginate object: { data: { data: [..items..], ... } }
    final inner = (data is Map) ? data['data'] : null;
    if (inner is List) {
      final items = inner
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      int maxId = _lastId;
      for (final it in items) {
        final id = it['id'];
        if (id is int && id > maxId) maxId = id;
      }
      _lastId = maxId;

      return items;
    }
    return <Map<String, dynamic>>[];
  }

  @override
  void initState() {
    super.initState();
    _future = _load();

    // Polling nhẹ để UI tự cập nhật (an toàn với `php artisan serve`).
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_disposed) return;
      _reload();
    });
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  void _ensureStreamStarted() {
    if (_streamStarted || _disposed) return;
    _streamStarted = true;
    // Chạy sau frame để tránh đụng request list đồng thời (php artisan serve dễ nghẽn).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed) return;
      _startStream();
    });
  }

  void _startStream() {
    _reconnectTimer?.cancel();
    _sub?.cancel();

    _sub = _api
        .attendanceProofStream(sinceId: _lastId, timeoutSeconds: 60)
        .listen(
          (event) {
            final id = event['id'];
            if (id is int && id > _lastId) {
              _lastId = id;
            }
            _scheduleRefresh();
          },
          onError: (_) {
            if (_disposed) return;
            _reconnectTimer?.cancel();
            _reconnectTimer = Timer(const Duration(seconds: 3), _startStream);
          },
          onDone: () {
            if (_disposed) return;
            _reconnectTimer = Timer(const Duration(seconds: 3), _startStream);
          },
        );
  }

  void _scheduleRefresh() {
    if (_disposed) return;
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 300), () {
      if (_disposed) return;
      // SSE có event mới thì reload danh sách thật sự.
      _reload();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _refreshDebounce?.cancel();
    _reconnectTimer?.cancel();
    _pollTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ảnh xác thực chấm công')),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                children: [
                  const SizedBox(height: 120),
                  Center(child: Text('Lỗi tải: ${snapshot.error}')),
                ],
              );
            }

            final items = snapshot.data ?? <Map<String, dynamic>>[];

            // Chỉ start realtime sau khi load list thành công lần đầu.
            // Mặc định tắt SSE để tránh nghẽn khi backend là php built-in.
            if (_enableSse) {
              _ensureStreamStarted();
            }

            if (items.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('Chưa có ảnh xác thực.')),
                ],
              );
            }

            return GridView.builder(
              padding: const EdgeInsets.all(12),
              physics: const AlwaysScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.72,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final it = items[index];

                final rawUserName = (it['user_name'] ?? '').toString();
                final action = (it['action'] ?? '').toString();
                final method = (it['method'] ?? '').toString();
                final capturedAt = (it['captured_at'] ?? '').toString();
                final imageUrl = _resolveImageUrl(
                  (it['image_url'] ?? '').toString(),
                );

                final userId = it['user_id'];
                final displayName = (rawUserName.trim().isEmpty)
                    ? (userId is int ? 'User #$userId' : 'Unknown')
                    : rawUserName;

                final methodLabel = _labelMethod(method);
                final actionLabel = _labelAction(action);
                final timeLabel = _formatCapturedAt(capturedAt);

                final subtitleParts = <String>[methodLabel, actionLabel];
                if (timeLabel.isNotEmpty) subtitleParts.add(timeLabel);
                final subtitle = subtitleParts.join(' • ');

                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _showProofDetail(it),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: (imageUrl.isNotEmpty)
                              ? Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  alignment: Alignment.topCenter,
                                  loadingBuilder: (context, child, loading) {
                                    if (loading == null) return child;
                                    return Container(
                                      color: Colors.grey.shade200,
                                      child: const Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  },
                                  errorBuilder: (_, __, ___) => Container(
                                    color: Colors.grey.shade200,
                                    child: const Center(
                                      child: Text('Không tải được ảnh'),
                                    ),
                                  ),
                                )
                              : Container(
                                  color: Colors.grey.shade200,
                                  child: const Center(
                                    child: Text('Không có URL ảnh'),
                                  ),
                                ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
