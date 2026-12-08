enum DispatchStrategyMode { baselineFcfs, ruleBased }

class DispatchRuleConfig {
  const DispatchRuleConfig({
    this.mode = DispatchStrategyMode.ruleBased,
    this.wardCoverageWeight = 3.0,
    this.severityWeight = 2.5,
    this.wardPriorityWeight = 1.5,
    this.workloadBalanceWeight = 2.0,
    this.requireWardCoverage = true,
  });

  final DispatchStrategyMode mode;
  final double wardCoverageWeight;
  final double severityWeight;
  final double wardPriorityWeight;
  final double workloadBalanceWeight;
  final bool requireWardCoverage;

  DispatchRuleConfig copyWith({
    DispatchStrategyMode? mode,
    double? wardCoverageWeight,
    double? severityWeight,
    double? wardPriorityWeight,
    double? workloadBalanceWeight,
    bool? requireWardCoverage,
  }) =>
      DispatchRuleConfig(
        mode: mode ?? this.mode,
        wardCoverageWeight: wardCoverageWeight ?? this.wardCoverageWeight,
        severityWeight: severityWeight ?? this.severityWeight,
        wardPriorityWeight: wardPriorityWeight ?? this.wardPriorityWeight,
        workloadBalanceWeight: workloadBalanceWeight ?? this.workloadBalanceWeight,
        requireWardCoverage: requireWardCoverage ?? this.requireWardCoverage,
      );
}