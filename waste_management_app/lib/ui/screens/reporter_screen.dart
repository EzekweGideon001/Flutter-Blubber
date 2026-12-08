import 'package:flutter/material.dart';

import '../../models/waste_report.dart';
import '../../state/app_controller.dart';
import '../widgets/sla_countdown_or_breach_chip.dart';
import '../widgets/status_badge.dart';

class ReporterScreen extends StatefulWidget {
  const ReporterScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ReporterScreen> createState() => _ReporterScreenState();
}

class _ReporterScreenState extends State<ReporterScreen> {
  final _notesController = TextEditingController();
  late String _wardId = widget.controller.wards.first.id;
  ReportSeverity _severity = ReportSeverity.medium;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    final notes = _notesController.text.trim();
    if (notes.isEmpty) return;
    widget.controller.submitReport(
      wardId: _wardId,
      landmarkNotes: notes,
      severity: _severity,
    );
    _notesController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final wardsById = c.wardsById;
    final scheme = Theme.of(context).colorScheme;
    final assignedWardIds = <String>{
      for (final crew in c.crews)
        if (crew.isActive) ...crew.assignedWardIds,
    };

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
                  'New Waste Incident',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _wardId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Ward / LGA',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: c.wards
                      .map(
                        (w) => DropdownMenuItem(
                          value: w.id,
                          child: Text(
                            '${w.name} • ${w.localGovernmentArea}${assignedWardIds.contains(w.id) ? '' : ' (No PSP)'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _wardId = v ?? _wardId),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<ReportSeverity>(
                  initialValue: _severity,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Severity Level',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: ReportSeverity.values
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            s.name.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _severity = v ?? _severity),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _notesController,
                  minLines: 2,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Landmark / Street Notes',
                    hintText:
                        'e.g., Overflowing bin near bus stop or blocked drain',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.add_location_alt_rounded, size: 18),
                  label: const Text('Submit Waste Report'),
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
              'Submitted Reports',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              '${c.reports.length} total',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...c.reports.map((r) {
          final wardName = wardsById[r.wardId]?.name ?? r.wardId;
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
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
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
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _SeverityTag(severity: r.severity),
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
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _SeverityTag extends StatelessWidget {
  const _SeverityTag({required this.severity});

  final ReportSeverity severity;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (severity) {
      ReportSeverity.critical => ('CRIT', const Color(0xFFDC2626)),
      ReportSeverity.high => ('HIGH', const Color(0xFFEA580C)),
      ReportSeverity.medium => ('MED', const Color(0xFF2563EB)),
      ReportSeverity.low => ('LOW', const Color(0xFF64748B)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        softWrap: false,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
