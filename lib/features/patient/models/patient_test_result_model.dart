/// Model representing an individual laboratory biomarker measurement row within a patient result report.
class PatientResultParameter {
  /// Clinical analyte or biomarker display name (e.g. `Glucose`, `WBC`).
  final String parameterName;

  /// Measured laboratory result formatted as text.
  final String value;

  /// Standard measurement unit (e.g. `mmol/L`, `10^9/L`).
  final String unit;

  /// Biological reference interval for the patient's age and sex.
  final String referenceRange;

  /// Optional previous-visit delta comparison value, if available.
  final String? deltaPrevious;

  /// Clinical abnormality flag (`N`, `H`, `L`, `HH`, `LL`).
  final String flag;

  /// Whether the measured value falls outside [referenceRange].
  final bool isAbnormal;

  /// Severity tier (`normal`, `high`, `low`, `critical`) used for badge styling.
  final String flagSeverity;

  /// Creates a [PatientResultParameter] instance.
  PatientResultParameter({
    required this.parameterName,
    required this.value,
    required this.unit,
    required this.referenceRange,
    this.deltaPrevious,
    this.flag = 'N',
    this.isAbnormal = false,
    this.flagSeverity = 'normal',
  });

  /// Deserializes a [PatientResultParameter] from camelCase or PascalCase API JSON.
  factory PatientResultParameter.fromJson(Map<String, dynamic> json) {
    return PatientResultParameter(
      parameterName: json['parameterName'] ?? json['ParameterName'] ?? '',
      value: (json['value'] ?? json['Value'] ?? '').toString(),
      unit: json['unit'] ?? json['Unit'] ?? '',
      referenceRange: json['referenceRange'] ?? json['ReferenceRange'] ?? '',
      deltaPrevious: json['deltaPrevious'] ?? json['DeltaPrevious'],
      flag: json['flag'] ?? json['Flag'] ?? 'N',
      isAbnormal: json['isAbnormal'] ?? json['IsAbnormal'] ?? false,
      flagSeverity: json['flagSeverity'] ?? json['FlagSeverity'] ?? 'normal',
    );
  }

  /// Serializes this parameter row to a camelCase JSON map.
  Map<String, dynamic> toJson() => {
        'parameterName': parameterName,
        'value': value,
        'unit': unit,
        'referenceRange': referenceRange,
        'deltaPrevious': deltaPrevious,
        'flag': flag,
        'isAbnormal': isAbnormal,
        'flagSeverity': flagSeverity,
      };
}

/// Complete doctor-approved diagnostic test result packet used for mobile viewing,
/// A4 PDF generation, and secure doctor sharing (UC44 / UC62).
class PatientTestResultModel {
  /// Backend test order identifier.
  final String orderId;

  /// Human-readable test order code (e.g. `ORD-20261209-001`).
  final String orderCode;

  /// Name of the ordered test package or panel.
  final String packageName;

  /// Clinical category label (e.g. `Sinh hóa - Huyết học`).
  final String category;

  /// Patient identifier or patient code.
  final String patientId;

  /// Patient full name printed on the report.
  final String patientName;

  /// Combined date-of-birth, age, and gender demographic summary.
  final String dobAgeSex;

  /// Formatted specimen collection timestamp.
  final String collectionTime;

  /// Formatted report release/approval timestamp.
  final String releasedDate;

  /// Full name of the approving physician.
  final String approvedByDoctor;

  /// Clinical specialty of the approving physician.
  final String doctorSpecialty;

  /// Physician's clinical interpretation and follow-up recommendations.
  final String doctorAssessment;

  /// Overall lifecycle status of the report (e.g. `Approved`, `Released`).
  final String overallStatus;

  /// Number of biomarkers in [parameters] flagged outside their reference range.
  final int abnormalCount;

  /// Explanatory footnotes regarding laboratory reference intervals.
  final String referenceIntervalNotes;

  /// Ordered list of individual biomarker measurements.
  final List<PatientResultParameter> parameters;

  /// SHA-256 digital integrity hash for ISO 15189:2022 report verification.
  final String verificationHash;

  /// Token used when generating a read-only doctor share link.
  final String shareToken;

  /// Relative or absolute URL for sharing the report with an external doctor.
  final String shareUrl;

