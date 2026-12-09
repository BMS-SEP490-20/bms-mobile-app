import 'package:flutter/material.dart';
import '../../../../core/network/bms_http_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../services/bms_auth.dart';

class PatientNotificationsTab extends StatefulWidget {
  final ValueChanged<int>? onUnreadCountChanged;

  const PatientNotificationsTab({super.key, this.onUnreadCountChanged});

  @override
  State<PatientNotificationsTab> createState() => _PatientNotificationsTabState();
}

class _PatientNotificationsTabState extends State<PatientNotificationsTab> {
  final BmsHttpClient _http = const BmsHttpClient();
  List<Map<String, dynamic>> _items = const [];
  bool _loading = true;
  String _userId = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final user = BmsAuth.user;
      final uid = (user?['id'] ?? user?['userId'] ?? user?['sub'] ?? '').toString();
      final resolvedRole = BmsAuth.resolveRoleFromMap(user);
      final role = resolvedRole.isNotEmpty ? resolvedRole : 'Patient';
      _userId = uid;
      if (uid.isEmpty || !BmsAuth.isLoggedIn) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      final res = await _http.get('/TestOrder/Notification/user/$uid?role=$role');
      if (res.isSuccess) {
        final list = res.bodyAsList
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        final unread = list.where((n) => n['isRead'] != true && n['IsRead'] != true).length;
        widget.onUnreadCountChanged?.call(unread);
        if (mounted) {
          setState(() {
            _items = list;
            _loading = false;
          });
        }
        return;
      }
    } catch (_) {
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _markAsRead(String id) async {
    setState(() {
      _items = _items
          .map((n) => (n['notificationId'] ?? n['id']) == id ? {...n, 'isRead': true} : n)
          .toList();
    });
    final unread = _items.where((n) => n['isRead'] != true && n['IsRead'] != true).length;
    widget.onUnreadCountChanged?.call(unread);
    try {
      await _http.put('/TestOrder/Notification/$id/read');
    } catch (_) {
    }
  }

  Future<void> _markAllAsRead() async {
    if (_userId.isEmpty) return;
    setState(() {
      _items = _items.map((n) => {...n, 'isRead': true}).toList();
    });
    widget.onUnreadCountChanged?.call(0);
    try {
      await _http.put('/TestOrder/Notification/user/$_userId/read-all');
    } catch (_) {
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _items.where((n) => n['isRead'] != true && n['IsRead'] != true).length;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Thông báo', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: _markAllAsRead,
              child: const Text('Đọc tất cả', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Làm mới',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? Center(
                  child: Text(
                    _userId.isEmpty
                        ? 'Vui lòng đăng nhập để xem thông báo.'
                        : 'Chưa có thông báo mới.',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: _items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, idx) {
                      final n = _items[idx];
                      final id = (n['notificationId'] ?? n['id'] ?? '').toString();
                      final isRead = n['isRead'] == true || n['IsRead'] == true;
                      return InkWell(
                        onTap: () {
                          if (!isRead && id.isNotEmpty) _markAsRead(id);
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isRead ? Colors.white : const Color(0xFFF0F7FF),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isRead ? AppColors.cardBorder : const Color(0xFFBFDBFE),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isRead ? Colors.transparent : const Color(0xFFEF4444),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (n['title'] ?? n['Title'] ?? 'Thông báo').toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      (n['message'] ?? n['Message'] ?? '').toString(),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                        height: 1.4,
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
                  ),
                ),
    );
  }
}
