import '../models/dispatch_rule_config.dart';
import '../models/sla_policy.dart';
import '../models/waste_report.dart';

class DefaultPolicies {
  const DefaultPolicies._();

  static const Map<ReportSeverity, SlaPolicy> slaBySeverity =
      <ReportSeverity, SlaPolicy>{
    ReportSeverity.low: SlaPolicy(
      severity: ReportSeverity.low,
      maxResponseDuration: Duration(hours: 24),
      maxResolutionDuration: Duration(hours: 72),
    ),
    ReportSeverity.medium: SlaPolicy(
      severity: ReportSeverity.medium,
      maxResponseDuration: Duration(hours: 12),
      maxResolutionDuration: Duration(hours: 48),
    ),
    ReportSeverity.high: SlaPolicy(
      severity: ReportSeverity.high,
      maxResponseDuration: Duration(hours: 6),
      maxResolutionDuration: Duration(hours: 24),
    ),
    ReportSeverity.critical: SlaPolicy(
      severity: ReportSeverity.critical,
      maxResponseDuration: Duration(hours: 2),
      maxResolutionDuration: Duration(hours: 12),
      escalationThresholdRatio: 0.75,
    ),
  };

  static const DispatchRuleConfig defaultRuleConfig = DispatchRuleConfig();

  static const DispatchRuleConfig baselineConfig = DispatchRuleConfig(
    mode: DispatchStrategyMode.baselineFcfs,
  );
}