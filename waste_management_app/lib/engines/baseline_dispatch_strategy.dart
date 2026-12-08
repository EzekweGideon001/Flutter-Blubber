import '../models/contractor_crew.dart';
import '../models/dispatch_rule_config.dart';
import '../models/waste_report.dart';
import '../models/zone_ward.dart';

class DispatchAssignment {
  const DispatchAssignment({
    required this.reportId,
    required this.contractorId,
    required this.rationale,
  });

  final String reportId;
  final String contractorId;
  final String rationale;
}

class BaselineDispatchStrategy {
  const BaselineDispatchStrategy();

  List<DispatchAssignment> assign({
    required List<WasteReport> openReports,
    required List<ContractorCrew> crews,
    required Map<String, ZoneWard> wardsById,
    required DispatchRuleConfig config,
  }) {
    final sortedReports = [...openReports]
      ..sort((a, b) => a.reportedAt.compareTo(b.reportedAt));
    final workingCrews = {for (final c in crews) c.id: c};
    final assignments = <DispatchAssignment>[];

    for (final report in sortedReports) {
      if (report.status != ReportStatus.reported) continue;
      final eligible = workingCrews.values.where((crew) {
        if (!crew.canAcceptTask) return false;
        if (!config.requireWardCoverage) return true;
        return crew.assignedWardIds.contains(report.wardId);
      }).toList();
      if (eligible.isEmpty) continue;

      final chosen = eligible.first;
      workingCrews[chosen.id] = chosen.copyWith(
        activeWorkload: chosen.activeWorkload + 1,
      );
      assignments.add(
        DispatchAssignment(
          reportId: report.id,
          contractorId: chosen.id,
          rationale: 'Baseline FCFS assignment to ${chosen.name}.',
        ),
      );
    }

    return assignments;
  }
}