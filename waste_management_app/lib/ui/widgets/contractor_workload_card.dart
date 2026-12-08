import 'package:flutter/material.dart';

import '../../engines/sla_accountability_engine.dart';
import '../../models/contractor_crew.dart';
import '../../models/zone_ward.dart';

class ContractorWorkloadCard extends StatelessWidget {
  const ContractorWorkloadCard({
    super.key,
    required this.crew,
    this.summary,
    this.wardsById = const <String, ZoneWard>{},
  });

  final ContractorCrew crew;
  final ContractorAccountabilitySummary? summary;
  final Map<String, ZoneWard> wardsById;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ratio = crew.maxCapacity == 0
        ? 0.0
        : (crew.activeWorkload / crew.maxCapacity).clamp(0.0, 1.0);
    final compliancePct = summary == null
        ? '--'
        : '${(summary!.slaComplianceRate * 100).toStringAsFixed(0)}%';
    final wardLabels = crew.assignedWardIds.isEmpty
        ? 'No wards assigned'
        : crew.assignedWardIds
            .map((id) => wardsById[id]?.name ?? id)
            .join(', ');

    final statusColor = switch (crew.availability) {
      CrewAvailability.operational => const Color(0xFF059669),
      CrewAvailability.delayed => const Color(0xFFD97706),
      CrewAvailability.breakdown => const Color(0xFFDC2626),
      CrewAvailability.offline => const Color(0xFF64748B),
    };

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    crew.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: statusColor.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    '${crew.activeWorkload}/${crew.maxCapacity} • ${crew.availability.name}',
                    softWrap: false,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                color: statusColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Wards: $wardLabels',
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'SLA Compliance: $compliancePct • Overdue: ${summary?.overdueCount ?? 0}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}