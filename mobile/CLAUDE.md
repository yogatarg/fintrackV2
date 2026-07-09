# FinTrack — Offline First Flutter App

## Status Project
Sedang dalam proses migrasi dari Laravel + Flutter (client-server)
ke Flutter Offline-Only menggunakan Drift (SQLite).

## Branch Aktif
feature/offline-first

## Tech Stack
- Flutter + Dart
- Drift (SQLite ORM) untuk database lokal
- Riverpod untuk state management
- fl_chart untuk grafik

## Fase Migrasi (Roadmap)
- [x] Fase 1 — Setup Drift database, tables, AppDatabase
- [x] Fase 2 — Hapus Auth (login/register), update main.dart
- [x] Fase 3 — Hapus network layer (Dio, token, API constants)
- [x] Fase 4 — Implementasi DAOs (wallet, category, transaction, budget, saving goal)
- [x] Fase 5 — Ganti semua providers ke local repository
- [x] Fase 6 — Port analytics ke Dart (dulu di PHP Laravel)
- [x] Fase 7 — Settings screen + Backup/Export/Import
- [x] Fase 8 — Testing semua fitur
- [ ] Fase 9 — Cleanup dan build APK final

## Yang Sudah Selesai (Fase 1)
- lib/core/database/app_database.dart — Drift DB entry point
- lib/core/database/database_provider.dart — Riverpod provider
- lib/data/local/tables/ — semua table definitions (6 tables)
- lib/core/database/app_database.g.dart — sudah ter-generate
- flutter run berhasil — tampil "FinTrack Offline Mode"

## Yang Sudah Selesai (Fase 2)
- lib/presentation/screens/auth/ (login_screen.dart, register_screen.dart) — dihapus
- lib/providers/auth_provider.dart — dihapus
- lib/main.dart — AuthGate dihapus, home langsung `MainShell()` tanpa cek login
- lib/presentation/screens/main_shell.dart — class di-rename dari `PlaceholderScreen` ke `MainShell` agar importable dari main.dart
- flutter analyze bersih (0 error), tidak ada lagi referensi AuthGate/LoginScreen/authProvider

## Yang Sudah Selesai (Fase 3)
- lib/core/network/ (api_client.dart, network_providers.dart, token_storage.dart) — dihapus
- lib/core/constants/api_constants.dart — dihapus
- pubspec.yaml — dependency dio, pretty_dio_logger, flutter_secure_storage sudah tidak ada
- Tidak ada lagi referensi ke core/network atau api_constants di lib/

## Yang Sudah Selesai (Fase 4)
- lib/data/local/daos/wallet_dao.dart — WalletDao: watchAllWallets, getAllWallets, createWallet, updateWallet, deleteWallet (soft delete), getTotalBalance
- lib/data/local/daos/category_dao.dart — CategoryDao: watchAllCategories, watchCategoriesByType, getAllCategories, createCategory, updateCategory (kecuali isDefault), deleteCategory (soft delete, kecuali isDefault)
- lib/data/local/daos/budget_dao.dart — BudgetDao: watchAllBudgets (join Category), watchActiveBudgets (join Category), getAllBudgets, findActiveBudgetByCategory, createBudget, updateBudget, deleteBudget (soft delete), syncSpentAmount (recalc dari Transactions)
- lib/data/local/daos/saving_goal_dao.dart — SavingGoalDao: watchAllGoals, watchActiveGoals, getAllGoals, createGoal, updateGoal, addProgress (auto-complete saat currentAmount >= targetAmount), deleteGoal (soft delete)
- lib/data/local/daos/transaction_dao.dart — TransactionDao: watchAllTransactions (join Wallet+Category, filter type/wallet/category/tanggal), getAllTransactions, getMonthlyTotal, getExpenseByCategory, getMonthlyTrend, createTransaction, updateTransaction, deleteTransaction (semua transactional: update wallet balance + sync budget)
- lib/core/database/app_database.g.dart — sudah di-regenerate ulang dengan semua DAOs terdaftar (`daos: [WalletDao, CategoryDao, BudgetDao, SavingGoalDao, TransactionDao]`)
- flutter analyze bersih (0 error, 0 warning), flutter run (Chrome) berhasil membuka app

