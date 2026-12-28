# Fluree Calendar Lab

A two-part Flutter & [Fluree DB v4](https://flur.ee) exploration comparing two persistence architectures for a desktop/mobile event calendar:

1. **Local JSON + Clojure TCP Socket Relay** (`01-clojure-socket-calendar/`)
2. **Direct-to-Fluree HTTP JSON-LD Client** (`02-direct-fluree-calendar/`)

---

## Architecture Comparison

| Feature | `01-clojure-socket-calendar` | `02-direct-fluree-calendar` |
| :--- | :--- | :--- |
| **Persistence Strategy** | Local JSON files (`<timestamp>.json`) + TCP relay | Direct HTTP JSON-LD transactions to Fluree DB v4 |
| **Middleware** | Clojure TCP socket server (`localhost:12345`) | None — Flutter talks directly to Fluree (`localhost:8090`) |
| **Core Dart Services** | `EventFileStorage`, `CalendarSocketClient` | `FlureeService` |
| **Archive & Delete** | Moves files to `calendar_archive/` or deletes from disk | Updates `cal:status` to `"archived"` or retracts triples |
| **Key Dependencies** | `table_calendar`, `path_provider`, `dart:io` sockets | `table_calendar`, `http` |

---

## Repository Structure

```text
fluree-calendar-lab/
├── .gitignore
├── README.md
├── 01-clojure-socket-calendar/      # Version 1: Local file store + Clojure TCP relay
│   ├── pubspec.yaml
│   ├── dartdoc_options.yaml
│   ├── README.md
│   └── lib/
│       ├── main.dart
│       ├── event_model.dart
│       ├── event_storage.dart
│       └── event_dialog.dart
└── 02-direct-fluree-calendar/       # Version 2: Direct HTTP JSON-LD client for Fluree v4
    ├── pubspec.yaml
    ├── dartdoc_options.yaml
    ├── architecture.mmd
    ├── README.md
    └── lib/
        ├── main.dart
        ├── event_model.dart
        ├── fluree_service.dart
        └── event_dialog.dart
```

---

## Prerequisites

* **Flutter & Dart SDK** (Dart 3+)
* **Docker** running a local Fluree DB v4 server on port `8090`:
  ```bash
  docker run -d --name fluree -p 8090:8090 -v fluree-data:/var/lib/fluree fluree/server:latest
  ```

---

## Quick Start

### Running Version 1 (`01-clojure-socket-calendar`)
1. Start your Clojure TCP socket server on `localhost:12345`.
2. Launch the Flutter client:
   ```bash
   cd 01-clojure-socket-calendar
   flutter pub get
   flutter run -d linux
   ```

### Running Version 2 (`02-direct-fluree-calendar`)
1. Ensure the Fluree container is healthy (`curl http://localhost:8090/health`).
2. Launch the Flutter client (automatically bootstraps the `calendar:demo` ledger on first run):
   ```bash
   cd 02-direct-fluree-calendar
   flutter pub get
   flutter run -d linux
   ```

---

## Documentation & Diagrams

Both sub-projects use `///` Effective Dart doc comments, `dartdoc_options.yaml`, and [`dcdg_dart3`](https://pub.dev) for architecture diagrams:

```bash
# Regenerate HTML API reference (outputs to doc/api/)
dart doc

# Regenerate Mermaid class diagram
dcdg_dart3 -b mermaid --exclude '^flutter' -o architecture.mmd
```

