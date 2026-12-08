import 'package:flutter/material.dart';

import '../../models/contractor_crew.dart';
import '../../models/zone_ward.dart';

class WardAccountabilitySummary extends StatelessWidget {
  const WardAccountabilitySummary({
    super.key,
    required this.wards,
    required this.missedCountsByWard,
    this.crews = const <ContractorCrew>[],
  });

  final List<ZoneWard> wards;
  final Map<String, int> missedCountsByWard;
  final List<ContractorCrew> crews;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final assignedWardIds = <String>{
      for (final crew in crews)
        if (crew.isActive) ...crew.assignedWardIds,
    };

    return Column(
      children: wards.map((w) {
        final missed = missedCountsByWard[w.id] ?? 0;
        final isUnassigned = !assignedWardIds.contains(w.id);
        final badgeColor = missed > 0
            ? const Color(0xFFDC2626)
            : const Color(0xFF059669);

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${w.code} • ${w.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${w.localGovernmentArea} • Priority ${w.priorityWeight.toStringAsFixed(1)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: badgeColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      'Missed: $missed',
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ),
                  if (isUnassigned) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD97706).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(
                            0xFFD97706,
                          ).withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Text(
                        'Unassigned',
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFD97706),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
