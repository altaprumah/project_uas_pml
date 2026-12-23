// OWNER: Dimas
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/bill_repository.dart';
import 'router/app_router.dart';
import 'services/auth.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final BillRepository _repo = BillRepository.instance;

  // State untuk tombol switch dan waktu sinkronisasi
  bool _sinkronOtomatis = true;
  bool _hanyaLewatWifi = false;
  bool _isSyncing = false;
  String _terakhirSinkron = 'Belum pernah';

  // Palet warna sesuai desain
  static const Color _primaryGreen = Color(0xFF3E7B64);
  static const Color _mintSoft = Color(0xFFC3EDD8);
  static const Color _bgPage = Color(0xFFF6F7F6);
  static const Color _cardBorder = Color(0xFFEAEAEA);
  static const Color _dangerRed = Color(0xFFC63D33);

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final autoSync = await _repo.getAutoSync();
    final wifiOnly = await _repo.getWifiOnly();
    final lastSynced = await _repo.lastSyncedAt();
    if (!mounted) return;
    setState(() {
      _sinkronOtomatis = autoSync;
      _hanyaLewatWifi = wifiOnly;
      _terakhirSinkron = _formatLastSynced(lastSynced);
    });
  }

  String _formatLastSynced(DateTime? dateTime) {
    if (dateTime == null) return 'Belum pernah';
    final now = DateTime.now();
    final jam = dateTime.hour.toString().padLeft(2, '0');
    final menit = dateTime.minute.toString().padLeft(2, '0');
    final isToday = now.year == dateTime.year &&
        now.month == dateTime.month &&
        now.day == dateTime.day;
    if (isToday) return 'hari ini $jam.$menit';
    final hari = dateTime.day.toString().padLeft(2, '0');
    final bulan = dateTime.month.toString().padLeft(2, '0');
    return '$hari/$bulan/${dateTime.year} $jam.$menit';
  }

  Future<void> _sinkronkanSekarang() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);

    final result = await _repo.syncNow();
    if (!mounted) return;

    setState(() {
      _isSyncing = false;
      if (result.ok && result.syncedAt != null) {
        _terakhirSinkron = _formatLastSynced(result.syncedAt);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _keluar() async {
    await authService.keluar();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final user = authService.currentUser;

    return Scaffold(
      backgroundColor: _bgPage,
      appBar: AppBar(
        backgroundColor: _primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.home),
        ),
        title: const Text(
          'Profil',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 19,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Kartu Profil User (Althaf)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: _mintSoft,
                      child: Text(
                        user?.inisial ?? '?',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A2F),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.nama ?? '-',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F2421),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '-',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 2. Judul Bagian
              const Text(
                'Penyimpanan & Sinkronisasi',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2B302D),
                ),
              ),

              const SizedBox(height: 10),

              // 3. Kartu Pengaturan Sinkronisasi
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Baris Switch 1: Sinkron otomatis
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: _mintSoft,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.sync,
                            color: Color(0xFF1E3A2F),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Sinkron otomatis',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF1F2421),
                            ),
                          ),
                        ),
                        Switch(
                          value: _sinkronOtomatis,
                          activeThumbColor: Colors.white,
                          activeTrackColor: _primaryGreen,
                          onChanged: (val) {
                            setState(() {
                              _sinkronOtomatis = val;
                            });
                            _repo.setAutoSync(val);
                          },
                        ),
                      ],
                    ),

                    const Divider(height: 24, color: Color(0xFFEEEEEE)),

                    // Baris Switch 2: Hanya lewat Wi-Fi
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: Color(0xFFECEFED),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.wifi,
                            color: Colors.grey[700],
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Hanya lewat Wi-Fi',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF1F2421),
                            ),
                          ),
                        ),
                        Switch(
                          value: _hanyaLewatWifi,
                          activeThumbColor: Colors.white,
                          activeTrackColor: _primaryGreen,
                          inactiveThumbColor: Colors.white,
                          inactiveTrackColor: const Color(0xFFCCCCCC),
                          onChanged: (val) {
                            setState(() {
                              _hanyaLewatWifi = val;
                            });
                            // TODO: cek tipe koneksi saat connectivity_plus diizinkan.
                            _repo.setWifiOnly(val);
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Tombol Sinkronkan Sekarang
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: _sinkronkanSekarang,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _mintSoft,
                          foregroundColor: const Color(0xFF14281D),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.sync, size: 19),
                        label: const Text(
                          'Sinkronkan sekarang',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Teks Terakhir Sinkron
                    Text(
                      'Terakhir sinkron: $_terakhirSinkron',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // 3b. Tombol menuju halaman Bantuan
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton.icon(
                  onPressed: () => context.push(AppRoutes.bantuan),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF1E3A2F),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.help_outline, size: 19),
                  label: const Text(
                    'Bantuan',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // 4. Tombol Keluar di Bagian Paling Bawah
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _keluar,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _dangerRed,
                    side: BorderSide(
                      color: _dangerRed.withValues(alpha: 0.45),
                      width: 1,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.logout, size: 19),
                  label: const Text(
                    'Keluar',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}