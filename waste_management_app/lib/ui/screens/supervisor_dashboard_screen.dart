import 'package:flutter/material.dart';

import '../../models/dispatch_rule_config.dart';
import '../../models/waste_report.dart';
import '../../state/app_controller.dart';
import '../widgets/contractor_workload_card.dart';
import '../widgets/ward_accountability_summary.dart';

class SupervisorDashboardScreen extends StatelessWidget {
  const SupervisorDashboardScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    final summaries = c.slaEngine.summariseContractors(
      crews: c.crews,
      reports: c.reports,
      policiesBySeverity: c.policies,
      now: c.currentClock,
    );
    final summaryByCrewId = {for (final s in summaries) s.contractorId: s};
    final missedByWard = c.slaEngine.missedPickupCountsByWard(
      c.reports,
      c.policies,
      c.currentClock,
    );
    final openCount = c.reports
        .where((r) => r.status == ReportStatus.reported)
        .length;
    final overdueCount = c.reports.where((r) {
      final p = c.policies[r.severity];
      return p != null && c.slaEngine.isOverdue(r, p, c.currentClock);
    }).length;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          elevation: 0,
          color: scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _KpiPill(
                      label: 'Total',
                      value: '${c.reports.length}',
                      color: scheme.primary,
                    ),
                    _KpiPill(
                      label: 'Open',
                      value: '$openCount',
                      color: const Color(0xFF0284C7),
                    ),
                    _KpiPill(
                      label: 'Overdue',
                      value: '$overdueCount',
                      color: overdueCount > 0
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF059669),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SegmentedButton<DispatchStrategyMode>(
                    segments: const [
                      ButtonSegment(
                        value: DispatchStrategyMode.baselineFcfs,
                        label: Text('Baseline FCFS'),
                      ),
                      ButtonSegment(
                        value: DispatchStrategyMode.ruleBased,
                        label: Text('Rule-Based'),
                      ),
                    ],
                    selected: {c.ruleConfig.mode},
                    onSelectionChanged: (s) => c.updateRuleConfig(
                      c.ruleConfig.copyWith(mode: s.first),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: openCount == 0 ? null : c.runDispatchBatch,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    openCount == 0
                        ? 'No Open Reports to Dispatch'
                        : 'Run Dispatch ($openCount)',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Text(
                'PSP Contractor Workload & SLA',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${c.crews.length} crews',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...c.crews.map(
          (crew) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ContractorWorkloadCard(
              crew: crew,
              summary: summaryByCrewId[crew.id],
              wardsById: c.wardsById,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Ward Accountability',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        WardAccountabilitySummary(
          wards: c.wards,
          missedCountsByWard: missedByWard,
          crews: c.crews,
        ),
        const SizedBox(height: 18),
        Text(
          'Audit Log',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          color: scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: c.logs.isEmpty
                ? Text(
                    'No dispatch or lifecycle events recorded yet.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: c.logs.take(8).map((l) {
                      final ts = l.timestamp.toIso8601String();
                      final hhmm = ts.length >= 16 ? ts.substring(11, 16) : ts;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '$hhmm • [${l.actorRole}] ${l.action} (${l.reportId})${l.rationale != null ? ' — ${l.rationale}' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurface,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ),
      ],
    );
  }
}

class _KpiPill extends StatelessWidget {
  const _KpiPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
