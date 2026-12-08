import 'dart:math';

import '../models/waste_report.dart';
import '../models/zone_ward.dart';
import 'scenario_presets.dart';

class SyntheticStreamGenerator {
  const SyntheticStreamGenerator();

  static const List<String> _landmarks = <String>[
    'Near main bus stop & market junction',
    'Beside secondary school perimeter fence',
    'Overflowing roadside bin by junction',
    'Drainage channel approach & pedestrian path',
    'Commercial plaza frontage access lane',
  ];

  ReportSeverity _pickSeverity(Random rng, bool isSurge) {
    final roll = rng.nextDouble();
    if (isSurge) {
      if (roll < 0.15) return ReportSeverity.low;
      if (roll < 0.45) return ReportSeverity.medium;
      if (roll < 0.80) return ReportSeverity.high;
      return ReportSeverity.critical;
    }
    if (roll < 0.25) return ReportSeverity.low;
    if (roll < 0.65) return ReportSeverity.medium;
    if (roll < 0.90) return ReportSeverity.high;
    return ReportSeverity.critical;
  }

  List<WasteReport> generateForStep({
    required Random rng,
    required DateTime stepTime,
    required int step,
    required List<ZoneWard> wards,
    required ScenarioPreset preset,
  }) {
    if (wards.isEmpty) return const <WasteReport>[];
    final isSurge = preset.surgeStep != null && step >= preset.surgeStep!;
    final rawCount = isSurge
        ? (preset.dailyBaseReports * preset.surgeMultiplier).round()
        : preset.dailyBaseReports;
    final requestVariation = max(1, rawCount ~/ 4);
    final count = max(
      0,
      rawCount + rng.nextInt(requestVariation * 2 + 1) - requestVariation,
    );
    final reports = <WasteReport>[];

    for (var i = 0; i < count; i++) {
      final ward = wards[rng.nextInt(wards.length)];
      final landmark = _landmarks[rng.nextInt(_landmarks.length)];
      final severity = _pickSeverity(rng, isSurge);
      final minuteOffset = rng.nextInt(60);
      final reportedAt = stepTime.add(Duration(minutes: minuteOffset));
      reports.add(
        WasteReport(
          id: 'rpt_${preset.id}_s${step}_n$i',
          wardId: ward.id,
          landmarkNotes: '$landmark (${ward.name})',
          severity: severity,
          reportedAt: reportedAt,
          photoReference: rng.nextBool()
              ? 'photo://${preset.id}/s$step/n$i.jpg'
              : null,
        ),
      );
    }

    return reports;
  }
}