## Yang Sudah Selesai (Fase 5)
- lib/data/local/repositories/ (5 file) — thin wrapper di atas masing-masing DAO:
  - local_wallet_repository.dart — LocalWalletRepository
  - local_category_repository.dart — LocalCategoryRepository
  - local_budget_repository.dart — LocalBudgetRepository
  - local_saving_goal_repository.dart — LocalSavingGoalRepository
  - local_transaction_repository.dart — LocalTransactionRepository
- lib/core/database/repository_providers.dart — DAO providers (walletDaoProvider, categoryDaoProvider, budgetDaoProvider, savingGoalDaoProvider, transactionDaoProvider) + Repository providers (walletRepositoryProvider, categoryRepositoryProvider, budgetRepositoryProvider, savingGoalRepositoryProvider, transactionRepositoryProvider), semua dibangun di atas databaseProvider
- lib/providers/wallet_provider.dart, category_provider.dart, budget_provider.dart, saving_goal_provider.dart, transaction_provider.dart, dashboard_provider.dart — semua diimplementasikan penuh sebagai StateNotifier yang subscribe ke stream DAO (watchAll/watchActive/dll), dengan create/update/delete yang delegasi ke repository
- Semua providers sudah terhubung ke local repository via Drift streams. UI akan otomatis update setiap ada perubahan data di SQLite.
- flutter analyze bersih (0 error, 0 warning), flutter run (Chrome) berhasil membuka app tanpa crash

## Yang Sudah Selesai (Fase 6)
- lib/core/services/analytics_service.dart (baru) — AnalyticsService, konstruktor menerima AppDatabase langsung (bukan lewat repository)
- lib/providers/analytics_provider.dart (updated) — analyticsServiceProvider + 8 FutureProvider.autoDispose, satu per fitur analitik
- AnalyticsService sudah diimplementasi dengan 8 fitur analitik lokal: spending alert, budget risk, spending prediction, saving recommendation, financial health score, anomaly detection, monthly review, no spend day
- Semua analytics dihitung langsung dari data lokal (Drift/SQLite) — tidak ada lagi ketergantungan ke PHP Laravel Analytics services
- flutter analyze bersih (0 error, 0 warning), flutter run (Chrome) berhasil membuka app tanpa crash

## Yang Sudah Selesai (Fase 7)
- lib/providers/settings_provider.dart — SettingsState (userName, currency, isLoading), SettingsNotifier (updateUserName, updateCurrency), baca/tulis lewat AppDatabase.getSetting/setSetting
- lib/core/services/backup_service.dart — BackupService: pickBackupFile, exportJson, exportCsv (share via share_plus), importJson (baca file → preview), executeImport (insert langsung ke tabel via db.into(...).insert(), bukan lewat DAO, supaya tidak dobel hitung wallet balance/budget spentAmount saat restore); ImportResult (.success/.error/.preview)
- lib/presentation/screens/settings/settings_screen.dart — SettingsScreen: edit nama pengguna, pilih currency, tombol ke BackupImportScreen, tombol reset semua data (clearAllData)
- lib/presentation/screens/settings/backup_screen.dart — BackupImportScreen: export JSON/CSV, pick file untuk import, preview data sebelum konfirmasi, jalankan executeImport
- lib/presentation/screens/splash/splash_screen.dart — splash screen yang inisialisasi databaseProvider + settingsProvider sebelum masuk ke MainShell
- lib/presentation/screens/main_shell.dart — bottom navigation 5 tab (Dashboard, Transaksi, Wallet, Budget & Tabungan, Pengaturan) pakai IndexedStack
- Semua screen di presentation/screens/ sudah diimplementasikan penuh — TIDAK ADA LAGI PLACEHOLDER: Wallet (list+form), Category (list+form), Transaction (list+form+filter sheet), Budget (list+form), Saving Goal (list+form+add progress sheet), Dashboard (balance card, expense chart, monthly trend chart, banner ke Analytics), Analytics (8 kartu: spending alert, financial health, budget risk, spending prediction, saving recommendation, anomaly, no spend day, monthly review), Settings, Backup/Import, Budget & Tabungan (TabBar 2 tab)
- flutter analyze bersih (0 error, 0 warning, sisa 12 info-level lint pre-existing yang sama sejak awal)
- Status: siap lanjut ke Fase 8 (Testing semua fitur)

