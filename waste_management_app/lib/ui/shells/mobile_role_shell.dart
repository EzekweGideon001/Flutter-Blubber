import 'package:flutter/material.dart';

import '../../state/app_controller.dart';
import '../screens/contractor_screen.dart';
import '../screens/reporter_screen.dart';

enum MobileRoleTab { reporter, contractor }

class MobileRoleShell extends StatefulWidget {
  const MobileRoleShell({
    super.key,
    required this.controller,
    this.initialTab = MobileRoleTab.reporter,
    this.showRoleSwitcher = true,
  });

  final AppController controller;
  final MobileRoleTab initialTab;
  final bool showRoleSwitcher;

  @override
  State<MobileRoleShell> createState() => _MobileRoleShellState();
}

class _MobileRoleShellState extends State<MobileRoleShell> {
  late MobileRoleTab _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

    return Column(
      children: [
        if (widget.showRoleSwitcher)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<MobileRoleTab>(
                segments: const [
                  ButtonSegment(
                    value: MobileRoleTab.reporter,
                    icon: Icon(Icons.add_location_alt_outlined, size: 18),
                    label: Text('Reporter'),
                  ),
                  ButtonSegment(
                    value: MobileRoleTab.contractor,
                    icon: Icon(Icons.local_shipping_outlined, size: 18),
                    label: Text('PSP Crew'),
                  ),
                ],
                selected: {_tab},
                onSelectionChanged: (selection) =>
                    setState(() => _tab = selection.first),
              ),
            ),
          ),
        Expanded(
          child: switch (_tab) {
            MobileRoleTab.reporter => ReporterScreen(controller: c),
            MobileRoleTab.contractor => ContractorScreen(controller: c),
          },
        ),
      ],
    );
  }
}