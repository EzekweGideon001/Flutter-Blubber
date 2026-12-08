import 'dispatch_rule_config.dart';

class SimulationRunResult {
  const SimulationRunResult({
    required this.runId,
    required this.seed,
    required this.scenarioName,
    required this.strategyMode,
    required this.totalReports,
    required this.collectedCount,
    required this.overdueCount,
    required this.slaComplianceRate,
    required this.averageResolutionTime,
    required this.workloadSpread,
    required this.missedPickupCountsByWard,
  });

  final String runId;
  final int seed;
  final String scenarioName;
  final DispatchStrategyMode strategyMode;
  final int totalReports;
  final int collectedCount;
  final int overdueCount;
  final double slaComplianceRate;
  final Duration averageResolutionTime;
  final double workloadSpread;
  final Map<String, int> missedPickupCountsByWard;

  double get completionRate =>
      totalReports == 0 ? 0.0 : collectedCount / totalReports;
}