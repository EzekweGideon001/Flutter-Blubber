import 'package:flutter_test/flutter_test.dart';

import 'package:waste_management_app/data/default_policies.dart';
import 'package:waste_management_app/data/scenario_presets.dart';
import 'package:waste_management_app/data/seed_wards_and_crews.dart';
import 'package:waste_management_app/data/synthetic_stream_generator.dart';
import 'package:waste_management_app/engines/dispatch_engine.dart';
import 'package:waste_management_app/engines/report_lifecycle_engine.dart';
import 'package:waste_management_app/engines/simulation_engine.dart';
import 'package:waste_management_app/engines/sla_accountability_engine.dart';
import 'package:waste_management_app/models/contractor_crew.dart';
import 'package:waste_management_app/models/dispatch_rule_config.dart';
import 'package:waste_management_app/models/waste_report.dart';
import 'package:waste_management_app/state/app_controller.dart';

void main() {
  final baseTime = DateTime(2026, 7, 1, 8, 0);
  final wardsById = {for (final w in SeedWardsAndCrews.wards) w.id: w};

  group('ContractorCrew', () {
    test('offline crews cannot accept tasks', () {
      const crew = ContractorCrew(
        id: 'offline-crew',
        name: 'Offline Crew',
        assignedWardIds: ['w_sur_iponri'],
        availability: CrewAvailability.offline,
      );

      expect(crew.canAcceptTask, isFalse);
    });
  });

  group('ReportLifecycleEngine', () {
    const lifecycle = ReportLifecycleEngine();

    test('validates legal transitions and blocks invalid jumps', () {
      final report = WasteReport(
        id: 'R-1',
        wardId: 'w_sur_iponri',
        landmarkNotes: 'Near junction',
        severity: ReportSeverity.high,
        reportedAt: baseTime,
      );

      final assigned = lifecycle.transition(
        report: report,
        targetStatus: ReportStatus.assigned,
        timestamp: baseTime.add(const Duration(minutes: 15)),
        actorRole: 'dispatcher',
        logId: 'L-1',
        contractorId: 'psp_century_cleaners',
      );
      expect(assigned.isValid, isTrue);
      expect(assigned.report.status, ReportStatus.assigned);
      expect(assigned.report.assignedContractorId, 'psp_century_cleaners');

      final invalid = lifecycle.transition(
        report: assigned.report,
        targetStatus: ReportStatus.collected,
        timestamp: baseTime.add(const Duration(hours: 1)),
        actorRole: 'contractor',
        logId: 'L-2',
      );
      expect(invalid.isValid, isFalse);
      expect(invalid.errorMessage, isNotNull);
    });
  });

  group('DispatchEngine & SlaAccountabilityEngine', () {
    const dispatchEngine = DispatchEngine();
    const slaEngine = SlaAccountabilityEngine();

    test('rule-based dispatch overflows busy or unavailable home crews', () {
      final homeCrew = SeedWardsAndCrews.crews.first.copyWith(
        maxCapacity: 20,
        activeWorkload: 17,
      );
      final overflowCrew = SeedWardsAndCrews.crews[1].copyWith(
        activeWorkload: 0,
      );
      final report = WasteReport(
        id: 'R-9',
        wardId: homeCrew.assignedWardIds.first,
        landmarkNotes: 'Main gate',
        severity: ReportSeverity.high,
        reportedAt: baseTime,
      );

      for (final home in [
        homeCrew,
        homeCrew.copyWith(availability: CrewAvailability.breakdown),
      ]) {
        final result = dispatchEngine.dispatch(
          reports: [report],
          crews: [home, overflowCrew],
          wardsById: wardsById,
          config: const DispatchRuleConfig(
            mode: DispatchStrategyMode.ruleBased,
          ),
          timestamp: baseTime.add(const Duration(hours: 1)),
          logIdPrefix: 'OVERFLOW',
        );

        expect(result.reports.single.assignedContractorId, overflowCrew.id);
      }
    });

    test('assigns open reports and updates crew activeWorkload', () {
      final reports = [
        WasteReport(
          id: 'R-10',
          wardId: 'w_sur_iponri',
          landmarkNotes: 'Main gate',
          severity: ReportSeverity.critical,
          reportedAt: baseTime,
        ),
        WasteReport(
          id: 'R-11',
          wardId: 'w_ikj_alausa',
          landmarkNotes: 'Alausa secretariat',
          severity: ReportSeverity.medium,
          reportedAt: baseTime.add(const Duration(minutes: 10)),
        ),
      ];

      final res = dispatchEngine.dispatch(
        reports: reports,
        crews: SeedWardsAndCrews.crews,
        wardsById: wardsById,
        config: DefaultPolicies.defaultRuleConfig,
        timestamp: baseTime.add(const Duration(minutes: 20)),
        logIdPrefix: 'BATCH',
      );

      expect(res.assignedCount, 2);
      expect(
        res.reports.every((r) => r.status == ReportStatus.assigned),
        isTrue,
      );
      expect(res.crews.fold<int>(0, (sum, c) => sum + c.activeWorkload), 2);
    });

    test('detects SLA escalation risk and overdue breach accurately', () {
      final criticalPolicy =
          DefaultPolicies.slaBySeverity[ReportSeverity.critical]!;
      final report = WasteReport(
        id: 'R-20',
        wardId: 'w_iti_ramoni',
        landmarkNotes: 'Drainage',
        severity: ReportSeverity.critical,
        reportedAt: baseTime,
      );

      final tenHoursLater = baseTime.add(const Duration(hours: 10));
      expect(
        slaEngine.isAtEscalationRisk(report, criticalPolicy, tenHoursLater),
        isTrue,
      );
      expect(
        slaEngine.isOverdue(report, criticalPolicy, tenHoursLater),
        isFalse,
      );

      final thirteenHoursLater = baseTime.add(const Duration(hours: 13));
      expect(
        slaEngine.isOverdue(report, criticalPolicy, thirteenHoursLater),
        isTrue,
      );
    });
  });

  group('SimulationEngine determinism', () {
    const simEngine = SimulationEngine();
    const generator = SyntheticStreamGenerator();

    SimulationOutcome runPreset(
      ScenarioPreset preset,
      DispatchStrategyMode mode,
    ) => simEngine.run(
      runId: '${preset.id}_${mode.name}',
      seed: preset.seed,
      scenarioName: preset.name,
      startTime: baseTime,
      stepInterval: preset.stepInterval,
      totalSteps: preset.totalSteps,
      wards: SeedWardsAndCrews.wards,
      initialCrews: SeedWardsAndCrews.crews,
      policiesBySeverity: DefaultPolicies.slaBySeverity,
      config: DispatchRuleConfig(mode: mode),
      faults: preset.faults,
      generateStepReports: (rng, stepTime, step) => generator.generateForStep(
        rng: rng,
        stepTime: stepTime,
        step: step,
        wards: SeedWardsAndCrews.wards,
        preset: preset,
      ),
    );

    test('rule-based dispatch improves stress and breakdown metrics', () {
      final stressPresets = ScenarioPresets.all.where(
        (preset) => preset.surgeStep != null,
      );

      for (final preset in stressPresets) {
        final baseline = runPreset(preset, DispatchStrategyMode.baselineFcfs);
        final ruleBased = runPreset(preset, DispatchStrategyMode.ruleBased);

        expect(
          ruleBased.result.collectedCount,
          greaterThan(baseline.result.collectedCount),
          reason: preset.name,
        );
        expect(
          ruleBased.result.overdueCount,
          lessThan(baseline.result.overdueCount),
          reason: preset.name,
        );
        expect(
          ruleBased.result.slaComplianceRate,
          greaterThan(baseline.result.slaComplianceRate),
          reason: preset.name,
        );
        expect(
          ruleBased.result.workloadSpread,
          lessThan(baseline.result.workloadSpread),
          reason: preset.name,
        );
      }
    });

    test('moderate daily load stays within reasonable bounds', () {
      final moderate = ScenarioPresets.all.singleWhere(
        (preset) => preset.id == 'baseline_routine',
      );
      final result = runPreset(moderate, DispatchStrategyMode.ruleBased).result;

      expect(result.collectedCount, greaterThan(result.totalReports ~/ 3));
      expect(result.overdueCount, lessThan(result.totalReports ~/ 3));
      expect(result.slaComplianceRate, greaterThan(0.75));
      expect(result.workloadSpread, lessThan(1.0));
    });

    test('produces identical results for identical seed and preset', () {
      final preset = ScenarioPresets.all.first;

      SimulationOutcome runOnce() => simEngine.run(
        runId: 'RUN_A',
        seed: preset.seed,
        scenarioName: preset.name,
        startTime: baseTime,
        stepInterval: preset.stepInterval,
        totalSteps: preset.totalSteps,
        wards: SeedWardsAndCrews.wards,
        initialCrews: SeedWardsAndCrews.crews,
        policiesBySeverity: DefaultPolicies.slaBySeverity,
        config: const DispatchRuleConfig(mode: DispatchStrategyMode.ruleBased),
        faults: preset.faults,
        generateStepReports: (rng, stepTime, step) => generator.generateForStep(
          rng: rng,
          stepTime: stepTime,
          step: step,
          wards: SeedWardsAndCrews.wards,
          preset: preset,
        ),
      );

      final first = runOnce();
      final second = runOnce();

      expect(first.result.totalReports, second.result.totalReports);
      expect(first.result.collectedCount, second.result.collectedCount);
      expect(first.result.overdueCount, second.result.overdueCount);
      expect(first.result.slaComplianceRate, second.result.slaComplianceRate);
      expect(first.result.workloadSpread, second.result.workloadSpread);
    });
  });

  group('AppController multi-role state sync', () {
    test('shares report creation, dispatch, and contractor completion', () {
      final controller = AppController();
      addTearDown(controller.dispose);

      controller.submitReport(
        wardId: 'w_ikj_alausa',
        landmarkNotes: 'Market lane pile-up',
        severity: ReportSeverity.high,
      );
      expect(controller.reports.first.id, 'RPT-1003');
      expect(controller.reports.first.status, ReportStatus.reported);

      controller.runDispatchBatch();
      final dispatched = controller.reports.firstWhere(
        (r) => r.id == 'RPT-1003',
      );
      expect(dispatched.status, ReportStatus.assigned);
      expect(dispatched.assignedContractorId, isNotNull);

      final crewId = dispatched.assignedContractorId!;
      controller.setActiveContractor(crewId);

      expect(
        controller.transitionReport(
          reportId: dispatched.id,
          targetStatus: ReportStatus.inProgress,
          actorRole: 'contractor:$crewId',
        ),
        isNull,
      );
      expect(
        controller.transitionReport(
          reportId: dispatched.id,
          targetStatus: ReportStatus.collected,
          actorRole: 'contractor:$crewId',
        ),
        isNull,
      );

      final updated = controller.reports.firstWhere(
        (r) => r.id == dispatched.id,
      );
      expect(updated.status, ReportStatus.collected);
      expect(updated.collectedAt, isNotNull);
    });
  });
}
