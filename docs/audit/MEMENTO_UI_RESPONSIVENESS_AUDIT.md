# Memento — UI & Responsiveness Audit

## Design System
- Unified under SignalFoundry palette in `lib/core/theme/app_colors.dart` and `lib/core/theme/app_theme.dart`:
  - Light: Porcelain (`#F9FAF8`) background, Pure White (`#FFFFFF`) surfaces, Ledger Border (`#E5E7EB`), Graphite (`#111318`) text, Technical Indigo (`#3B50D9`) accent.
  - Dark: Graphite (`#111318`) background, `#1A1D24` surfaces, `#2A2F3A` borders, Pure White (`#FFFFFF`) text.
- Zero `LinearGradient`, `RadialGradient`, `SweepGradient`, `BackdropFilter`, or `BoxShadow` glows remain in `lib/`.

## Overflow & Layout Fixes Verified
- `TasksScreen`: Priority badges (`Low`, `Medium`, `High`, `Urgent`) and due date/time labels wrapped in `Wrap` with `Flexible`/`TextOverflow.ellipsis` (verified by `task_priority_overflow_test.dart`).
- `CompleteTaskDialog`: `SingleChildScrollView` inside `AlertDialog` prevents overflow on small screens and large text scaling.
- `MobileShell`: Replaced `BoxShadow` with a clean `1px` top `BorderSide`.
