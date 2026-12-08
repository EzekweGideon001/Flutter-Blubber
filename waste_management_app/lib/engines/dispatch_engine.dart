import '../models/contractor_crew.dart';
import '../models/dispatch_log.dart';
import '../models/dispatch_rule_config.dart';
import '../models/waste_report.dart';
import '../models/zone_ward.dart';
import 'baseline_dispatch_strategy.dart';
import 'report_lifecycle_engine.dart';
import 'rule_based_dispatch_strategy.dart';

class DispatchBatchResult {
  const DispatchBatchResult({
    required this.reports,
    required this.crews,
    required this.logs,
    required this.assignedCount,
  });

  final List<WasteReport> reports;
  final List<ContractorCrew> crews;
  final List<DispatchLog> logs;
  final int assignedCount;
}

class DispatchEngine {
  const DispatchEngine({
    this.lifecycleEngine = const ReportLifecycleEngine(),
    this.baselineStrategy = const BaselineDispatchStrategy(),
    this.ruleBasedStrategy = const RuleBasedDispatchStrategy(),
  });

  final ReportLifecycleEngine lifecycleEngine;
  final BaselineDispatchStrategy baselineStrategy;
  final RuleBasedDispatchStrategy ruleBasedStrategy;

  DispatchBatchResult dispatch({
    required List<WasteReport> reports,
    required List<ContractorCrew> crews,
    required Map<String, ZoneWard> wardsById,
    required DispatchRuleConfig config,
    required DateTime timestamp,
    required String logIdPrefix,
    String actorRole = 'dispatcher',
    String? simulationRunId,
  }) {
    final openReports =
        reports.where((r) => r.status == ReportStatus.reported).toList();
    final assignments = switch (config.mode) {
      DispatchStrategyMode.baselineFcfs => baselineStrategy.assign(
          openReports: openReports,
          crews: crews,
          wardsById: wardsById,
          config: config,
        ),
      DispatchStrategyMode.ruleBased => ruleBasedStrategy.assign(
          openReports: openReports,
          crews: crews,
          wardsById: wardsById,
          config: config,
          now: timestamp,
        ),
    };

    final reportMap = {for (final r in reports) r.id: r};
    final crewMap = {for (final c in crews) c.id: c};
    final logs = <DispatchLog>[];
    var assignedCount = 0;

    for (var i = 0; i < assignments.length; i++) {
      final a = assignments[i];
      final report = reportMap[a.reportId];
      final crew = crewMap[a.contractorId];
      if (report == null || crew == null) continue;

      final res = lifecycleEngine.transition(
        report: report,
        targetStatus: ReportStatus.assigned,
        timestamp: timestamp,
        actorRole: actorRole,
        logId: '${logIdPrefix}_$i',
        contractorId: crew.id,
        rationale: a.rationale,
        simulationRunId: simulationRunId,
      );
      logs.add(res.log);
      if (!res.isValid) continue;

      reportMap[report.id] = res.report;
      crewMap[crew.id] = crew.copyWith(activeWorkload: crew.activeWorkload + 1);
      assignedCount++;
    }

    return DispatchBatchResult(
      reports: reports.map((r) => reportMap[r.id]!).toList(),
      crews: crews.map((c) => crewMap[c.id]!).toList(),
      logs: logs,
      assignedCount: assignedCount,
    );
  }
}