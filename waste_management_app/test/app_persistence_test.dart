import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste_management_app/data/scenario_presets.dart';
import 'package:waste_management_app/models/contractor_crew.dart';
import 'package:waste_management_app/models/dispatch_rule_config.dart';
import 'package:waste_management_app/models/waste_report.dart';
import 'package:waste_management_app/state/app_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'operations, audit logs, and simulation history survive restart',
    () async {
      SharedPreferences.setMockInitialValues({});
      final controller = AppController();
      await controller.restorePersistedState();
      controller.submitReport(
        wardId: controller.wards.first.id,
        landmarkNotes: 'Persistent test report',
        severity: ReportSeverity.high,
      );
      controller.setCrewAvailability(
        controller.crews.first.id,
        CrewAvailability.delayed,
      );
      controller.runSimulation(
        preset: ScenarioPresets.all.first,
        mode: DispatchStrategyMode.ruleBased,
      );
      await controller.flushPersistence();
      controller.dispose();

      final restored = AppController();
      addTearDown(restored.dispose);
      await restored.restorePersistedState();

      expect(
        restored.reports.any(
          (report) => report.landmarkNotes == 'Persistent test report',
        ),
        isTrue,
      );
      expect(restored.logs, isNotEmpty);
      expect(restored.crews.first.availability, CrewAvailability.delayed);
      expect(restored.simulationHistory, hasLength(1));
    },
  );

  test('each simulation run gets a new seed and request stream', () {
    final controller = AppController();
    addTearDown(controller.dispose);
    final preset = ScenarioPresets.all.first;

    final first = controller.runSimulation(
      preset: preset,
      mode: DispatchStrategyMode.ruleBased,
    );
    final second = controller.runSimulation(
      preset: preset,
      mode: DispatchStrategyMode.ruleBased,
    );

    expect(first.result.seed, isNot(second.result.seed));
    expect(first.result.scenarioName, isNot(second.result.scenarioName));
    expect(
      first.finalReports.map((report) => report.id).toSet(),
      isNot(second.finalReports.map((report) => report.id).toSet()),
    );
  });

  test('strategy comparison reuses one randomized workload', () {
    final controller = AppController();
    addTearDown(controller.dispose);

    final outcomes = controller.runSimulationComparison(
      preset: ScenarioPresets.all.first,
    );

    expect(outcomes, hasLength(2));
    expect(outcomes[0].result.seed, outcomes[1].result.seed);
    expect(outcomes[0].result.totalReports, outcomes[1].result.totalReports);
    expect(outcomes[0].result.runId, isNot(outcomes[1].result.runId));
  });

  test('live clock uses real time and the skip advances it by two hours', () {
    final controller = AppController();
    addTearDown(controller.dispose);
    final before = DateTime.now().toUtc();

    expect(controller.currentClock.isUtc, isTrue);
    expect(
      controller.currentClock.difference(before).inSeconds.abs(),
      lessThan(2),
    );

    controller.advanceClock(const Duration(hours: 2));
    final offset = controller.currentClock.difference(DateTime.now().toUtc());
    expect(offset, greaterThan(const Duration(hours: 1, minutes: 59)));
    expect(offset, lessThan(const Duration(hours: 2, minutes: 1)));
  });
}
