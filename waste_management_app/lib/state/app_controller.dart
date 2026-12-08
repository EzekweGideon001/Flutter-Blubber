import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/default_policies.dart';
import '../data/scenario_presets.dart';
import '../data/seed_wards_and_crews.dart';
import '../data/synthetic_stream_generator.dart';
import '../engines/dispatch_engine.dart';
import '../engines/report_lifecycle_engine.dart';
import '../engines/simulation_engine.dart';
import '../engines/sla_accountability_engine.dart';
import '../models/contractor_crew.dart';
import '../models/dispatch_log.dart';
import '../models/dispatch_rule_config.dart';
import '../models/simulation_run_result.dart';
import '../models/sla_policy.dart';
import '../models/waste_report.dart';
import '../models/zone_ward.dart';
import 'app_persistence.dart';

enum AppRole { reporter, contractor, supervisor }

class AppController extends ChangeNotifier {
  AppController({
    this.lifecycleEngine = const ReportLifecycleEngine(),
    this.dispatchEngine = const DispatchEngine(),
    this.slaEngine = const SlaAccountabilityEngine(),
    this.simulationEngine = const SimulationEngine(),
    this.streamGenerator = const SyntheticStreamGenerator(),
    AppPersistence? persistence,
  }) : _persistence = persistence ?? AppPersistence() {
    resetLiveOperations();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      currentClock = _currentUtcTime().add(_clockOffset);
      notifyListeners();
    });
  }

  final ReportLifecycleEngine lifecycleEngine;
  final DispatchEngine dispatchEngine;
  final SlaAccountabilityEngine slaEngine;
  final SimulationEngine simulationEngine;
  final SyntheticStreamGenerator streamGenerator;
  final AppPersistence _persistence;
  late final Timer _clockTimer;
  Future<void> _saveQueue = Future<void>.value();
  Duration _clockOffset = Duration.zero;
  bool _restored = false;

  // Multi-role testing state: active single-shell role + split-view toggle + active crew context
  AppRole activeRole = AppRole.supervisor;
  bool multiShellSplitView = true;
  String activeContractorId = SeedWardsAndCrews.crews.first.id;

  // Shared live operational state
  List<ZoneWard> wards = const <ZoneWard>[];
  List<ContractorCrew> crews = const <ContractorCrew>[];
  List<WasteReport> reports = const <WasteReport>[];
  List<DispatchLog> logs = const <DispatchLog>[];
  Map<ReportSeverity, SlaPolicy> policies = DefaultPolicies.slaBySeverity;
  DispatchRuleConfig ruleConfig = DefaultPolicies.defaultRuleConfig;
  late DateTime currentClock;

  // Simulation testbed state
  List<SimulationRunResult> simulationHistory = const <SimulationRunResult>[];
  int _seq = 1;

  Map<String, ZoneWard> get wardsById => {for (final w in wards) w.id: w};

  static DateTime _currentUtcTime() => DateTime.now().toUtc();

  Future<void> restorePersistedState() async {
    final state = await _persistence.load();
    if (state != null) _restoreState(state);
    currentClock = _currentUtcTime().add(_clockOffset);
    _restored = true;
    notifyListeners();
  }

  void _restoreState(Map<String, dynamic> state) {
    _clockOffset = Duration(
      milliseconds: state['clockOffsetMilliseconds'] as int? ?? 0,
    );
    if (state['reports'] is List) {
      reports = _decodeList(
        state['reports'],
        (json) => WasteReport(
          id: json['id'] as String,
          wardId: json['wardId'] as String,
          landmarkNotes: json['landmarkNotes'] as String,
          severity: ReportSeverity.values.byName(json['severity'] as String),
          reportedAt: DateTime.parse(json['reportedAt'] as String),
          status: ReportStatus.values.byName(json['status'] as String),
          photoReference: json['photoReference'] as String?,
          assignedContractorId: json['assignedContractorId'] as String?,
          assignedAt: _date(json['assignedAt']),
          startedAt: _date(json['startedAt']),
          collectedAt: _date(json['collectedAt']),
          escalatedAt: _date(json['escalatedAt']),
          escalationReason: json['escalationReason'] as String?,
        ),
      );
    }
    if (state['crews'] is List) {
      crews = _decodeList(
        state['crews'],
        (json) => ContractorCrew(
          id: json['id'] as String,
          name: json['name'] as String,
          assignedWardIds: List<String>.from(json['assignedWardIds'] as List),
          maxCapacity: json['maxCapacity'] as int,
          activeWorkload: json['activeWorkload'] as int,
          isActive: json['isActive'] as bool,
          availability: CrewAvailability.values.byName(
            json['availability'] as String,
          ),
        ),
      );
    }
    if (state['logs'] is List) {
      logs = _decodeList(
        state['logs'],
        (json) => DispatchLog(
          id: json['id'] as String,
          reportId: json['reportId'] as String,
          timestamp: DateTime.parse(json['timestamp'] as String),
          actorRole: json['actorRole'] as String,
          action: json['action'] as String,
          fromStatus: json['fromStatus'] == null
              ? null
              : ReportStatus.values.byName(json['fromStatus'] as String),
          toStatus: json['toStatus'] == null
              ? null
              : ReportStatus.values.byName(json['toStatus'] as String),
          contractorId: json['contractorId'] as String?,
          rationale: json['rationale'] as String?,
          accepted: json['accepted'] as bool,
          simulationRunId: json['simulationRunId'] as String?,
        ),
      );
    }
    if (state['simulationHistory'] is List) {
      simulationHistory = _decodeList(
        state['simulationHistory'],
        (json) => SimulationRunResult(
          runId: json['runId'] as String,
          seed: json['seed'] as int,
          scenarioName: json['scenarioName'] as String,
          strategyMode: DispatchStrategyMode.values.byName(
            json['strategyMode'] as String,
          ),
          totalReports: json['totalReports'] as int,
          collectedCount: json['collectedCount'] as int,
          overdueCount: json['overdueCount'] as int,
          slaComplianceRate: (json['slaComplianceRate'] as num).toDouble(),
          averageResolutionTime: Duration(
            milliseconds: json['averageResolutionMilliseconds'] as int,
          ),
          workloadSpread: (json['workloadSpread'] as num).toDouble(),
          missedPickupCountsByWard: Map<String, int>.from(
            json['missedPickupCountsByWard'] as Map,
          ),
        ),
      );
    }
    _seq = state['sequence'] as int? ?? _seq;
    activeRole = AppRole.values.byName(
      state['activeRole'] as String? ?? activeRole.name,
    );
    multiShellSplitView =
        state['multiShellSplitView'] as bool? ?? multiShellSplitView;
    activeContractorId =
        state['activeContractorId'] as String? ?? activeContractorId;
    final mode = state['dispatchMode'] as String?;
    if (mode != null) {
      ruleConfig = ruleConfig.copyWith(
        mode: DispatchStrategyMode.values.byName(mode),
      );
    }
  }

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.parse(value as String);

  static List<T> _decodeList<T>(
    Object? value,
    T Function(Map<String, dynamic>) decode,
  ) => (value as List)
      .map((item) => decode(Map<String, dynamic>.from(item as Map)))
      .toList();

  Map<String, Object?> _encodeState() => {
    'clockOffsetMilliseconds': _clockOffset.inMilliseconds,
    'reports': reports
        .map(
          (report) => {
            'id': report.id,
            'wardId': report.wardId,
            'landmarkNotes': report.landmarkNotes,
            'severity': report.severity.name,
            'reportedAt': report.reportedAt.toIso8601String(),
            'status': report.status.name,
            'photoReference': report.photoReference,
            'assignedContractorId': report.assignedContractorId,
            'assignedAt': report.assignedAt?.toIso8601String(),
            'startedAt': report.startedAt?.toIso8601String(),
            'collectedAt': report.collectedAt?.toIso8601String(),
            'escalatedAt': report.escalatedAt?.toIso8601String(),
            'escalationReason': report.escalationReason,
          },
        )
        .toList(),
    'crews': crews
        .map(
          (crew) => {
            'id': crew.id,
            'name': crew.name,
            'assignedWardIds': crew.assignedWardIds,
            'maxCapacity': crew.maxCapacity,
            'activeWorkload': crew.activeWorkload,
            'isActive': crew.isActive,
            'availability': crew.availability.name,
          },
        )
        .toList(),
    'logs': logs
        .map(
          (log) => {
            'id': log.id,
            'reportId': log.reportId,
            'timestamp': log.timestamp.toIso8601String(),
            'actorRole': log.actorRole,
            'action': log.action,
            'fromStatus': log.fromStatus?.name,
            'toStatus': log.toStatus?.name,
            'contractorId': log.contractorId,
            'rationale': log.rationale,
            'accepted': log.accepted,
            'simulationRunId': log.simulationRunId,
          },
        )
        .toList(),
    'simulationHistory': simulationHistory
        .map(
          (run) => {
            'runId': run.runId,
            'seed': run.seed,
            'scenarioName': run.scenarioName,
            'strategyMode': run.strategyMode.name,
            'totalReports': run.totalReports,
            'collectedCount': run.collectedCount,
            'overdueCount': run.overdueCount,
            'slaComplianceRate': run.slaComplianceRate,
            'averageResolutionMilliseconds':
                run.averageResolutionTime.inMilliseconds,
            'workloadSpread': run.workloadSpread,
            'missedPickupCountsByWard': run.missedPickupCountsByWard,
          },
        )
        .toList(),
    'sequence': _seq,
    'activeRole': activeRole.name,
    'multiShellSplitView': multiShellSplitView,
    'activeContractorId': activeContractorId,
    'dispatchMode': ruleConfig.mode.name,
  };

  void _saveState() {
    if (!_restored) return;
    final snapshot = _encodeState();
    _saveQueue = _saveQueue.then((_) => _persistence.save(snapshot)).catchError(
      (Object error, StackTrace stackTrace) {
        debugPrint('Could not persist application state: $error');
        debugPrintStack(stackTrace: stackTrace);
      },
    );
  }

  Future<void> flushPersistence() => _saveQueue;

  void _notifyAndSave() {
    notifyListeners();
    _saveState();
  }

  void setActiveRole(AppRole role) {
    activeRole = role;
    _notifyAndSave();
  }

  void toggleSplitView(bool enabled) {
    multiShellSplitView = enabled;
    _notifyAndSave();
  }

  void setActiveContractor(String contractorId) {
    activeContractorId = contractorId;
    _notifyAndSave();
  }

  void updateRuleConfig(DispatchRuleConfig config) {
    ruleConfig = config;
    _notifyAndSave();
  }

  void resetLiveOperations() {
    wards = [...SeedWardsAndCrews.wards];
    crews = [...SeedWardsAndCrews.crews];
    _clockOffset = Duration.zero;
    currentClock = _currentUtcTime();
    reports = <WasteReport>[
      WasteReport(
        id: 'RPT-1001',
        wardId: 'w_sur_iponri',
        landmarkNotes: 'Overflowing bin near Iponri Bus Stop',
        severity: ReportSeverity.high,
        reportedAt: currentClock.subtract(const Duration(hours: 2)),
      ),
      WasteReport(
        id: 'RPT-1002',
        wardId: 'w_iti_ramoni',
        landmarkNotes: 'Blocked drainage junction at Ramoni',
        severity: ReportSeverity.critical,
        reportedAt: currentClock.subtract(const Duration(hours: 3)),
      ),
    ];
    logs = <DispatchLog>[];
    _seq = 1;
    _notifyAndSave();
  }

  void advanceClock(Duration delta) {
    _clockOffset += delta;
    currentClock = _currentUtcTime().add(_clockOffset);
    _notifyAndSave();
  }

  void submitReport({
    required String wardId,
    required String landmarkNotes,
    required ReportSeverity severity,
    String? photoReference,
  }) {
    final id = 'RPT-${1002 + _seq++}';
    final report = WasteReport(
      id: id,
      wardId: wardId,
      landmarkNotes: landmarkNotes,
      severity: severity,
      reportedAt: currentClock,
      photoReference: photoReference,
    );
    reports = [report, ...reports];
    logs = [
      DispatchLog(
        id: 'LOG-${_seq++}',
        reportId: id,
        timestamp: currentClock,
        actorRole: 'reporter',
        action: 'REPORT_CREATED',
        toStatus: ReportStatus.reported,
      ),
      ...logs,
    ];
    _notifyAndSave();
  }

  void runDispatchBatch() {
    final res = dispatchEngine.dispatch(
      reports: reports,
      crews: crews,
      wardsById: wardsById,
      config: ruleConfig,
      timestamp: currentClock,
      logIdPrefix: 'LOG-${_seq++}',
    );
    reports = res.reports;
    crews = res.crews;
    logs = [...res.logs.reversed, ...logs];
    _notifyAndSave();
  }

  String? transitionReport({
    required String reportId,
    required ReportStatus targetStatus,
    required String actorRole,
    String? contractorId,
    String? rationale,
  }) {
    final idx = reports.indexWhere((r) => r.id == reportId);
    if (idx == -1) return 'Report not found';
    final current = reports[idx];

    final res = lifecycleEngine.transition(
      report: current,
      targetStatus: targetStatus,
      timestamp: currentClock,
      actorRole: actorRole,
      logId: 'LOG-${_seq++}',
      contractorId: contractorId,
      rationale: rationale,
    );

    logs = [res.log, ...logs];
    if (!res.isValid) {
      _notifyAndSave();
      return res.errorMessage;
    }

    reports = [...reports]..[idx] = res.report;

    final crewId = res.report.assignedContractorId;
    if (crewId != null) {
      final delta = switch ((current.status, targetStatus)) {
        (ReportStatus.reported, ReportStatus.assigned) => 1,
        (ReportStatus.escalated, ReportStatus.assigned) => 1,
        (ReportStatus.inProgress, ReportStatus.collected) => -1,
        _ => 0,
      };
      if (delta != 0) {
        crews = crews
            .map(
              (c) => c.id == crewId
                  ? c.copyWith(
                      activeWorkload: (c.activeWorkload + delta).clamp(0, 999),
                    )
                  : c,
            )
            .toList();
      }
    }

    _notifyAndSave();
    return null;
  }

  void setCrewAvailability(String crewId, CrewAvailability availability) {
    crews = crews
        .map((c) => c.id == crewId ? c.copyWith(availability: availability) : c)
        .toList();
    _notifyAndSave();
  }

  SimulationOutcome runSimulation({
    required ScenarioPreset preset,
    required DispatchStrategyMode mode,
  }) => _executeSimulation(preset: _randomizeScenario(preset), mode: mode);

  List<SimulationOutcome> runSimulationComparison({
    required ScenarioPreset preset,
  }) {
    final randomizedPreset = _randomizeScenario(preset);
    return [
      _executeSimulation(
        preset: randomizedPreset,
        mode: DispatchStrategyMode.baselineFcfs,
      ),
      _executeSimulation(
        preset: randomizedPreset,
        mode: DispatchStrategyMode.ruleBased,
      ),
    ];
  }

  ScenarioPreset _randomizeScenario(ScenarioPreset preset) {
    final random = Random.secure();
    final seed = random.nextInt(0x7fffffff);
    final totalSteps = (preset.totalSteps + random.nextInt(5) - 2)
        .clamp(4, preset.totalSteps + 2)
        .toInt();
    final surgeStep = preset.surgeStep == null
        ? null
        : ((preset.surgeStep! / preset.totalSteps) * totalSteps)
              .round()
              .clamp(1, totalSteps - 1)
              .toInt();
    return ScenarioPreset(
      id: '${preset.id}_$seed',
      name: preset.name,
      seed: seed,
      totalSteps: totalSteps,
      stepInterval: preset.stepInterval,
      dailyBaseReports: max(
        1,
        (preset.dailyBaseReports * (0.8 + random.nextDouble() * 0.4)).round(),
      ),
      surgeStep: surgeStep,
      surgeMultiplier:
          preset.surgeMultiplier * (0.85 + random.nextDouble() * 0.3),
      faults: preset.faults.map((fault) {
        final expectedStep =
            ((fault.stepIndex / preset.totalSteps) * totalSteps).round();
        final stepIndex = (expectedStep + random.nextInt(5) - 2)
            .clamp(0, totalSteps - 1)
            .toInt();
        return FaultEvent(
          stepIndex: stepIndex,
          crewId: fault.crewId,
          availability: fault.availability,
          neglectWardId: fault.neglectWardId,
        );
      }).toList(),
    );
  }

  SimulationOutcome _executeSimulation({
    required ScenarioPreset preset,
    required DispatchStrategyMode mode,
  }) {
    final config = ruleConfig.copyWith(mode: mode);
    final runId = 'SIM-${_seq++}';
    final outcome = simulationEngine.run(
      runId: runId,
      seed: preset.seed,
      scenarioName: '${preset.name} • Random run $runId',
      startTime: currentClock,
      stepInterval: preset.stepInterval,
      totalSteps: preset.totalSteps,
      wards: SeedWardsAndCrews.wards,
      initialCrews: SeedWardsAndCrews.crews,
      policiesBySeverity: policies,
      config: config,
      faults: preset.faults,
      generateStepReports: (rng, stepTime, step) =>
          streamGenerator.generateForStep(
            rng: rng,
            stepTime: stepTime,
            step: step,
            wards: SeedWardsAndCrews.wards,
            preset: preset,
          ),
    );
    simulationHistory = [outcome.result, ...simulationHistory];
    _notifyAndSave();
    return outcome;
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }
}
