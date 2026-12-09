/// Immutable data model representing a patient billing checkout summary and payment state (UC37 / UC55).
class PaymentCheckoutModel {
  /// Unique backend invoice document identifier.
  final String invoiceId;

  /// Human-readable invoice code (e.g. `INV-20261209-001`).
  final String invoiceCode;

  /// Linked patient identifier or patient code.
  final String patientId;

  /// Patient full name printed on the billing summary.
  final String patientName;

  /// Optional patient contact phone number.
  final String? patientPhone;

  /// Optional linked appointment identifier.
  final String? appointmentId;

  /// Display name of the primary billed laboratory package or service.
  final String packageName;

  /// Pre-discount subtotal in VND.
  final double subTotal;

  /// Additional service or collection fee in VND.
  final double serviceFee;

  /// Total discount amount deducted in VND.
  final double discountAmount;

  /// Optional promotional or voucher discount code applied.
  final String? discountCode;

  /// Final net amount payable by the patient in VND.
  final double totalAmount;

  /// Current payment status (`Unpaid`, `Paid`, `Cancelled`).
  final String status;

  /// Optional payment method label (`Cash`, `BankingQR`, `Card`).
  final String? paymentMethod;

  /// Optional gateway or POS transaction reference number.
  final String? transactionReference;

  /// Timestamp when payment was settled, if paid.
  final DateTime? paidAt;

  /// Optional hosted payment redirect URL.
  final String? paymentUrl;

  /// Optional QR image URL or VietQR payload string.
  final String? qrCodePayload;

  /// Informational status message returned by the billing API.
  final String message;

  /// Creates a [PaymentCheckoutModel] instance.
  const PaymentCheckoutModel({
    required this.invoiceId,
    required this.invoiceCode,
    required this.patientId,
    required this.patientName,
    this.patientPhone,
    this.appointmentId,
    required this.packageName,
    required this.subTotal,
    required this.serviceFee,
    required this.discountAmount,
    this.discountCode,
    required this.totalAmount,
    required this.status,
    this.paymentMethod,
    this.transactionReference,
    this.paidAt,
    this.paymentUrl,
    this.qrCodePayload,
    required this.message,
  });

  /// Deserializes a [PaymentCheckoutModel] from a backend billing JSON object,
  /// extracting the first line item's name when available.
  factory PaymentCheckoutModel.fromJson(Map<String, dynamic> json) {
    String resolvedPackage = 'Clinical Laboratory Services';
    if (json['items'] is List && (json['items'] as List).isNotEmpty) {
      final first = (json['items'] as List).first;
      if (first is Map && first['itemName'] != null) {
        resolvedPackage = first['itemName'].toString();
      }
    }

    return PaymentCheckoutModel(
      invoiceId: json['invoiceId']?.toString() ?? json['id']?.toString() ?? '',
      invoiceCode: json['invoiceCode']?.toString() ?? 'INV-CHECKOUT',
      patientId: json['patientId']?.toString() ?? '',
      patientName: json['patientName']?.toString() ?? 'Patient',
      patientPhone: json['patientPhone']?.toString(),
      appointmentId: json['appointmentId']?.toString(),
      packageName: resolvedPackage,
      subTotal: (json['subTotal'] is num) ? (json['subTotal'] as num).toDouble() : 0.0,
      serviceFee: (json['serviceFee'] is num) ? (json['serviceFee'] as num).toDouble() : 0.0,
      discountAmount: (json['discountAmount'] is num) ? (json['discountAmount'] as num).toDouble() : 0.0,
      discountCode: json['discountCode']?.toString(),
      totalAmount: (json['totalAmount'] is num) ? (json['totalAmount'] as num).toDouble() : 0.0,
      status: json['status']?.toString() ?? 'Unpaid',
      paymentMethod: json['paymentMethod']?.toString(),
      transactionReference: json['transactionReference']?.toString(),
      paidAt: json['paidAt'] != null ? DateTime.tryParse(json['paidAt'].toString()) : null,
      paymentUrl: json['paymentUrl']?.toString(),
      qrCodePayload: json['qrCodePayload']?.toString(),
      message: json['message']?.toString() ?? '',
    );
  }
}
