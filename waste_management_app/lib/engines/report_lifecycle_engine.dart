import '../models/dispatch_log.dart';
import '../models/waste_report.dart';

class LifecycleTransitionResult {
  const LifecycleTransitionResult({
    required this.isValid,
    required this.report,
    required this.log,
    this.errorMessage,
  });

  final bool isValid;
  final WasteReport report;
  final DispatchLog log;
  final String? errorMessage;
}

class ReportLifecycleEngine {
  const ReportLifecycleEngine();

  bool canTransition(ReportStatus from, ReportStatus to) {
    if (from == to) return false;
    return switch (from) {
      ReportStatus.reported =>
        to == ReportStatus.assigned || to == ReportStatus.escalated,
      ReportStatus.assigned =>
        to == ReportStatus.inProgress || to == ReportStatus.escalated,
      ReportStatus.inProgress =>
        to == ReportStatus.collected || to == ReportStatus.escalated,
      ReportStatus.escalated =>
        to == ReportStatus.assigned || to == ReportStatus.inProgress,
      ReportStatus.collected => false,
    };
  }

  LifecycleTransitionResult transition({
    required WasteReport report,
    required ReportStatus targetStatus,
    required DateTime timestamp,
    required String actorRole,
    required String logId,
    String? contractorId,
    String? rationale,
    String? simulationRunId,
  }) {
    final valid = canTransition(report.status, targetStatus);
    if (!valid) {
      final log = DispatchLog(
        id: logId,
        reportId: report.id,
        timestamp: timestamp,
        actorRole: actorRole,
        action: 'INVALID_TRANSITION',
        fromStatus: report.status,
        toStatus: targetStatus,
        contractorId: contractorId ?? report.assignedContractorId,
        rationale: rationale,
        accepted: false,
        simulationRunId: simulationRunId,
      );
      return LifecycleTransitionResult(
        isValid: false,
        report: report,
        log: log,
        errorMessage:
            'Invalid transition from ${report.status.name} to ${targetStatus.name}.',
      );
    }

    final updated = report.copyWith(
      status: targetStatus,
      assignedContractorId: contractorId ?? report.assignedContractorId,
      assignedAt:
          targetStatus == ReportStatus.assigned ? timestamp : report.assignedAt,
      startedAt: targetStatus == ReportStatus.inProgress
          ? timestamp
          : report.startedAt,
      collectedAt: targetStatus == ReportStatus.collected
          ? timestamp
          : report.collectedAt,
      escalatedAt: targetStatus == ReportStatus.escalated
          ? timestamp
          : report.escalatedAt,
      escalationReason: targetStatus == ReportStatus.escalated
          ? (rationale ?? report.escalationReason)
          : report.escalationReason,
    );

    final log = DispatchLog(
      id: logId,
      reportId: report.id,
      timestamp: timestamp,
      actorRole: actorRole,
      action: 'TRANSITION_${targetStatus.name.toUpperCase()}',
      fromStatus: report.status,
      toStatus: targetStatus,
      contractorId: updated.assignedContractorId,
      rationale: rationale,
      accepted: true,
      simulationRunId: simulationRunId,
    );

    return LifecycleTransitionResult(
      isValid: true,
      report: updated,
      log: log,
    );
  }
}