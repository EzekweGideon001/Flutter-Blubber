import 'waste_report.dart';

class DispatchLog {
  const DispatchLog({
    required this.id,
    required this.reportId,
    required this.timestamp,
    required this.actorRole,
    required this.action,
    this.fromStatus,
    this.toStatus,
    this.contractorId,
    this.rationale,
    this.accepted = true,
    this.simulationRunId,
  });

  final String id;
  final String reportId;
  final DateTime timestamp;
  final String actorRole;
  final String action;
  final ReportStatus? fromStatus;
  final ReportStatus? toStatus;
  final String? contractorId;
  final String? rationale;
  final bool accepted;
  final String? simulationRunId;
}