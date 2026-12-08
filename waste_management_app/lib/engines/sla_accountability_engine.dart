import 'dart:math';

import '../models/contractor_crew.dart';
import '../models/sla_policy.dart';
import '../models/waste_report.dart';

class ContractorAccountabilitySummary {
  const ContractorAccountabilitySummary({
    required this.contractorId,
    required this.contractorName,
    required this.assignedCount,
    required this.collectedCount,
    required this.overdueCount,
    required this.slaComplianceRate,
    required this.averageResolutionTime,
    required this.activeWorkload,
  });

  final String contractorId;
  final String contractorName;
  final int assignedCount;
  final int collectedCount;
  final int overdueCount;
  final double slaComplianceRate;
  final Duration averageResolutionTime;
  final int activeWorkload;
}

class SlaAccountabilityEngine {
  const SlaAccountabilityEngine();

  Duration? responseDuration(WasteReport report) {
    final end = report.assignedAt;
    if (end == null || end.isBefore(report.reportedAt)) return null;
    return end.difference(report.reportedAt);
  }

  Duration resolutionDuration(WasteReport report, DateTime now) {
    final end = report.collectedAt ?? now;
    if (end.isBefore(report.reportedAt)) return Duration.zero;
    return end.difference(report.reportedAt);
  }

  bool isOverdue(WasteReport report, SlaPolicy policy, DateTime now) {
    if (report.status == ReportStatus.collected && report.collectedAt != null) {
      return report.collectedAt!.difference(report.reportedAt) >
          policy.maxResolutionDuration;
    }
    return now.difference(report.reportedAt) > policy.maxResolutionDuration;
  }

  bool isAtEscalationRisk(WasteReport report, SlaPolicy policy, DateTime now) {
    if (report.status == ReportStatus.collected) return false;
    final elapsedMs = max(0, now.difference(report.reportedAt).inMilliseconds);
    final limitMs =
        policy.maxResolutionDuration.inMilliseconds * policy.escalationThresholdRatio;
    return limitMs > 0 && elapsedMs >= limitMs;
  }

  Map<String, int> missedPickupCountsByWard(
    List<WasteReport> reports,
    Map<ReportSeverity, SlaPolicy> policiesBySeverity,
    DateTime now,
  ) {
    final counts = <String, int>{};
    for (final r in reports) {
      final policy = policiesBySeverity[r.severity];
      final missed = r.status == ReportStatus.escalated ||
          (policy != null && isOverdue(r, policy, now));
      if (missed) {
        counts[r.wardId] = (counts[r.wardId] ?? 0) + 1;
      }
    }
    return counts;
  }

  double workloadSpread(List<ContractorCrew> crews) {
    if (crews.length <= 1) return 0.0;
    final loads = crews.map((c) => c.activeWorkload.toDouble()).toList();
    final mean = loads.reduce((a, b) => a + b) / loads.length;
    final variance =
        loads.map((x) => pow(x - mean, 2)).reduce((a, b) => a + b) /
            loads.length;
    return sqrt(variance);
  }

  List<ContractorAccountabilitySummary> summariseContractors({
    required List<ContractorCrew> crews,
    required List<WasteReport> reports,
    required Map<ReportSeverity, SlaPolicy> policiesBySeverity,
    required DateTime now,
  }) =>
      crews.map((crew) {
        final assigned =
            reports.where((r) => r.assignedContractorId == crew.id).toList();
        final collected =
            assigned.where((r) => r.status == ReportStatus.collected).toList();
        var overdue = 0;
        var compliant = 0;
        var totalResMs = 0;

        for (final r in assigned) {
          final policy = policiesBySeverity[r.severity];
          if (policy != null && isOverdue(r, policy, now)) overdue++;
          if (r.status == ReportStatus.collected && r.collectedAt != null) {
            totalResMs += r.collectedAt!.difference(r.reportedAt).inMilliseconds;
            final withinPolicy = policy == null ||
                r.collectedAt!.difference(r.reportedAt) <=
                    policy.maxResolutionDuration;
            if (withinPolicy) compliant++;
          }
        }

        return ContractorAccountabilitySummary(
          contractorId: crew.id,
          contractorName: crew.name,
          assignedCount: assigned.length,
          collectedCount: collected.length,
          overdueCount: overdue,
          slaComplianceRate:
              collected.isEmpty ? 0.0 : compliant / collected.length,
          averageResolutionTime: collected.isEmpty
              ? Duration.zero
              : Duration(milliseconds: totalResMs ~/ collected.length),
          activeWorkload: crew.activeWorkload,
        );
      }).toList();
}