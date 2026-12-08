import 'package:flutter/material.dart';

import '../../models/contractor_crew.dart';
import '../../models/waste_report.dart';
import '../../state/app_controller.dart';
import '../widgets/sla_countdown_or_breach_chip.dart';
import '../widgets/status_badge.dart';

class ContractorScreen extends StatelessWidget {
  const ContractorScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    final crew = c.crews.firstWhere(
      (cr) => cr.id == c.activeContractorId,
      orElse: () => c.crews.first,
    );
    final tasks =
        c.reports.where((r) => r.assignedContractorId == crew.id).toList();
    final loadRatio = crew.maxCapacity == 0
        ? 0.0
        : (crew.activeWorkload / crew.maxCapacity).clamp(0.0, 1.0);
    final wardNames = crew.assignedWardIds
        .map((id) => c.wardsById[id]?.name ?? id)
        .join(', ');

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
                Text(
                  'Acting PSP Crew',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: crew.id,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Select Crew',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: c.crews
                      .map(
                        (cr) => DropdownMenuItem(
                          value: cr.id,
                          child: Text(
                            '${cr.name} (${cr.activeWorkload}/${cr.maxCapacity})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) c.setActiveContractor(v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<CrewAvailability>(
                  initialValue: crew.availability,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Crew Status',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: CrewAvailability.values
                      .map(
                        (a) => DropdownMenuItem(
                          value: a,
                          child: Text(
                            _availabilityLabel(a),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) c.setCrewAvailability(crew.id, v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Capacity: ${crew.activeWorkload}/${crew.maxCapacity}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${(loadRatio * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: loadRatio,
                    minHeight: 7,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  wardNames.isEmpty ? 'Wards: Unassigned' : 'Wards: $wardNames',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Assigned Queue',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            Text(
              '${tasks.length} active',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (tasks.isEmpty)
          Card(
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
                    Icons.inventory_2_outlined,
                    size: 30,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No tasks in this crew queue',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Dispatch open reports from Supervisor or switch to another PSP crew above.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ...tasks.map((r) {
          final wardName = c.wardsById[r.wardId]?.name ?? r.wardId;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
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
                        Text(
                          r.id,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            wardName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      r.landmarkNotes,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusBadge(status: r.status),
                        SlaCountdownOrBreachChip(
                          report: r,
                          policy: c.policies[r.severity],
                          now: c.currentClock,
                          slaEngine: c.slaEngine,
                        ),
                      ],
                    ),
                    if (r.status == ReportStatus.assigned ||
                        r.status == ReportStatus.inProgress ||
                        (r.status != ReportStatus.collected &&
                            r.status != ReportStatus.escalated)) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (r.status == ReportStatus.assigned)
                            FilledButton.tonalIcon(
                              onPressed: () => c.transitionReport(
                                reportId: r.id,
                                targetStatus: ReportStatus.inProgress,
                                actorRole: 'contractor:${crew.id}',
                              ),
                              icon: const Icon(Icons.play_arrow_rounded, size: 18),
                              label: const Text('Start'),
                            ),
                          if (r.status == ReportStatus.inProgress)
                            FilledButton.icon(
                              onPressed: () => c.transitionReport(
                                reportId: r.id,
                                targetStatus: ReportStatus.collected,
                                actorRole: 'contractor:${crew.id}',
                              ),
                              icon: const Icon(Icons.check_rounded, size: 18),
                              label: const Text('Complete'),
                            ),
                          if (r.status != ReportStatus.collected &&
                              r.status != ReportStatus.escalated)
                            OutlinedButton.icon(
                              onPressed: () => c.transitionReport(
                                reportId: r.id,
                                targetStatus: ReportStatus.escalated,
                                actorRole: 'contractor:${crew.id}',
                                rationale: 'Access blocked / truck delay',
                              ),
                              icon: const Icon(Icons.report_problem_outlined, size: 17),
                              label: const Text('Escalate'),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  String _availabilityLabel(CrewAvailability a) => switch (a) {
        CrewAvailability.operational => 'Operational',
        CrewAvailability.delayed => 'Delayed',
        CrewAvailability.breakdown => 'Breakdown',
        CrewAvailability.offline => 'Offline',
      };
}