# HelixEdge Frontend

> Desktop-native Flutter clinical interface for the HelixEdge Genomic Surveillance System.

## Quick Start

```bash
# Install dependencies
flutter pub get

# Run on Linux
flutter run -d linux

# Run on Windows
flutter run -d windows
```

## Project Structure

```
lib/
├── main.dart                          # App entry point
├── shared/
│   ├── app_theme.dart                 # HelixColors + typography
│   ├── database_service.dart          # SQLite persistence layer
│   ├── engine_service.dart            # Simulated sequencing engine
│   └── router.dart                    # GoRouter navigation
└── features/
    ├── global/
    │   ├── application/
    │   │   └── boot_sequence_provider.dart  # USB hardware probe
    │   └── presentation/
    │       ├── boot_screen.dart             # Boot + file picker
    │       └── ingestion_screen.dart        # Data ingestion view
    ├── dashboard/
    │   ├── application/
    │   │   └── operational_telemetry_provider.dart  # Live telemetry
    │   └── presentation/
    │       ├── operational_dashboard_screen.dart    # Main dashboard
    │       └── command_center.dart                  # Debug tools
    ├── clinical/
    │   ├── application/
    │   │   ├── pdf_export_service.dart      # PDF generation
    │   │   └── history_ledger_provider.dart  # Batch run history
    │   └── presentation/
    │       ├── history_ledger_screen.dart    # History archive
    │       └── clinical_directive_screen.dart # Red Card view
    └── analytics/
        └── presentation/
            └── stats_screen.dart            # Statistics view
```

## Packaging

### Linux
```bash
chmod +x packaging/linux/build_linux.sh
./packaging/linux/build_linux.sh
# → dist/helixedge_1.0.0_amd64.deb
# → dist/helixedge-1.0.0-linux-x64.tar.gz
```

### Windows
```bat
packaging\windows\build_windows.bat
:: → dist\HelixEdge_Setup_1.0.0.exe (or .zip)
```

## Version

**v1.0.0-rc1 (build 2026.05)**
