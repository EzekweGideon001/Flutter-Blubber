# Rule-Based Dispatch & Service-Level Accountability System (Lagos Municipal Waste Management)

A cross-platform Flutter & Dart application prototype for municipal waste reporting, rule-based Private Sector Participation (PSP) contractor dispatch, Service-Level Agreement (SLA) accountability monitoring, and operational scenario simulation across selected Lagos State wards[cite: 2, 9, 10, 50, 55].

> **Academic Context:** Developed as part of **CSC 333 (Computer Research Methodology)** at the Department of Computer Science, Lagos State University (LASU), Ojo (December 2026).

---

## Key Features & Architecture

* **Multi-Role Responsive Shells:** Adaptive Material 3 interfaces supporting wide-screen split workspaces (`WebDashboardShell`) and narrow/mobile role navigation (`MobileRoleShell`) across four operational modes:
  * **Reporter (`ReporterScreen`):** Select Lagos LGAs and wards, classify severity (`Low`, `Medium`, `High`, `Critical`), attach street notes, and track SLA countdowns.
  * **Contractor / Crew (`ContractorScreen`):** Toggle crew operational status (`operational`, `delayed`, `breakdown`, `offline`), manage assigned workloads, advance report states (`reported` → `assigned` → `inProgress` → `collected` / `escalated`), and log escalation reasons.
  * **Supervisor (`SupervisorDashboardScreen`):** Monitor ward and contractor workloads, toggle between **FCFS** and **Rule-Based** dispatch, inspect SLA breaches/escalation warnings, and review audit logs.
  * **Simulation Testbed (`SimulationTestbedScreen`):** Run preset or custom operational scenarios, inject fleet breakdowns or report surges, and benchmark Rule-Based dispatch against a First-Come-First-Served (FCFS) baseline.
* **Domain Engines (`lib/engines/`):**
  * `DispatchEngine`, `BaselineDispatchStrategy` (FCFS), and `RuleBasedDispatchStrategy` (priority scoring, ward weight, waiting time, crew capacity, and overflow routing).
  * `ReportLifecycleEngine` (enforces valid state transitions and records immutable audit logs).
  * `SlaAccountabilityEngine` (tracks response/resolution windows and flags overdue or near-breach `Critical` reports at 75% of their SLA window).
  * `SimulationEngine` (generates synthetic report streams, models disruptions, and compiles benchmark comparisons).
* **State & Persistence (`lib/state/`):** Coordinated via `AppNotifier` / `AppController` with `ChangeNotifier`, with persistent state stored locally as **JSON** (`app_persistence.dart`) alongside seeded Lagos ward/crew data and reset support.
* **Scope Boundaries:** Designed as a reproducible simulation and workflow prototype—**no live GPS telemetry, no authentication/login system, no external cloud backend, and no binary media uploads**.

---

## Project Structure

```text
waste_management_app/
├── android/
├── test/
│   ├── app_persistence_test.dart
│   ├── dispatch_and_simulation_test.dart
│   └── responsive_layout_test.dart
├── web/
├── windows/
├── lib/
│   ├── app/
│   │   ├── app.dart
│   │   ├── routes.dart
│   │   └── theme.dart
│   ├── data/
│   │   ├── default_policies.dart
│   │   ├── scenario_presets.dart
│   │   ├── seed_wards_and_crews.dart
│   │   └── synthetic_stream_generator.dart
│   ├── engines/
│   │   ├── baseline_dispatch_strategy.dart
│   │   ├── dispatch_engine.dart
│   │   ├── report_lifecycle_engine.dart
│   │   ├── rule_based_dispatch_strategy.dart
│   │   ├── simulation_engine.dart
│   │   └── sla_accountability_engine.dart
│   ├── models/
│   │   ├── contractor_crew.dart
│   │   ├── dispatch_log.dart
│   │   ├── dispatch_rule_config.dart
│   │   ├── simulation_run_result.dart
│   │   ├── sla_policy.dart
│   │   ├── waste_report.dart
│   │   └── zone_ward.dart
│   ├── state/
│   │   ├── app_controller.dart
│   │   ├── app_persistence.dart
│   │   ├── operational_queue_state.dart
│   │   └── simulation_benchmark_state.dart
│   ├── ui/
│   │   ├── screens/
│   │   │   ├── contractor_screen.dart
│   │   │   ├── reporter_screen.dart
│   │   │   ├── simulation_testbed_screen.dart
│   │   │   └── supervisor_dashboard_screen.dart
│   │   ├── shells/
│   │   │   ├── mobile_role_shell.dart
│   │   │   └── web_dashboard_shell.dart
│   │   └── widgets/
│   │       ├── benchmark_comparison_table.dart
│   │       ├── contractor_workload_card.dart
│   │       ├── sla_countdown_or_breach_chip.dart
│   │       ├── status_badge.dart
│   │       └── ward_accountability_summary.dart
│   └── main.dart
├── analysis_options.yaml
└── pubspec.yaml
```

---

## Getting Started

### Prerequisites
* [Flutter SDK](https://docs.flutter.dev/get-started/install) and Dart SDK
* A target runtime such as Chrome/Edge (Web), Android emulator/device, or Windows desktop build tools

### Run Locally

```bash
cd waste_management_app
flutter pub get
flutter run
