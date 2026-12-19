# Flutter Offline-First Contacts Manager

A responsive, offline-first Contacts Manager built with Flutter, BLoC, Clean Architecture, and SQLite as the single source of truth.

## Features

- **Offline-First Architecture**: UI always reads from SQLite; remote API responses are cached locally.
- **Sync Queue & Exponential Backoff**: Create, update, and delete operations update SQLite first, queue pending sync operations, and automatically sync when connectivity returns.
- **Operation Coalescing**: Handles offline `create -> edit` (merges into pending create) and `edit -> delete` / `create -> delete` scenarios cleanly.
- **DummyJSON Simulated CRUD Handling**: Gracefully handles non-persisted IDs returned by DummyJSON (`https://dummyjson.com/users`).
- **Pagination & Infinite Scroll**: Fetches paginated users and loads more on scroll.
- **Offline Search**: Searches contacts by name and email in SQLite with a 350ms debounce.
- **Pull-to-Refresh & Manual Sync**: Refresh from the server and retry failed sync operations.
- **Responsive UI**: Adapts between single-column list on mobile and multi-column grid on tablets, with text-scaling support.

## Tech Stack

- **State Management**: `flutter_bloc`
- **Local Database**: `sqflite` (`sqflite_common_ffi` for desktop, `sqflite_common_ffi_web` for web)
- **Networking**: `dio`
- **Dependency Injection**: `get_it`
- **Navigation**: `go_router`
- **Connectivity**: `connectivity_plus`
- **Equality**: `equatable`
- **Testing**: `flutter_test`, `mocktail`

## Project Structure

```text
lib/
├── core/
│   ├── constants/       # API endpoints, pagination, debounce, retry constants
│   ├── database/        # SQLite initialization and schema
│   ├── di/              # GetIt service locator
│   ├── error/           # Failure classes
│   ├── network/         # Dio client & connectivity monitor
│   └── router/          # GoRouter configuration
├── domain/
│   ├── entities/        # Contact & SyncOperation
│   ├── repositories/    # ContactRepository interface
│   └── usecases/        # Get, Search, Create, Update, Delete, Sync
├── data/
│   ├── datasources/     # Local (SQLite) & Remote (DummyJSON) data sources
│   ├── models/          # JSON & DB mapping models
│   └── repositories/    # Offline-first repository implementation
├── sync/
│   ├── sync_queue.dart  # Persistent SQLite sync queue & coalescing
│   └── sync_manager.dart# Connectivity listener & exponential backoff sync
└── presentation/
    ├── bloc/            # ContactsBloc, Events, States
    ├── screens/         # List, Detail, Form screens
    └── widgets/         # Avatar, ListItem, SyncBadge, Banner, Empty/Error
```

## Getting Started

1. **Install dependencies**
   ```bash
   flutter pub get
   ```

2. **Run on Android / iOS / Windows**
   ```bash
   flutter run
   ```

3. **Run on Web (Chrome)**
   ```bash
   dart run sqflite_common_ffi_web:setup
   flutter run -d chrome
   ```

4. **Build Android Release APK**
   ```bash
   flutter build apk --release
   ```

## Running Tests & Static Analysis

```bash
flutter analyze
flutter test
```
