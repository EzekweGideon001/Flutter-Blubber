import 'dart:math';

import '../models/contractor_crew.dart';
import '../models/dispatch_log.dart';
import '../models/dispatch_rule_config.dart';
import '../models/simulation_run_result.dart';
import '../models/sla_policy.dart';
import '../models/waste_report.dart';
import '../models/zone_ward.dart';
import 'dispatch_engine.dart';
import 'report_lifecycle_engine.dart';
import 'sla_accountability_engine.dart';

class FaultEvent {
  const FaultEvent({
    required this.stepIndex,
    required this.crewId,
    this.availability,
    this.neglectWardId,
  });

  final int stepIndex;
  final String crewId;
  final CrewAvailability? availability;
  final String? neglectWardId;
}

class SimulationOutcome {
  const SimulationOutcome({
    required this.result,
    required this.finalReports,
    required this.finalCrews,
    required this.logs,
  });

  final SimulationRunResult result;
  final List<WasteReport> finalReports;
  final List<ContractorCrew> finalCrews;
  final List<DispatchLog> logs;
}

class SimulationEngine {
  const SimulationEngine({
    this.dispatchEngine = const DispatchEngine(),
    this.lifecycleEngine = const ReportLifecycleEngine(),
    this.slaEngine = const SlaAccountabilityEngine(),
  });

  final DispatchEngine dispatchEngine;
  final ReportLifecycleEngine lifecycleEngine;
  final SlaAccountabilityEngine slaEngine;

  SimulationOutcome run({
    required String runId,
    required int seed,
    required String scenarioName,
    required DateTime startTime,
    required Duration stepInterval,
    required int totalSteps,
    required List<ZoneWard> wards,
    required List<ContractorCrew> initialCrews,
    required Map<ReportSeverity, SlaPolicy> policiesBySeverity,
    required DispatchRuleConfig config,
    required List<WasteReport> Function(Random rng, DateTime stepTime, int step)
    generateStepReports,
    List<FaultEvent> faults = const <FaultEvent>[],
  }) {
    final rng = Random(seed);
    final wardsById = {for (final w in wards) w.id: w};
    var crews = [...initialCrews];
    var reports = <WasteReport>[];
    final logs = <DispatchLog>[];
    var logCounter = 0;

    for (var step = 0; step < totalSteps; step++) {
      final now = startTime.add(stepInterval * step);

      for (final fault in faults.where((f) => f.stepIndex == step)) {
        crews = crews.map((c) {
          if (c.id != fault.crewId) return c;
          final updatedWards = fault.neglectWardId == null
              ? c.assignedWardIds
              : c.assignedWardIds
                    .where((id) => id != fault.neglectWardId)
                    .toList();
          return c.copyWith(
            availability: fault.availability ?? c.availability,
            assignedWardIds: updatedWards,
          );
        }).toList();
      }

      reports.addAll(generateStepReports(rng, now, step));

      final dispatched = dispatchEngine.dispatch(
        reports: reports,
        crews: crews,
        wardsById: wardsById,
        config: config,
        timestamp: now,
        logIdPrefix: '${runId}_s${step}_d',
        actorRole: 'sim_dispatcher',
        simulationRunId: runId,
      );
      reports = dispatched.reports;
      crews = dispatched.crews;
      logs.addAll(dispatched.logs);

      final crewById = {for (final c in crews) c.id: c};
      final completionBudget = <String, int>{
        for (final c in crews) c.id: _maxCompletionsForCrew(c),
      };
      final crewLoadDelta = <String, int>{};

      reports = reports.map((r) {
        final crew = r.assignedContractorId == null
            ? null
            : crewById[r.assignedContractorId!];
        if (crew != null &&
            (!crew.isActive ||
                crew.availability == CrewAvailability.breakdown ||
                crew.availability == CrewAvailability.offline)) {
          return r;
        }

        if (r.status == ReportStatus.assigned &&
            now.difference(r.assignedAt ?? now) >= stepInterval) {
          final tr = lifecycleEngine.transition(
            report: r,
            targetStatus: ReportStatus.inProgress,
            timestamp: now,
            actorRole: 'sim_crew',
            logId: '${runId}_s${step}_l${logCounter++}',
            simulationRunId: runId,
          );
          logs.add(tr.log);
          return tr.isValid ? tr.report : r;
        }

        if (r.status == ReportStatus.inProgress &&
            now.difference(r.startedAt ?? now) >= stepInterval) {
          final crewId = r.assignedContractorId;
          final left = crewId == null ? 0 : (completionBudget[crewId] ?? 0);
          if (crewId != null && left <= 0) {
            return r;
          }

          final tr = lifecycleEngine.transition(
            report: r,
            targetStatus: ReportStatus.collected,
            timestamp: now,
            actorRole: 'sim_crew',
            logId: '${runId}_s${step}_l${logCounter++}',
            simulationRunId: runId,
          );
          logs.add(tr.log);
          if (tr.isValid) {
            if (crewId != null) {
              completionBudget[crewId] = left - 1;
              crewLoadDelta[crewId] = (crewLoadDelta[crewId] ?? 0) - 1;
            }
            return tr.report;
          }
        }

        return r;
      }).toList();

      if (crewLoadDelta.isNotEmpty) {
        crews = crews
            .map(
              (c) => c.copyWith(
                activeWorkload: max(
                  0,
                  c.activeWorkload + (crewLoadDelta[c.id] ?? 0),
                ),
              ),
            )
            .toList();
      }
    }

    final endTime = startTime.add(stepInterval * max(0, totalSteps - 1));
    final collected = reports
        .where((r) => r.status == ReportStatus.collected)
        .toList();
    var overdueCount = 0;
    var compliantCount = 0;
    var totalResolutionMs = 0;

    for (final r in reports) {
      final policy = policiesBySeverity[r.severity];
      if (policy != null && slaEngine.isOverdue(r, policy, endTime)) {
        overdueCount++;
      }
      if (r.status == ReportStatus.collected && r.collectedAt != null) {
        totalResolutionMs += r.collectedAt!
            .difference(r.reportedAt)
            .inMilliseconds;
        final withinPolicy =
            policy == null ||
            r.collectedAt!.difference(r.reportedAt) <=
                policy.maxResolutionDuration;
        if (withinPolicy) compliantCount++;
      }
    }

    final result = SimulationRunResult(
      runId: runId,
      seed: seed,
      scenarioName: scenarioName,
      strategyMode: config.mode,
      totalReports: reports.length,
      collectedCount: collected.length,
      overdueCount: overdueCount,
      slaComplianceRate: collected.isEmpty
          ? 0.0
          : compliantCount / collected.length,
      averageResolutionTime: collected.isEmpty
          ? Duration.zero
          : Duration(milliseconds: totalResolutionMs ~/ collected.length),
      workloadSpread: slaEngine.workloadSpread(crews),
      missedPickupCountsByWard: slaEngine.missedPickupCountsByWard(
        reports,
        policiesBySeverity,
        endTime,
      ),
    );

    return SimulationOutcome(
      result: result,
      finalReports: reports,
      finalCrews: crews,
      logs: logs,
    );
  }

  int _maxCompletionsForCrew(ContractorCrew crew) {
    if (!crew.isActive) return 0;
    return switch (crew.availability) {
      CrewAvailability.operational => 2,
      CrewAvailability.delayed => 1,
      CrewAvailability.breakdown || CrewAvailability.offline => 0,
    };
  }
}
