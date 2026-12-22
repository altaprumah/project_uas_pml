# Pembagian Tugas — SplitBill (Fase Penutup)

Tujuan (permintaan dosen): aplikasi pakai Firebase, ada penyimpanan offline (per device) dan penyimpanan online yang bisa dilihat orang lain, dipakai siapa saja lewat login & register.

Status sekarang: login/register email + Google jalan; offline (sqflite) jalan; Firestore aktif TAPI sync masih manual (tombol di Profil); belum ada jalur "dilihat orang lain" — `isPublic` selalu false, `buildTautanPublik()` masih null, `pull()` hanya ambil milik sendiri, `firestore.rules` belum ada.

## Ringkasan

| Anggota | Fokus | File utama |
|---|---|---|
| Althaf | Router, auth, integrasi, splash ke router | `router/app_router.dart`, `services/*`, `main.dart` |
| Alvin | Firestore rules, baca bill publik, ops Firebase | `data/remote/*`, `firestore.rules`, `auth_service.dart` |
| Andre | Tautan publik + halaman bill publik | `services/share_service.dart`, `screens/bill_publik_screen.dart` |
| Dimas | Auto-sync, `setPublic`, `getPublicBill`, Wi-Fi only | `data/bill_repository.dart`, `data/local/*`, `profile_page.dart` |
| Lilis | Judul bill, tombol Publikasikan, undang teman | `screens/detail_bill_screen.dart` |
| Widya | Helper tanggal label, widget empty-state, halaman Bantuan, ikon aplikasi | `utils/tanggal_label.dart`, `widgets/empty_state.dart`, `screens/bantuan_screen.dart`, `mipmap-*/ic_launcher.png` |

---

## 1. Alvin — Firestore Rules + Baca Bill Publik (kerjakan paling awal)

File: `lib/data/remote/firestore_bill_remote_datasource.dart`, `lib/data/remote/bill_remote_datasource.dart`, `firestore.rules` (BARU)

1. Buat `firestore.rules` untuk koleksi `bills/{billId}`:
   - `read`   : `resource.data.isPublic == true || request.auth.uid == resource.data.ownerUid`
   - `create` : `request.auth.uid == request.resource.data.ownerUid`
   - `update` : `request.auth.uid == resource.data.ownerUid && request.resource.data.ownerUid == request.auth.uid`
   - `delete` : `request.auth.uid == resource.data.ownerUid`
   - default  : `match /{document=**} { allow read, write: if false; }`

   Pasang di Firebase Console → Firestore → Rules, dan simpan salinannya di repo.

2. Tambah method di interface `BillRemoteDataSource`:
   ```dart
   Future<Bill?> ambilPublik(String billId)
   ```
   beri default `throw` supaya implementasi lain tidak langsung error.
   Implementasi di `FirestoreBillRemoteDataSource`: baca dokumen, kembalikan `Bill` hanya kalau `isPublic == true`; kalau tidak ada / bukan publik → `null`. Harus jalan TANPA login (rules di atas sudah membolehkan read).

3. `pull()`: tambahkan bill publik milik orang lain — query kedua `where('isPublic', isEqualTo: true)` digabung ke hasil pull, supaya bill yang dibagikan muncul juga di device lain.

4. Daftarkan SHA-1 dari tiap laptop anggota di Firebase Console, lalu kabari tim untuk tarik `google-services.json` terbaru.

**DoD:** dari HP akun berbeda, bill `isPublic: true` bisa dibaca; `isPublic: false` ditolak; akun lain tidak bisa upsert bill milikmu (uji di Rules Playground).

---

## 2. Dimas — Auto-sync + Status Publikasi

File: `lib/data/bill_repository.dart`, `lib/data/local/*`, `lib/models/bill.dart`, `lib/profile_page.dart`, `pubspec.yaml`

1. **Auto-sync**: setelah `saveBill`/`deleteBill`, kalau `getAutoSync() == true`, jalankan `syncNow()` dengan debounce (Timer 2 dtk, `unawaited`). Jangan lempar error ke UI kalau gagal (`SyncResult.ok == false` cukup dibiarkan).
2. **`setPublic(String billId, bool value)`**: ubah `isPublic`, set `syncStatus = pending_upsert`, `revision.value++`, lalu picu auto-sync. Dipakai Lilis di tombol Publikasikan.
3. **`getPublicBill(String billId)`**: cek lokal dulu; kalau tidak ada / perlu segar, panggil `remote.ambilPublik(billId)` (dari Alvin) → kembalikan `Bill?`. Dipakai Andre di `BillPublikScreen`.
4. **"Hanya lewat Wi-Fi"** masih TODO di `bill_repository.dart`. Pilih satu:
   (a) tambah `connectivity_plus`, skip `syncNow` kalau `wifiOnly == true` tapi koneksi bukan wifi; atau
   (b) kalau tidak mau tambah dependency, hapus switch-nya dari `profile_page` supaya UI tidak menjanjikan fitur yang tidak ada.
   Rekomendasi: (a).
5. Tampilkan `lastSyncedAt` terbaru di Profil setelah auto-sync.

