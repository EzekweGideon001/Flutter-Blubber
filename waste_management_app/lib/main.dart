import 'package:flutter/material.dart';

import 'state/app_controller.dart';
import 'ui/screens/contractor_screen.dart';
import 'ui/screens/reporter_screen.dart';
import 'ui/shells/mobile_role_shell.dart';
import 'ui/shells/web_dashboard_shell.dart';

enum _ToolbarAction { advanceClock, resetOperations, toggleSplitView }

void main() => runApp(const LagosWasteApp());

class LagosWasteApp extends StatefulWidget {
  const LagosWasteApp({super.key});

  @override
  State<LagosWasteApp> createState() => _LagosWasteAppState();
}

class _LagosWasteAppState extends State<LagosWasteApp> {
  final AppController _controller = AppController();
  late final Future<void> _restoreFuture;

  @override
  void initState() {
    super.initState();
    _restoreFuture = _controller.restorePersistedState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final c = _controller;
        final scheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F6B4E),
          brightness: Brightness.light,
        );
        final clockStr = c.currentClock
            .toUtc()
            .add(const Duration(hours: 1))
            .toIso8601String();
        final formattedClock = clockStr.length >= 19
            ? '${clockStr.substring(0, 19).replaceFirst('T', ' ')} WAT'
            : clockStr;
        final compactToolbar = MediaQuery.sizeOf(context).width < 700;

        return MaterialApp(
          title: 'Lagos PSP Dispatch & SLA Ops',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: scheme,
            scaffoldBackgroundColor: scheme.surface,
            useMaterial3: true,
          ),
          home: Scaffold(
            appBar: AppBar(
              surfaceTintColor: Colors.transparent,
              backgroundColor: scheme.surfaceContainerLow,
              shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.recycling_rounded,
                      size: 18,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      compactToolbar
                          ? 'Lagos Waste Ops'
                          : 'Lagos PSP Dispatch & SLA Ops',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compactToolbar ? 15 : 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              actions: compactToolbar
                  ? [
                      Tooltip(
                        message: formattedClock,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                formattedClock.length >= 16
                                    ? '${formattedClock.substring(11, 16)} WAT'
                                    : formattedClock,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      PopupMenuButton<_ToolbarAction>(
                        tooltip: 'More actions',
                        onSelected: (action) {
                          switch (action) {
                            case _ToolbarAction.advanceClock:
                              c.advanceClock(const Duration(hours: 2));
                            case _ToolbarAction.resetOperations:
                              c.resetLiveOperations();
                            case _ToolbarAction.toggleSplitView:
                              c.toggleSplitView(!c.multiShellSplitView);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: _ToolbarAction.advanceClock,
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.fast_forward_rounded),
                              title: Text('+2 Hours'),
                            ),
                          ),
                          const PopupMenuItem(
                            value: _ToolbarAction.resetOperations,
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.refresh_rounded),
                              title: Text('Reset Live Data'),
                            ),
                          ),
                          PopupMenuItem(
                            value: _ToolbarAction.toggleSplitView,
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.view_column_rounded),
                              title: Text(
                                c.multiShellSplitView
                                    ? 'Disable 3-Shell Split'
                                    : 'Enable 3-Shell Split',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 4),
                    ]
                  : [
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              formattedClock,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: '+2 Hours',
                        icon: const Icon(Icons.fast_forward_rounded),
                        onPressed: () =>
                            c.advanceClock(const Duration(hours: 2)),
                      ),
                      IconButton(
                        tooltip: 'Reset Live Data',
                        icon: const Icon(Icons.refresh_rounded),
                        onPressed: c.resetLiveOperations,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 12, left: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '3-Shell Split',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Switch(
                              value: c.multiShellSplitView,
                              onChanged: c.toggleSplitView,
                            ),
                          ],
                        ),
                      ),
                    ],
            ),
            body: FutureBuilder<void>(
              future: _restoreFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load saved app data: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }

                return c.multiShellSplitView
                    ? LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth < 1020) {
                            return _RoleSwitcherBody(controller: c);
                          }
                          return Padding(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _PanelCard(
                                    title: 'Mobile • Reporter',
                                    accentColor: const Color(0xFF0284C7),
                                    child: ReporterScreen(controller: c),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: _PanelCard(
                                    title: 'Mobile • PSP Contractor',
                                    accentColor: const Color(0xFFD97706),
                                    child: ContractorScreen(controller: c),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 5,
                                  child: _PanelCard(
                                    title: 'Web • Supervisor & Sim Testbed',
                                    accentColor: scheme.primary,
                                    child: WebDashboardShell(controller: c),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                    : _RoleSwitcherBody(controller: c);
              },
            ),
          ),
        );
      },
    );
  }
}

class _PanelCard extends StatelessWidget {
  const _PanelCard({
    required this.title,
    required this.accentColor,
    required this.child,
  });

  final String title;
  final Color accentColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _RoleSwitcherBody extends StatelessWidget {
  const _RoleSwitcherBody({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<AppRole>(
              segments: const [
                ButtonSegment(value: AppRole.reporter, label: Text('Reporter')),
                ButtonSegment(
                  value: AppRole.contractor,
                  label: Text('Contractor'),
                ),
                ButtonSegment(
                  value: AppRole.supervisor,
                  label: Text('Supervisor'),
                ),
              ],
              selected: {controller.activeRole},
              onSelectionChanged: (s) => controller.setActiveRole(s.first),
            ),
          ),
        ),
        Expanded(
          child: switch (controller.activeRole) {
            AppRole.reporter => MobileRoleShell(
              controller: controller,
              initialTab: MobileRoleTab.reporter,
              showRoleSwitcher: false,
            ),
            AppRole.contractor => MobileRoleShell(
              controller: controller,
              initialTab: MobileRoleTab.contractor,
              showRoleSwitcher: false,
            ),
            AppRole.supervisor => WebDashboardShell(controller: controller),
          },
        ),
      ],
    );
  }
}
