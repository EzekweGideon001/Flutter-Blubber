import 'package:flutter/material.dart';

import '../../models/dispatch_rule_config.dart';
import '../../models/simulation_run_result.dart';

class BenchmarkComparisonTable extends StatelessWidget {
  const BenchmarkComparisonTable({super.key, required this.runs});

  final List<SimulationRunResult> runs;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (runs.isEmpty) {
      return Card(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Icon(
                Icons.analytics_outlined,
                size: 28,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              const Text(
                'No simulation runs yet',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'Tap Compare Both above to benchmark FCFS against Rule-Based dispatch.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 40,
          dataRowMinHeight: 44,
          dataRowMaxHeight: 52,
          columnSpacing: 18,
          horizontalMargin: 14,
          headingRowColor: WidgetStatePropertyAll(
            scheme.surfaceContainerLow,
          ),
          columns: const [
            DataColumn(
              label: Text(
                'Strategy',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Scenario',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Collected',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Overdue',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'SLA %',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
            DataColumn(
              label: Text(
                'Spread',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
          ],
          rows: runs.map((r) {
            final isRuleBased =
                r.strategyMode == DispatchStrategyMode.ruleBased;
            final modeColor =
                isRuleBased ? const Color(0xFF059669) : const Color(0xFF475569);
            final slaPct = r.slaComplianceRate * 100;
            final slaColor = slaPct >= 80
                ? const Color(0xFF059669)
                : slaPct >= 50
                    ? const Color(0xFFD97706)
                    : const Color(0xFFDC2626);

            return DataRow(
              cells: [
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: modeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: modeColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      isRuleBased ? 'Rule-Based' : 'Baseline FCFS',
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: modeColor,
                      ),
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    '${r.scenarioName} (#${r.seed})',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
                DataCell(
                  Text(
                    '${r.collectedCount}/${r.totalReports}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    '${r.overdueCount}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: r.overdueCount > 0
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF059669),
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    '${slaPct.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: slaColor,
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    r.workloadSpread.toStringAsFixed(2),
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}