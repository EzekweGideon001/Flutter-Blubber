import 'package:flutter/foundation.dart';

import '../data/default_policies.dart';
import '../data/scenario_presets.dart';
import '../data/seed_wards_and_crews.dart';
import '../data/synthetic_stream_generator.dart';
import '../engines/simulation_engine.dart';
import '../models/dispatch_rule_config.dart';
import '../models/simulation_run_result.dart';
import '../models/sla_policy.dart';
import '../models/waste_report.dart';

class SimulationBenchmarkState extends ChangeNotifier {
  SimulationBenchmarkState({
    this.simulationEngine = const SimulationEngine(),
    this.streamGenerator = const SyntheticStreamGenerator(),
    this.policies = DefaultPolicies.slaBySeverity,
  });

  final SimulationEngine simulationEngine;
  final SyntheticStreamGenerator streamGenerator;
  final Map<ReportSeverity, SlaPolicy> policies;

  List<SimulationRunResult> runs = const <SimulationRunResult>[];
  SimulationOutcome? lastOutcome;
  int _runSeq = 1;

  SimulationOutcome run({
    required ScenarioPreset preset,
    required DispatchStrategyMode mode,
    DispatchRuleConfig baseConfig = DefaultPolicies.defaultRuleConfig,
  }) {
    final outcome = simulationEngine.run(
      runId: 'SIM-${_runSeq++}',
      seed: preset.seed,
      scenarioName: preset.name,
      startTime: DateTime(2026, 7, 1, 6, 0),
      stepInterval: preset.stepInterval,
      totalSteps: preset.totalSteps,
      wards: SeedWardsAndCrews.wards,
      initialCrews: SeedWardsAndCrews.crews,
      policiesBySeverity: policies,
      config: baseConfig.copyWith(mode: mode),
      faults: preset.faults,
      generateStepReports: (rng, stepTime, step) => streamGenerator.generateForStep(
        rng: rng,
        stepTime: stepTime,
        step: step,
        wards: SeedWardsAndCrews.wards,
        preset: preset,
      ),
    );
    lastOutcome = outcome;
    runs = [outcome.result, ...runs];
    notifyListeners();
    return outcome;
  }

  void compareModes(ScenarioPreset preset) {
    run(preset: preset, mode: DispatchStrategyMode.baselineFcfs);
    run(preset: preset, mode: DispatchStrategyMode.ruleBased);
  }

  void clearRuns() {
    runs = const <SimulationRunResult>[];
    lastOutcome = null;
    notifyListeners();
  }
}