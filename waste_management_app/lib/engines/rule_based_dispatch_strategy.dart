import '../models/contractor_crew.dart';
import '../models/dispatch_rule_config.dart';
import '../models/waste_report.dart';
import '../models/zone_ward.dart';
import 'baseline_dispatch_strategy.dart';

class RuleBasedDispatchStrategy {
  const RuleBasedDispatchStrategy();

  List<DispatchAssignment> assign({
    required List<WasteReport> openReports,
    required List<ContractorCrew> crews,
    required Map<String, ZoneWard> wardsById,
    required DispatchRuleConfig config,
    required DateTime now,
  }) {
    final scored = [...openReports]
      ..sort((a, b) {
        final scoreA = _urgencyScore(a, wardsById[a.wardId], now);
        final scoreB = _urgencyScore(b, wardsById[b.wardId], now);
        final scoreComparison = scoreB.compareTo(scoreA);
        if (scoreComparison != 0) return scoreComparison;
        final waitComparison = a.reportedAt.compareTo(b.reportedAt);
        return waitComparison != 0 ? waitComparison : a.id.compareTo(b.id);
      });

    final workingCrews = {for (final c in crews) c.id: c};
    final assignments = <DispatchAssignment>[];

    for (final report in scored) {
      if (report.status != ReportStatus.reported) continue;

      final allHomeCrews = workingCrews.values
          .where((c) => c.assignedWardIds.contains(report.wardId))
          .toList();
      final homeCrews = allHomeCrews.where((c) => c.canAcceptTask).toList()
        ..sort(_loadComparator);

      ContractorCrew? chosen;
      var usedOverflow = false;

      if (homeCrews.isNotEmpty && _utilization(homeCrews.first) < 0.85) {
        chosen = homeCrews.first;
      }

      if (chosen == null &&
          (!config.requireWardCoverage ||
              (allHomeCrews.isNotEmpty &&
                  (homeCrews.isEmpty ||
                      homeCrews.every((c) => _utilization(c) >= 0.85))))) {
        final overflowCrews =
            workingCrews.values
                .where(
                  (c) =>
                      c.canAcceptTask &&
                      !c.assignedWardIds.contains(report.wardId),
                )
                .toList()
              ..sort(_loadComparator);
        if (overflowCrews.isNotEmpty) {
          chosen = overflowCrews.first;
          usedOverflow = true;
        }
      }

      if (chosen == null && homeCrews.isNotEmpty) {
        chosen = homeCrews.first;
      }

      if (chosen == null) continue;

      workingCrews[chosen.id] = chosen.copyWith(
        activeWorkload: chosen.activeWorkload + 1,
      );
      assignments.add(
        DispatchAssignment(
          reportId: report.id,
          contractorId: chosen.id,
          rationale: usedOverflow
              ? 'Rule-based priority + overflow balance to ${chosen.name} (load ${chosen.activeWorkload}/${chosen.maxCapacity}).'
              : 'Rule-based priority + load balance to ${chosen.name} (load ${chosen.activeWorkload}/${chosen.maxCapacity}).',
        ),
      );
    }

    return assignments;
  }

  double _urgencyScore(WasteReport r, ZoneWard? ward, DateTime now) {
    final severityPts = switch (r.severity) {
      ReportSeverity.critical => 100.0,
      ReportSeverity.high => 60.0,
      ReportSeverity.medium => 30.0,
      ReportSeverity.low => 10.0,
    };
    final wardWeight = (ward?.priorityWeight ?? 1.0) * 15.0;
    final elapsed = now.difference(r.reportedAt);
    final waitHours = elapsed.isNegative ? 0.0 : elapsed.inMinutes / 60.0;
    return severityPts + wardWeight + (waitHours * 4.0);
  }

  int _loadComparator(ContractorCrew a, ContractorCrew b) {
    final utilizationComparison = _utilization(a).compareTo(_utilization(b));
    if (utilizationComparison != 0) return utilizationComparison;
    final workloadComparison = a.activeWorkload.compareTo(b.activeWorkload);
    return workloadComparison != 0 ? workloadComparison : a.id.compareTo(b.id);
  }

  double _utilization(ContractorCrew crew) =>
      crew.maxCapacity <= 0 ? 1.0 : crew.activeWorkload / crew.maxCapacity;
}