**DoD:** tambah peserta → tutup app → buka lagi → data ada; di HP lain dengan akun sama muncul tanpa tekan tombol Sinkronkan; mode pesawat tidak crash.

---

## 3. Andre — Tautan Publik + Halaman Bill Publik

File: `lib/services/share_service.dart`, `lib/screens/bill_publik_screen.dart` (BARU), `lib/models/bill_summary.dart`

1. **`buildTautanPublik(String billId)`** — ganti `=> null` jadi URL nyata:
   ```dart
   const publicBillBaseUrl = 'https://splitbill-uas.web.app/bill/';
   return '$publicBillBaseUrl$billId';
   ```
   (kalau belum ada hosting, pakai deep link `splitbill://bill/{id}` dan tulis catatan bahwa base URL diisi saat hosting tersedia.)
2. **`BillPublikScreen`** (BARU) — terima `billId`, panggil `BillRepository.instance.getPublicBill(billId)` (dari Dimas), tampilkan judul, total, saldo peserta, instruksi transfer. TANPA login, tanpa tombol edit. Kalau `null`: "Bill tidak ditemukan atau belum dipublikasikan."
3. Helper `bagikanTautanPublik(billId)` untuk dipakai Lilis di tombol share.

**DoD:** tautan dari share bisa dibuka dari akun berbeda dan menampilkan bill. (Folder `test/` tidak perlu ditambah — dosen minta tidak ada.)


---

## 4. Lilis — Detail Bill: Judul + Publikasikan

File: `lib/screens/detail_bill_screen.dart`, `lib/models/bill_models.dart`

1. **Edit judul bill**: bill baru selalu `'Bill Baru'` (`_billTitle`). Tambah dialog atau `TextField` untuk mengubah judul, lalu `_persistBill()`.
2. **Tombol/switch "Publikasikan bill"** di AppBar → panggil `BillRepository.instance.setPublic(_effectiveBillId, true)` (Dimas), lalu `ShareService.bagikanTautanPublik(...)` (Andre). Kalau tautan masih `null`, tampilkan SnackBar jujur, JANGAN klaim "tautan disalin".
3. **`_undangTeman()`** (`detail_bill_screen.dart:118`) — setelah `buildTautanPublik` ada, masukkan tautannya ke teks undangan (sekarang masih `tautan: null`).
4. Jangan ubah `_PengeluaranDialog` / `_TambahPesertaDialog` (sudah stabil).

**DoD:** buat bill → ubah judul → Publikasikan → share keluar tautan → akun lain buka tautan → masuk `BillPublikScreen` → judul baru tampil di Home.

---

## 5. Althaf — Router, Auth, Integrasi, Splash

File: `lib/router/app_router.dart`, `lib/services/*`, `lib/daftar_akun_screen.dart`, `lib/login_screen.dart` (koordinasi Alvin), `lib/main.dart`

1. **Route publik tanpa login**: `AppRoutes.billPublik = '/bill/publik/:id'` (di luar `_routePublik` supaya tidak dilempar ke `/login`) → `BillPublikScreen`. Juga route `/bantuan` → `BantuanScreen` (milik Widya).
2. **Pemicu sinkron saat app dibuka / kembali dari background**: `WidgetsBindingObserver` → `BillRepository.instance.syncNow()` kalau autoSync aktif.
3. **Merge splash Widya ke router**: pakai `lib/screens/splash_screen.dart` dan `lib/theme/app_colors.dart` APA ADANYA, tapi:
   - JANGAN ambil `lib/main.dart` dari branch Widya (ditimpa jadi MaterialApp biasa)
   - JANGAN ambil `lib/screens/home_screen.dart` (placeholder)
   - di `splash_screen.dart` ganti `_goToHome()`: `Navigator.pushReplacement` → `context.go(sudah login ? AppRoutes.home : AppRoutes.login)`
   - set `appRouter` `initialLocation` ke `AppRoutes.splash`

   Splash tampil 2,5 dtk lalu masuk Home (kalau sesi ada) atau Login.
4. **SHA-1 laptop sendiri** → Firebase Console (lewat Alvin), tarik `google-services.json` terbaru.
5. **README singkat**: cara daftar, login, buat bill, sinkron, bagikan.

**DoD:** buka app → splash → login; sudah login → langsung Home; wifi mati → Sinkronkan tidak crash; wifi nyala → data naik sendiri.

---

## 6. Widya — Kode Kecil yang Mandiri + Halaman Bantuan

File (semua BARU, kamu pemilik tunggal):
`lib/utils/tanggal_label.dart`, `lib/widgets/empty_state.dart`, `lib/screens/bantuan_screen.dart`, `mipmap-*/ic_launcher.png`

Aturan umum untuk Widya: **tiga file Dart di bawah ini tidak meng-import file lain milik anggota** (cuma `package:flutter/material.dart`), jadi tidak mungkin bentrok saat merge. Yang menyambungkan ke layar = Althaf.

### 6a. `lib/utils/tanggal_label.dart` — fungsi tanggal (logika paling ringan)

