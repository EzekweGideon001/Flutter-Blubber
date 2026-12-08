import 'package:flutter/material.dart';

import '../../state/app_controller.dart';
import '../screens/simulation_testbed_screen.dart';
import '../screens/supervisor_dashboard_screen.dart';

class WebDashboardShell extends StatefulWidget {
  const WebDashboardShell({
    super.key,
    required this.controller,
    this.initialIndex = 0,
  });

  final AppController controller;
  final int initialIndex;

  @override
  State<WebDashboardShell> createState() => _WebDashboardShellState();
}

class _WebDashboardShellState extends State<WebDashboardShell> {
  late int _selectedIndex = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final screen = _selectedIndex == 0
            ? SupervisorDashboardScreen(controller: c)
            : SimulationTestbedScreen(controller: c);
        final destinations = const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Ops & SLA',
          ),
          NavigationDestination(
            icon: Icon(Icons.science_outlined),
            selectedIcon: Icon(Icons.science_rounded),
            label: 'Sim Testbed',
          ),
        ];

        if (constraints.maxWidth < 600) {
          return Column(
            children: [
              Expanded(child: screen),
              NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (idx) =>
                    setState(() => _selectedIndex = idx),
                destinations: destinations,
              ),
            ],
          );
        }

        return Row(
          children: [
            NavigationRail(
              backgroundColor: scheme.surfaceContainerLow,
              selectedIndex: _selectedIndex,
              onDestinationSelected: (idx) =>
                  setState(() => _selectedIndex = idx),
              labelType: NavigationRailLabelType.all,
              minWidth: 74,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_rounded),
                  label: Text('Ops & SLA'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.science_outlined),
                  selectedIcon: Icon(Icons.science_rounded),
                  label: Text('Sim Testbed'),
                ),
              ],
            ),
            VerticalDivider(width: 1, color: scheme.outlineVariant),
            Expanded(child: screen),
          ],
        );
      },
    );
  }
}
