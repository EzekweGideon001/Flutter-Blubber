import 'waste_report.dart';

class SlaPolicy {
  const SlaPolicy({
    required this.severity,
    required this.maxResponseDuration,
    required this.maxResolutionDuration,
    this.escalationThresholdRatio = 0.8,
  });

  final ReportSeverity severity;
  final Duration maxResponseDuration;
  final Duration maxResolutionDuration;
  final double escalationThresholdRatio;

  SlaPolicy copyWith({
    ReportSeverity? severity,
    Duration? maxResponseDuration,
    Duration? maxResolutionDuration,
    double? escalationThresholdRatio,
  }) =>
      SlaPolicy(
        severity: severity ?? this.severity,
        maxResponseDuration: maxResponseDuration ?? this.maxResponseDuration,
        maxResolutionDuration: maxResolutionDuration ?? this.maxResolutionDuration,
        escalationThresholdRatio:
            escalationThresholdRatio ?? this.escalationThresholdRatio,
      );
}