## Yang Sudah Selesai (Fase 8)
- test/ (baru) — 11 file test (81 test total), dijalankan via `flutter test` karena `flutter run` tidak bisa dipakai di environment dev ini (Windows desktop: toolchain MSVC rusak; Chrome: drift-web belum dikonfigurasi; Android emulator: gagal attach ke adb)
  - smoke_test.dart, wallet_test.dart, category_test.dart, transaction_test.dart, budget_test.dart, saving_goal_test.dart, analytics_test.dart, settings_test.dart, dashboard_test.dart, app_launch_test.dart, offline_test.dart
  - test/helpers/test_container.dart — `createTestDatabase()` (in-memory NativeDatabase via `AppDatabase.forTesting`), `testW()` wrapper, `useTallSurface()`, `flushRealAsyncGap()`
  - test/helpers/fake_platform_channels.dart — fake `PathProviderPlatform`/`SharePlatform` untuk test export JSON/CSV tanpa OS dialog asli
- lib/core/database/app_database.dart — tambah constructor `AppDatabase.forTesting(QueryExecutor)` (additive, tidak mengubah constructor asli) supaya test bisa pakai in-memory SQLite
- Hasil: **81/81 test PASS**, `flutter analyze` bersih (0 error, 0 warning)
- Checklist fitur: **9/10 PASS**, 1 partial — ubah currency ❌ tidak bisa dites karena tidak ada UI currency selector di Settings (state/plumbing di `SettingsNotifier.updateCurrency` sudah ada & teruji, tinggal widget-nya belum dibuat — **known gap, bisa ditambahkan di fase berikutnya**)
- 3 bug nyata ditemukan & diperbaiki selama testing:
  1. `TextEditingController` dipakai setelah `dispose()` di `settings_screen.dart` (`_showEditNameDialog`) — crash setiap tekan Simpan/Batal di dialog Ubah Nama. Fix: dispose ditunda via `addPostFrameCallback`.
  2. `ListTile` di dalam `AppCard` kehilangan ink splash (assertion Flutter) karena `DecoratedBox` milik `AppCard` menutupi Material ancestor — muncul di setiap render `SettingsScreen`. Fix: bungkus tiap grup `ListTile` dengan `Material(color: Colors.transparent, ...)`.
  3. Tabrakan Hero tag `FloatingActionButton` — `MainShell` pakai `IndexedStack` yang me-mount 5 tab sekaligus, dan Wallet/Transaksi/Budget/Saving Goal semua punya FAB dengan hero tag default yang sama → crash saat animasi transisi halaman (termasuk transisi splash→MainShell asli). Fix: `heroTag` unik per FAB di 5 screen (wallet, category, transaction, budget, saving goal).
- Status: siap lanjut ke Fase 9 (Cleanup dan build APK final)

## Yang Perlu Diketahui
- Tidak ada lagi Dio, tidak ada lagi API calls
- Database seed kategori default sudah ada di app_database.dart
- App_database.g.dart sudah ter-generate, jangan dihapus
- Windows desktop build (flutter run -d windows) gagal karena masalah toolchain MSVC vs permission_handler_windows (<experimental/coroutine> deprecated), belum ada fix — gunakan Chrome/Android untuk verifikasi sementara

## Struktur Folder Penting
lib/
├── core/
│   ├── constants/app_constants.dart  ← warna, typography, spacing
│   ├── database/app_database.dart    ← Drift entry point
│   ├── database/database_provider.dart
│   ├── database/repository_providers.dart ← DAO + Repository providers (Fase 5)
│   ├── services/analytics_service.dart ← 8 fitur analitik lokal (Fase 6)
│   └── utils/currency_formatter.dart, date_formatter.dart
├── data/local/
│   ├── tables/                       ← semua Drift table
│   ├── daos/                         ← 5 DAO sudah diimplementasi (Fase 4)
│   └── repositories/                 ← 5 repository sudah diimplementasi (Fase 5)
├── providers/                        ← 8 provider sudah diimplementasi (Fase 5, 6, 7)
└── presentation/
    ├── screens/                      ← semua screen sudah diimplementasi penuh (Fase 7), tidak ada lagi placeholder
    └── widgets/                      ← dashboard widgets (balance card, expense chart, monthly trend chart) & common widgets sudah dipakai penuh

## Aturan Penting
- Jangan hapus app_database.g.dart
- Jangan ubah schema di tables/ tanpa jalankan build_runner
- Setiap ubah .dart yang ada @DriftDatabase atau @DriftAccessor,
  harus jalankan: dart run build_runner build
- Gunakan AppColors dari app_constants.dart untuk semua warna
- Target: semua fitur berjalan 100% offline tanpa internet