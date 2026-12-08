import 'package:flutter/material.dart';

import '../../data/scenario_presets.dart';
import '../../models/dispatch_rule_config.dart';
import '../../state/app_controller.dart';
import '../widgets/benchmark_comparison_table.dart';

class SimulationTestbedScreen extends StatefulWidget {
  const SimulationTestbedScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<SimulationTestbedScreen> createState() =>
      _SimulationTestbedScreenState();
}

class _SimulationTestbedScreenState extends State<SimulationTestbedScreen> {
  ScenarioPreset _selectedPreset = ScenarioPresets.all.first;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;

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
                  'Simulation Configuration',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<ScenarioPreset>(
                  initialValue: _selectedPreset,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Scenario Preset',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: ScenarioPresets.all
                      .map(
                        (p) => DropdownMenuItem(
                          value: p,
                          child: Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _selectedPreset = v ?? _selectedPreset),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _SpecTag(label: '${_selectedPreset.totalSteps} steps'),
                    _SpecTag(
                      label: '${_selectedPreset.stepInterval.inHours}h step',
                    ),
                    _SpecTag(
                      label: '${_selectedPreset.dailyBaseReports}/step base',
                    ),
                    if (_selectedPreset.faults.isNotEmpty)
                      _SpecTag(
                        label: '${_selectedPreset.faults.length} faults',
                        isAlert: true,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonal(
                      onPressed: () => c.runSimulation(
                        preset: _selectedPreset,
                        mode: DispatchStrategyMode.baselineFcfs,
                      ),
                      child: const Text('Run Baseline FCFS'),
                    ),
                    FilledButton.tonal(
                      onPressed: () => c.runSimulation(
                        preset: _selectedPreset,
                        mode: DispatchStrategyMode.ruleBased,
                      ),
                      child: const Text('Run Rule-Based'),
                    ),
                    FilledButton.icon(
                      onPressed: () =>
                          c.runSimulationComparison(preset: _selectedPreset),
                      icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                      label: const Text('Compare Both'),
                    ),
                  ],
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
              'Benchmark Comparison',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              '${c.simulationHistory.length} runs',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 8),
        BenchmarkComparisonTable(runs: c.simulationHistory),
      ],
    );
  }
}

class _SpecTag extends StatelessWidget {
  const _SpecTag({required this.label, this.isAlert = false});

  final String label;
  final bool isAlert;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = isAlert ? const Color(0xFFD97706) : scheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isAlert
            ? color.withValues(alpha: 0.12)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
