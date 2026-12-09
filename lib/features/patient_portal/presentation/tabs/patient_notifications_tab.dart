import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../../core/config/api_config.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/theme/app_colors.dart';

class PatientNotificationsTab extends StatefulWidget {
  final ValueChanged<int>? onUnreadCountChanged;

  const PatientNotificationsTab({super.key, this.onUnreadCountChanged});

  @override
  State<PatientNotificationsTab> createState() => _PatientNotificationsTabState();
}

class _PatientNotificationsTabState extends State<PatientNotificationsTab> {
  List<Map<String, dynamic>> _items = const [];
  bool _loading = true;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final token = await TokenStorage.getToken();
      final user = await TokenStorage.getUser();
      final uid = (user?['id'] ?? user?['userId'] ?? user?['sub'] ?? '').toString();
      _userId = uid;
      if (uid.isEmpty || token == null || token.isEmpty) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      final uri = Uri.parse('${ApiConfig.baseUrl}/TestOrder/Notification/user/$uid?role=Patient');
      final res = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
      );
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final list = (decoded['data'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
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
      final token = await TokenStorage.getToken();
      if (token == null) return;
      final uri = Uri.parse('${ApiConfig.baseUrl}/TestOrder/Notification/$id/read');
      await http.put(uri, headers: {'Authorization': 'Bearer $token'});
    } catch (_) {
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Thông báo', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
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
                    _userId == null || _userId!.isEmpty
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
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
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