  /// Creates a [PatientTestResultModel] instance.
  PatientTestResultModel({
    required this.orderId,
    required this.orderCode,
    required this.packageName,
    this.category = 'Sinh hóa - Huyết học',
    required this.patientId,
    required this.patientName,
    required this.dobAgeSex,
    required this.collectionTime,
    required this.releasedDate,
    required this.approvedByDoctor,
    this.doctorSpecialty = 'Đa khoa - Xét nghiệm',
    required this.doctorAssessment,
    this.overallStatus = 'Approved',
    this.abnormalCount = 0,
    this.referenceIntervalNotes = '',
    required this.parameters,
    this.verificationHash = '',
    this.shareToken = '',
    this.shareUrl = '',
  });

  /// Deserializes a [PatientTestResultModel] from camelCase or PascalCase API JSON.
  factory PatientTestResultModel.fromJson(Map<String, dynamic> json) {
    final rawParams =
        (json['parameters'] ?? json['Parameters']) as List<dynamic>? ?? [];
    final params = rawParams
        .whereType<Map>()
        .map((p) => PatientResultParameter.fromJson(Map<String, dynamic>.from(p)))
        .toList();

    return PatientTestResultModel(
      orderId: (json['orderId'] ?? json['OrderId'] ?? '').toString(),
      orderCode: (json['orderCode'] ??
              json['OrderCode'] ??
              json['orderId'] ??
              '')
          .toString(),
      packageName:
          (json['packageName'] ?? json['PackageName'] ?? 'Phiếu kết quả xét nghiệm')
              .toString(),
      category:
          (json['category'] ?? json['Category'] ?? 'Sinh hóa - Huyết học')
              .toString(),
      patientId: (json['patientId'] ?? json['PatientId'] ?? '').toString(),
      patientName:
          (json['patientName'] ?? json['PatientName'] ?? 'Bệnh nhân').toString(),
      dobAgeSex: (json['dobAgeSex'] ?? json['DobAgeSex'] ?? 'Chưa ghi nhận')
          .toString(),
      collectionTime:
          (json['collectionTime'] ?? json['CollectionTime'] ?? '').toString(),
      releasedDate:
          (json['releasedDate'] ?? json['ReleasedDate'] ?? '').toString(),
      approvedByDoctor: (json['approvedByDoctor'] ??
              json['ApprovedByDoctor'] ??
              'Bác sĩ duyệt kết quả')
          .toString(),
      doctorSpecialty: (json['doctorSpecialty'] ??
              json['DoctorSpecialty'] ??
              'Khoa Xét Nghiệm')
          .toString(),
      doctorAssessment:
          (json['doctorAssessment'] ?? json['DoctorAssessment'] ?? '')
              .toString(),
      overallStatus:
          (json['overallStatus'] ?? json['OverallStatus'] ?? 'Approved')
              .toString(),
      abnormalCount:
          int.tryParse((json['abnormalCount'] ?? json['AbnormalCount'] ?? '0').toString()) ?? 0,
      referenceIntervalNotes: (json['referenceIntervalNotes'] ??
              json['ReferenceIntervalNotes'] ??
              '')
          .toString(),
      parameters: params,
      verificationHash:
          (json['verificationHash'] ?? json['VerificationHash'] ?? '')
              .toString(),
      shareToken: (json['shareToken'] ?? json['ShareToken'] ?? '').toString(),
      shareUrl: (json['shareUrl'] ?? json['ShareUrl'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'orderId': orderId,
        'orderCode': orderCode,
        'packageName': packageName,
        'category': category,
        'patientId': patientId,
        'patientName': patientName,
        'dobAgeSex': dobAgeSex,
        'collectionTime': collectionTime,
        'releasedDate': releasedDate,
        'approvedByDoctor': approvedByDoctor,
        'doctorSpecialty': doctorSpecialty,
        'doctorAssessment': doctorAssessment,
        'overallStatus': overallStatus,
        'abnormalCount': abnormalCount,
        'referenceIntervalNotes': referenceIntervalNotes,
        'parameters': parameters.map((p) => p.toJson()).toList(),
        'verificationHash': verificationHash,
        'shareToken': shareToken,
        'shareUrl': shareUrl,
      };
}
