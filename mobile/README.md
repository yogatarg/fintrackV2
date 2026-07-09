# FinTrack — Offline First Personal Finance

Aplikasi keuangan pribadi yang berjalan 100% offline — semua data tersimpan
lokal di perangkat, tidak ada server, tidak ada koneksi internet yang
dibutuhkan.

## Tech Stack

- **Flutter** + Dart
- **Drift** (SQLite ORM) untuk database lokal
- **Riverpod** untuk state management
- **fl_chart** untuk grafik

## Fitur

- **Wallet** — kelola banyak dompet (tunai, bank, e-wallet, investasi)
- **Kategori** — kategori income/expense (default + custom)
- **Transaksi** — catat income/expense dengan filter & pengelompokan tanggal
- **Budget** — target pengeluaran per kategori dengan deteksi risiko otomatis
- **Saving Goal** — target tabungan dengan progress tracking & auto-complete
- **Analytics** — 8 insight otomatis: spending alert, financial health score,
  budget risk, spending prediction, saving recommendation, anomaly detection,
  no-spend day streak, monthly review
- **Backup/Export** — export data ke JSON atau CSV

## Build

```bash
flutter pub get
flutter build apk --release --split-per-abi
```

## Testing

```bash
flutter test
```

Test suite: 11 file, 81 test (DAO/business-logic tests + widget tests
terhadap database SQLite in-memory).

## Development

Lihat [CLAUDE.md](CLAUDE.md) untuk detail arsitektur, roadmap migrasi, dan
catatan pengembangan.
