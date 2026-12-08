import 'package:flutter/material.dart';

import '../../models/waste_report.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final ReportStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (status) {
      ReportStatus.reported => ('Reported', const Color(0xFF475569), Icons.fiber_new_rounded),
      ReportStatus.assigned => ('Assigned', const Color(0xFF0284C7), Icons.assignment_ind_rounded),
      ReportStatus.inProgress => ('In Progress', const Color(0xFFD97706), Icons.local_shipping_rounded),
      ReportStatus.collected => ('Collected', const Color(0xFF059669), Icons.check_circle_rounded),
      ReportStatus.escalated => ('Escalated', const Color(0xFFDC2626), Icons.priority_high_rounded),
    };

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