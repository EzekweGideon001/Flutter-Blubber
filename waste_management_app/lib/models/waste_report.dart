enum ReportSeverity { low, medium, high, critical }

enum ReportStatus { reported, assigned, inProgress, collected, escalated }

class WasteReport {
  const WasteReport({
    required this.id,
    required this.wardId,
    required this.landmarkNotes,
    required this.severity,
    required this.reportedAt,
    this.status = ReportStatus.reported,
    this.photoReference,
    this.assignedContractorId,
    this.assignedAt,
    this.startedAt,
    this.collectedAt,
    this.escalatedAt,
    this.escalationReason,
  });

  final String id;
  final String wardId;
  final String landmarkNotes;
  final ReportSeverity severity;
  final DateTime reportedAt;
  final ReportStatus status;
  final String? photoReference;
  final String? assignedContractorId;
  final DateTime? assignedAt;
  final DateTime? startedAt;
  final DateTime? collectedAt;
  final DateTime? escalatedAt;
  final String? escalationReason;

  WasteReport copyWith({
    String? id,
    String? wardId,
    String? landmarkNotes,
    ReportSeverity? severity,
    DateTime? reportedAt,
    ReportStatus? status,
    String? photoReference,
    String? assignedContractorId,
    DateTime? assignedAt,
    DateTime? startedAt,
    DateTime? collectedAt,
    DateTime? escalatedAt,
    String? escalationReason,
  }) => WasteReport(
        id: id ?? this.id,
        wardId: wardId ?? this.wardId,
        landmarkNotes: landmarkNotes ?? this.landmarkNotes,
        severity: severity ?? this.severity,
        reportedAt: reportedAt ?? this.reportedAt,
        status: status ?? this.status,
        photoReference: photoReference ?? this.photoReference,
        assignedContractorId: assignedContractorId ?? this.assignedContractorId,
        assignedAt: assignedAt ?? this.assignedAt,
        startedAt: startedAt ?? this.startedAt,
        collectedAt: collectedAt ?? this.collectedAt,
        escalatedAt: escalatedAt ?? this.escalatedAt,
        escalationReason: escalationReason ?? this.escalationReason,
      );
}