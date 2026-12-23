// OWNER: Widya
// ============================================================================
// Util tanggal: label singkat Bahasa Indonesia untuk daftar bill.
// File ini murni Dart (tanpa Flutter) supaya mudah dipakai di mana saja.
// ============================================================================

/// Nama bulan singkat Bahasa Indonesia, indeks 0 = Januari.
const List<String> _namaBulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Ubah DateTime jadi label tanggal singkat Bahasa Indonesia.
///
/// Contoh: 'Hari ini', 'Kemarin', '3 hari lalu', '1 Des 2026'.
String labelTanggal(DateTime waktu, {DateTime? sekarang}) {
  final acuan = sekarang ?? DateTime.now();

  // Bandingkan tanggal saja supaya jam/menit/detik tidak berpengaruh.
  final tanggalWaktu = DateTime(waktu.year, waktu.month, waktu.day);
  final tanggalAcuan = DateTime(acuan.year, acuan.month, acuan.day);
  final selisih = tanggalAcuan.difference(tanggalWaktu).inDays;

  if (selisih <= 0) return 'Hari ini';
  if (selisih == 1) return 'Kemarin';
  if (selisih <= 6) return '$selisih hari lalu';
  return '${waktu.day} ${_namaBulan[waktu.month - 1]} ${waktu.year}';
}
