import 'package:flutter/foundation.dart';

import '../data/default_policies.dart';
import '../data/seed_wards_and_crews.dart';
import '../engines/dispatch_engine.dart';
import '../engines/report_lifecycle_engine.dart';
import '../engines/sla_accountability_engine.dart';
import '../models/contractor_crew.dart';
import '../models/dispatch_log.dart';
import '../models/dispatch_rule_config.dart';
import '../models/sla_policy.dart';
import '../models/waste_report.dart';
import '../models/zone_ward.dart';

class OperationalQueueState extends ChangeNotifier {
  OperationalQueueState({
    this.lifecycleEngine = const ReportLifecycleEngine(),
    this.dispatchEngine = const DispatchEngine(),
    this.slaEngine = const SlaAccountabilityEngine(),
  }) {
    reset();
  }

  final ReportLifecycleEngine lifecycleEngine;
  final DispatchEngine dispatchEngine;
  final SlaAccountabilityEngine slaEngine;

  List<ZoneWard> wards = const <ZoneWard>[];
  List<ContractorCrew> crews = const <ContractorCrew>[];
  List<WasteReport> reports = const <WasteReport>[];
  List<DispatchLog> logs = const <DispatchLog>[];
  Map<ReportSeverity, SlaPolicy> policies = DefaultPolicies.slaBySeverity;
  DispatchRuleConfig ruleConfig = DefaultPolicies.defaultRuleConfig;
  DateTime clock = DateTime(2026, 7, 1, 8, 0);

  int _seq = 1;

  Map<String, ZoneWard> get wardsById => {for (final w in wards) w.id: w};

  List<WasteReport> openReports() =>
      reports.where((r) => r.status == ReportStatus.reported).toList();

  List<WasteReport> tasksForCrew(String crewId) =>
      reports.where((r) => r.assignedContractorId == crewId).toList();

  void reset() {
    wards = [...SeedWardsAndCrews.wards];
    crews = [...SeedWardsAndCrews.crews];
    clock = DateTime(2026, 7, 1, 8, 0);
    reports = <WasteReport>[
      WasteReport(
        id: 'RPT-1001',
        wardId: 'w_sur_iponri',
        landmarkNotes: 'Overflowing bin near Iponri Bus Stop',
        severity: ReportSeverity.high,
        reportedAt: clock.subtract(const Duration(hours: 2)),
      ),
      WasteReport(
        id: 'RPT-1002',
        wardId: 'w_iti_ramoni',
        landmarkNotes: 'Blocked drainage junction at Ramoni',
        severity: ReportSeverity.critical,
        reportedAt: clock.subtract(const Duration(hours: 3)),
      ),
    ];
    logs = <DispatchLog>[];
    _seq = 1;
    notifyListeners();
  }

  void advanceClock(Duration delta) {
    clock = clock.add(delta);
    notifyListeners();
  }

  void updateRuleConfig(DispatchRuleConfig config) {
    ruleConfig = config;
    notifyListeners();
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
      reportedAt: clock,
      photoReference: photoReference,
    );
    reports = [report, ...reports];
    logs = [
      DispatchLog(
        id: 'LOG-${_seq++}',
        reportId: id,
        timestamp: clock,
        actorRole: 'reporter',
        action: 'REPORT_CREATED',
        toStatus: ReportStatus.reported,
      ),
      ...logs,
    ];
    notifyListeners();
  }

  void runDispatch() {
    final res = dispatchEngine.dispatch(
      reports: reports,
      crews: crews,
      wardsById: wardsById,
      config: ruleConfig,
      timestamp: clock,
      logIdPrefix: 'LOG-${_seq++}',
    );
    reports = res.reports;
    crews = res.crews;
    logs = [...res.logs.reversed, ...logs];
    notifyListeners();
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
      timestamp: clock,
      actorRole: actorRole,
      logId: 'LOG-${_seq++}',
      contractorId: contractorId,
      rationale: rationale,
    );

    logs = [res.log, ...logs];
    if (!res.isValid) {
      notifyListeners();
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
            .map((c) => c.id == crewId
                ? c.copyWith(
                    activeWorkload: (c.activeWorkload + delta).clamp(0, 999),
                  )
                : c)
            .toList();
      }
    }

    notifyListeners();
    return null;
  }

  void setCrewAvailability(String crewId, CrewAvailability availability) {
    crews = crews
        .map((c) => c.id == crewId ? c.copyWith(availability: availability) : c)
        .toList();
    notifyListeners();
  }
}