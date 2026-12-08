import 'package:flutter/material.dart';

import '../../engines/sla_accountability_engine.dart';
import '../../models/sla_policy.dart';
import '../../models/waste_report.dart';

class SlaCountdownOrBreachChip extends StatelessWidget {
  const SlaCountdownOrBreachChip({
    super.key,
    required this.report,
    required this.now,
    this.policy,
    this.slaEngine = const SlaAccountabilityEngine(),
  });

  final WasteReport report;
  final DateTime now;
  final SlaPolicy? policy;
  final SlaAccountabilityEngine slaEngine;

  @override
  Widget build(BuildContext context) {
    if (policy == null) {
      return _Pill(
        label: 'No SLA',
        color: const Color(0xFF64748B),
        icon: Icons.schedule_rounded,
      );
    }

    final overdue = slaEngine.isOverdue(report, policy!, now);
    final atRisk = !overdue && slaEngine.isAtEscalationRisk(report, policy!, now);
    final remaining =
        policy!.maxResolutionDuration - now.difference(report.reportedAt);

    final (text, color, icon) = overdue
        ? ('SLA Breached', const Color(0xFFDC2626), Icons.warning_amber_rounded)
        : atRisk
            ? (
                'Risk • ${remaining.inMinutes.clamp(0, 999)}m',
                const Color(0xFFEA580C),
                Icons.timelapse_rounded,
              )
            : (
                '${remaining.inHours.clamp(0, 999)}h left',
                const Color(0xFF0D9488),
                Icons.timer_outlined,
              );

    return _Pill(label: text, color: color, icon: icon);
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            softWrap: false,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}