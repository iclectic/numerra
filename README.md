# LedgerGrith

I built LedgerGrith as an expense tracker that feels a bit like working in a small spreadsheet.

It is a Flutter 3.x app with Material 3 styling. I use Riverpod 3.x for state management, Drift and SQLite for storage, and fl_chart for visualisations.

If you want something that is offline first, quick to edit, and easy to explore, that is the idea here.

## What I can do with it

- **Manage ledgers**
  Create, rename, and delete ledgers.
- **Work in a spreadsheet style grid**
  Sticky headers, virtualised vertical scrolling, and horizontal scrolling.
- **Edit cells**
  Tap or double tap to edit. I support text, numbers, currency, dates, and categories.
- **Navigate with the keyboard**
  Arrow keys, Tab, Shift+Tab, Enter, Escape, F2, and Delete or Backspace.
- **Use context menus**
  Right click on desktop. Long press on mobile.
- **Manage columns**
  Add, rename, reorder, and delete columns. I also support category options.
- **See totals**
  A totals row at the bottom. Optional per ledger row totals for numeric columns.
- **Undo and redo**
  A 20 action stack per ledger.
- **View charts**
  Line, bar, and pie charts, with debounced updates so things stay smooth.
- **Import and export CSV**
  I can paste in CSV, infer types, and map columns. I can also export CSV to the clipboard.
- **Stay offline first**
  Drift and SQLite persistence, plus schema migrations.

## Architecture

I kept the structure feature first, with a small `core/` layer for shared pieces.

```
lib/
├── core/
│   ├── database/       # Drift database, tables, DAOs, migrations
│   ├── engine/         # ComputationEngine for totals and aggregation
│   ├── models/         # Ledger, ColumnDefinition, RowData, ChartConfig, UndoAction
│   ├── providers/      # Riverpod providers (streams, notifiers, actions)
│   ├── repository/     # LedgerRepository (CRUD, streams)
│   ├── theme/          # AppTheme (Material 3 light and dark)
│   └── utils/          # NumberParser, CsvUtils
├── features/
│   ├── home/           # HomeScreen, CreateLedgerDialog
│   └── ledger/         # LedgerScreen, SpreadsheetGrid, CellEditor,
│                       # ColumnHeaderCell, ChartPanel, CsvImportDialog,
│                       # AddColumnDialog, GridContextMenu
└── main.dart
```

## Prerequisites

- **Flutter SDK** >= 3.22.0
- **Dart SDK** >= 3.6.0

## Set up

```bash
cd ledger_grith
flutter pub get

# Generate Drift database code
dart run build_runner build --delete-conflicting-outputs
```

## Run

```bash
flutter run

# Or choose a device
flutter run -d chrome   # Web
flutter run -d macos    # macOS desktop
flutter run -d ios      # iOS simulator
flutter run -d android  # Android emulator
```

## Test

```bash
flutter test

# Specific suites
flutter test test/core/utils/number_parser_test.dart
flutter test test/core/engine/computation_engine_test.dart
flutter test test/core/utils/csv_utils_test.dart
flutter test test/core/models/models_test.dart
flutter test test/features/ledger/widget_test.dart

# Coverage
flutter test --coverage
```

## Key dependencies

| Package | Version | Purpose |
|---|---|---|
| flutter_riverpod | 3.1.0 | State management |
| drift | 2.31.0 | SQLite persistence |
| fl_chart | 0.73.2 | Charts |
| csv | 7.1.0 | CSV import and export |
| uuid | 4.5.1 | Unique ID generation |
| intl | 0.20.2 | Date and currency formatting |
| equatable | 2.0.7 | Value equality for models |
| collection | 1.19.1 | Collection utilities |

## How I use it

1. Create a ledger from the home screen.
2. Add rows using the plus button on the data tab.
3. Edit any cell. On desktop I usually double tap. On mobile I tap.
4. Add a column from the overflow menu, then choose the type.
5. Switch to the charts tab to explore trends.
6. Export CSV from the overflow menu. Import CSV from the same place.