Label tanggal bill sekarang di-hardcode `'Hari ini'` di `detail_bill_screen.dart:36`. Kamu cukup bikin fungsi murninya:

```dart
// OWNER: Widya
/// Ubah DateTime jadi label singkat Bahasa Indonesia.
/// 0 hari lalu -> "Hari ini", 1 -> "Kemarin", 2..6 -> "N hari lalu",
/// >= 7 hari -> "12 Des 2026"
String labelTanggal(DateTime waktu, {DateTime? sekarang}) { ... }
```

- Pakai `sekarang ?? DateTime.now()` supaya gampang diuji manual.
- Bandingkan **tanggal** (tahun/bulan/hari), bukan jam — 23.50 vs 00.10 tetap "Kemarin".
- Nama bulan Indonesia: `['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des']`.
- Waktu di masa depan → kembalikan `"Hari ini"`.

Yang memakai fungsi ini: Dimas di `bill_repository.dart` (saat membuat `Bill.dateLabel`) atau Lilis di `detail_bill_screen.dart`. Kamu tidak perlu menyentuh file mereka — cukup kabari kalau fungsinya sudah ada.

**Uji sendiri tanpa HP:** di `detail_bill_screen` belum dipakai, jadi verifikasi dengan mata: buat file sementara `lib/coba_tanggal.dart` berisi `void main() { print(labelTanggal(...)); }` lalu `dart run lib/coba_tanggal.dart`, setelah benar hapus file itu.

### 6b. `lib/widgets/empty_state.dart` — tampilan "belum ada data"

`home_populated_screen.dart` (Andre) sekarang menampilkan `ListView` kosong kalau tidak ada bill — layar putih kosong tanpa penjelasan. Bikin widget siap pakai:

```dart
// OWNER: Widya
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.ikon,
    required this.judul,
    this.pesan,
    this.teksTombol,
    this.onTombolTap,
  });
  ...
}
```

- Layout: `Center` + `Column(mainAxisSize: min)` berisi `Icon` besar (abu-abu), `judul` (16, w600), `pesan` opsional (13, warna redup), dan `FilledButton` kalau `teksTombol != null && onTombolTap != null`.
- **Jangan ada teks spesifik aplikasi di dalam widget** — semua teks lewat parameter. Jadi widget ini netral dan bisa dipakai di Home, Pembagian, atau Bill Publik.
- Yang memasang widget ini di Home = Andre; kamu cukup menyediakan widgetnya. (Kalau Andre sempat, minta dia pakai; kalau tidak, tugasmu tetap selesai.)

### 6c. `lib/screens/bantuan_screen.dart` — halaman cara pakai

`StatelessWidget` sederhana: `Scaffold` + `AppBar('Bantuan')` + `SingleChildScrollView` + `Column` berisi judul & paragraf statis (tanpa input, tanpa state). Isi:
- "1. Daftar akun di halaman Daftar Akun"
- "2. Tambah bill lewat tombol + di Beranda"
- "3. Tambah peserta dan pengeluaran di Detail Bill"
- "4. Buka Pembagian untuk tahu siapa transfer ke siapa"
- "5. Buka Profil → Sinkronkan sekarang untuk backup ke cloud"
- "6. Bagikan bill ke teman lewat tombol berbagi"

Route `/bantuan` dan tombol menuju ke sana dipasang oleh Althaf.

### 6d. Ikon aplikasi

Timpa `android/app/src/main/res/mipmap-*/ic_launcher.png` dengan logo SplitBill (file gambar saja, tidak ada kode).

**DoD:** ketiga file baru ada dan `flutter analyze` tanpa error baru; fungsi `labelTanggal` memberi hasil benar untuk hari ini/kemarin/minggu lalu (bukti: output `dart run`); halaman Bantuan tampil di HP; ikon berubah.

---

## Urutan kerja

1. **Alvin** : firestore.rules + `ambilPublik` + pull publik (paling awal)
2. **Dimas** : auto-sync, `setPublic`, `getPublicBill`, wifi-only
3. **Andre** : `buildTautanPublik` + `BillPublikScreen`
4. **Lilis** : judul, tombol Publikasikan, undang teman
5. **Althaf**: route `/bill/publik/:id` + `/bantuan`, sync on resume, splash, README
6. **Widya** : `labelTanggal()` + `EmptyState` + halaman Bantuan + ikon (paralel kapan saja)

## Aturan agar merge aman

- **Satu file satu pemilik.** Mau sentuh file orang lain → tanya pemiliknya, atau minta Althaf yang menyambungkan.
- **`pubspec.yaml` / `pubspec.lock`**: hanya Dimas yang menambah dependency. Package lain koordinasi dulu lewat Althaf.
- **Branch baru dari `main` terbaru**: `feat/althaf-*`, `feat/alvin-rules`, `feat/andre-publik`, `feat/dim-sync`, `feat/lilis-judul`, `feat/widya-util`.
- **Header `// OWNER: <nama>`** di setiap file baru.
- Jangan tambah/hapus folder `test/` (dosen minta tidak ada).
