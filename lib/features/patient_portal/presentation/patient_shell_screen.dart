import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/bms_ui_kit.dart';
import '../../catalog/presentation/screens/service_catalog_screen.dart';
import '../data/patient_portal_api.dart';
import 'tabs/patient_appointments_tab.dart';
import 'tabs/patient_dashboard_tab.dart';
import 'tabs/patient_notifications_tab.dart';
import 'tabs/patient_profile_tab.dart';
import 'tabs/patient_results_hub_tab.dart';

class PatientShellScreen extends StatefulWidget {
  final int initialIndex;

  const PatientShellScreen({super.key, this.initialIndex = 0});

  @override
  State<PatientShellScreen> createState() => _PatientShellScreenState();
}

class _PatientShellScreenState extends State<PatientShellScreen>
    with WidgetsBindingObserver {
  final PatientPortalApi _api = const PatientPortalApi();
  late int _currentIndex = widget.initialIndex;
  int _resultsSubTab = 0;
  int _unreadNotifications = 0;
  String? _catalogSearch;

  Timer? _addonPollTimer;
  List<Map<String, dynamic>> _pendingAddonOrders = const [];
  final Set<String> _dismissedOrderIds = <String>{};
  bool _addonSheetOpen = false;
  bool _checkingPending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPendingAddons();
    _addonPollTimer = Timer.periodic(
      const Duration(seconds: 6),
      (_) => _checkPendingAddons(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _addonPollTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPendingAddons();
    }
  }

  Future<void> _checkPendingAddons() async {
    if (!mounted || _addonSheetOpen || _checkingPending) return;
    _checkingPending = true;
    try {
      final list = await _api.getPendingAdditionalOrders();
      if (!mounted) return;
      setState(() => _pendingAddonOrders = list);
      if (list.isEmpty) return;

      final candidate = list.firstWhere(
        (o) => !_dismissedOrderIds.contains((o['orderId'] ?? '').toString()),
        orElse: () => const <String, dynamic>{},
      );
      if (candidate.isNotEmpty) {
        _openPendingAddonSheet(candidate);
      }
    } catch (_) {
    } finally {
      _checkingPending = false;
    }
  }

  Future<void> _openPendingAddonSheet(Map<String, dynamic> order) async {
    if (!mounted || _addonSheetOpen) return;
    final orderId = (order['orderId'] ?? '').toString().trim();
    if (orderId.isEmpty) return;
    _addonSheetOpen = true;
    try {
      final result = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        backgroundColor: Colors.transparent,
        builder: (_) => _PendingAdditionalOrderSheet(order: order, api: _api),
      );
      if (!mounted) return;
      if (result == 'snooze') {
        setState(() => _dismissedOrderIds.add(orderId));
      } else if (result == 'paid') {
        setState(() {
          _dismissedOrderIds.remove(orderId);
          _pendingAddonOrders = _pendingAddonOrders
              .where((o) => (o['orderId'] ?? '').toString() != orderId)
              .toList();
        });
      }
    } finally {
      _addonSheetOpen = false;
    }
  }

  void _navigateTab(
    int index, {
    int? subTabIndex,
    String? catalogSearch,
  }) {
    setState(() {
      _currentIndex = index;
      if (index == 1 && catalogSearch != null) {
        _catalogSearch = catalogSearch;
      }
      if (index == 3 && subTabIndex != null) {
        _resultsSubTab = subTabIndex;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      PatientDashboardTab(onNavigateTab: _navigateTab),
      ServiceCatalogScreen(
        key: ValueKey('patient_catalog_${_catalogSearch ?? ''}'),
        embedded: true,
        isGuest: false,
        initialSearch: _catalogSearch,
      ),
      const PatientAppointmentsTab(),
      PatientResultsHubTab(initialSegment: _resultsSubTab),
      PatientNotificationsTab(
        onUnreadCountChanged: (count) {
          if (mounted && _unreadNotifications != count) {
            setState(() => _unreadNotifications = count);
          }
        },
      ),
      const PatientProfileTab(),
    ];

    final showBanner = !_addonSheetOpen && _pendingAddonOrders.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (showBanner)
              InkWell(
                onTap: () {
                  final first = _pendingAddonOrders.first;
                  _dismissedOrderIds.remove((first['orderId'] ?? '').toString());
                  _openPendingAddonSheet(first);
                },
                child: Container(
                  width: double.infinity,
                  color: AppColors.warningLight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.qr_code_2_rounded,
                        color: AppColors.warningText,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Chỉ định bổ sung ${_pendingAddonOrders.first['orderNumber'] ?? ''} chờ thanh toán (${BmsFormatters.currency((_pendingAddonOrders.first['amount'] as num?) ?? 0)})',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.warningText,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Mở QR →',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: IndexedStack(index: _currentIndex, children: pages),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.cardBorder)),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            labelTextStyle: WidgetStateProperty.all(
              const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
            ),
          ),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
            destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Trang chủ',
            ),
            const NavigationDestination(
              icon: Icon(Icons.medical_information_outlined),
              selectedIcon: Icon(Icons.medical_information_rounded),
              label: 'Gói XN',
            ),
            const NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded),
              label: 'Lịch khám',
            ),
            const NavigationDestination(
              icon: Icon(Icons.biotech_outlined),
              selectedIcon: Icon(Icons.biotech_rounded),
              label: 'Kết quả',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: _unreadNotifications > 0,
                backgroundColor: const Color(0xFFEF4444),
                child: const Icon(Icons.notifications_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: _unreadNotifications > 0,
                backgroundColor: const Color(0xFFEF4444),
                child: const Icon(Icons.notifications_rounded),
              ),
              label: 'Thông báo',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Tài khoản',
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class _PendingAdditionalOrderSheet extends StatefulWidget {
  final Map<String, dynamic> order;
  final PatientPortalApi api;

  const _PendingAdditionalOrderSheet({required this.order, required this.api});

  @override
  State<_PendingAdditionalOrderSheet> createState() =>
      _PendingAdditionalOrderSheetState();
}

class _PendingAdditionalOrderSheetState
    extends State<_PendingAdditionalOrderSheet> {
  Timer? _statusTimer;
  bool _paid = false;
  bool _simulating = false;
  String? _error;

  String get _orderId => (widget.order['orderId'] ?? '').toString().trim();
  String get _orderNumber =>
      (widget.order['orderNumber'] ?? _orderId).toString().trim();

  @override
  void initState() {
    super.initState();
    _statusTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (!mounted || _paid || _orderId.isEmpty) return;
      try {
        final st = await widget.api.getSePayOrderStatus(_orderId);
        if (!mounted) return;
        if (st['paid'] == true || st['isPaid'] == true) {
          _statusTimer?.cancel();
          setState(() => _paid = true);
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  Future<void> _simulate() async {
    if (_simulating || _orderId.isEmpty) return;
    setState(() {
      _simulating = true;
      _error = null;
    });
    try {
      await widget.api.simulateSePayOrderPayment(_orderId);
      if (!mounted) return;
      _statusTimer?.cancel();
      setState(() {
        _paid = true;
        _simulating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _simulating = false;
        _error = e.toString();
      });
    }
  }

  void _copy(String label, String val) {
    if (val.isEmpty) return;
    Clipboard.setData(ClipboardData(text: val));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label: $val'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final checkout = widget.order['checkout'] is Map
        ? Map<String, dynamic>.from(widget.order['checkout'] as Map)
        : const <String, dynamic>{};
    final items = widget.order['items'] is List
        ? (widget.order['items'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
        : const <Map<String, dynamic>>[];
    final amount = (widget.order['amount'] as num?) ?? 0;
    final doctorName = (widget.order['doctorName'] ?? 'Bác sĩ khám bệnh')
        .toString();
    final qrUrl = (checkout['qrUrl'] ?? '').toString().trim();
    final bankCode = (checkout['bankCode'] ?? '').toString().trim();
    final accNum = (checkout['accountNumber'] ?? '').toString().trim();
    final accName = (checkout['accountName'] ?? '').toString().trim();
    final content = (checkout['transferContent'] ?? '').toString().trim();
    final allowSandbox = checkout['allowSandbox'] == true;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
          child: _paid
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          color: AppColors.successLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.success,
                          size: 38,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Thanh toán chỉ định bổ sung thành công!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Phiếu $_orderNumber (${BmsFormatters.currency(amount)}) đã được chuyển thẳng xuống Phòng Lab để tiếp nhận lấy mẫu.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 46,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop('paid'),
                        child: const Text('Hoàn tất & Tiếp tục'),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.qr_code_2_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Bác sĩ chỉ định xét nghiệm bổ sung',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'BS. $doctorName · $_orderNumber',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (qrUrl.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                qrUrl,
                                height: 210,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Text(
                                    'Không tải được ảnh VietQR. Vui lòng chuyển khoản theo STK bên dưới.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Quét VietQR bằng App Ngân hàng · Tự xác nhận sau 3–5 giây',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    BmsSoftCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...items.map(
                            (it) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      (it['testName'] ?? it['testCode'] ?? '')
                                          .toString(),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    BmsFormatters.currency(
                                      (it['price'] as num?) ?? 0,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(height: 16),
                          BmsInfoRow(
                            label: 'Phí bổ sung cần thanh toán',
                            value: BmsFormatters.currency(amount),
                            isBold: true,
                            valueColor: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                    if (accNum.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      BmsSoftCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            if (bankCode.isNotEmpty)
                              BmsInfoRow(label: 'Ngân hàng', value: bankCode),
                            GestureDetector(
                              onTap: () => _copy('STK', accNum),
                              child: BmsInfoRow(
                                label: 'Số tài khoản (chạm để copy)',
                                value: accNum,
                                isMono: true,
                                isBold: true,
                              ),
                            ),
                            if (accName.isNotEmpty)
                              BmsInfoRow(label: 'Chủ TK', value: accName),
                            if (content.isNotEmpty)
                              GestureDetector(
                                onTap: () => _copy('Nội dung CK', content),
                                child: BmsInfoRow(
                                  label: 'Nội dung CK (chạm để copy)',
                                  value: content,
                                  isMono: true,
                                  isBold: true,
                                  valueColor: AppColors.primary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (allowSandbox) ...[
                      SizedBox(
                        height: 46,
                        child: FilledButton.icon(
                          onPressed: _simulating ? null : _simulate,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.success,
                          ),
                          icon: _simulating
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.auto_awesome_rounded, size: 18),
                          label: const Text('Xác nhận Demo (Sandbox)'),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop('snooze'),
                      child: const Text('Thanh toán tại quầy (Ẩn tạm)'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
