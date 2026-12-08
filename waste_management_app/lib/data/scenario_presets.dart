import '../engines/simulation_engine.dart';
import '../models/contractor_crew.dart';

class ScenarioPreset {
  const ScenarioPreset({
    required this.id,
    required this.name,
    required this.seed,
    required this.totalSteps,
    required this.stepInterval,
    required this.dailyBaseReports,
    this.surgeStep,
    this.surgeMultiplier = 2.0,
    this.faults = const <FaultEvent>[],
  });

  final String id;
  final String name;
  final int seed;
  final int totalSteps;
  final Duration stepInterval;
  final int dailyBaseReports;
  final int? surgeStep;
  final double surgeMultiplier;
  final List<FaultEvent> faults;
}

class ScenarioPresets {
  const ScenarioPresets._();

  static const List<ScenarioPreset> all = <ScenarioPreset>[
    ScenarioPreset(
      id: 'peak_market_surge',
      name: 'Market Surge & Fleet Breakdown (Demo)',
      seed: 404,
      totalSteps: 14,
      stepInterval: Duration(hours: 6),
      dailyBaseReports: 36,
      surgeStep: 3,
      surgeMultiplier: 2.2,
      faults: <FaultEvent>[
        FaultEvent(
          stepIndex: 3,
          crewId: 'psp_century_cleaners',
          availability: CrewAvailability.breakdown,
        ),
        FaultEvent(
          stepIndex: 6,
          crewId: 'psp_g_streams_gears',
          availability: CrewAvailability.delayed,
          neglectWardId: 'w_iti_ramoni',
        ),
      ],
    ),
    ScenarioPreset(
      id: 'vehicle_breakdown',
      name: 'PSP Truck Breakdown & Backlog',
      seed: 202,
      totalSteps: 12,
      stepInterval: Duration(hours: 6),
      dailyBaseReports: 40,
      surgeStep: 4,
      surgeMultiplier: 1.8,
      faults: <FaultEvent>[
        FaultEvent(
          stepIndex: 2,
          crewId: 'psp_century_cleaners',
          availability: CrewAvailability.breakdown,
        ),
      ],
    ),
    ScenarioPreset(
      id: 'baseline_routine',
      name: 'Moderate Daily Load',
      seed: 101,
      totalSteps: 10,
      stepInterval: Duration(hours: 8),
      dailyBaseReports: 6,
    ),
  ];
}
