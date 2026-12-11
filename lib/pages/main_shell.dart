import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/kunjungan_model.dart';
import '../data/kunjungan_repository.dart';
import '../utils/snackbar_helper.dart';
import '../widgets/kunjungan_form_dialog.dart';
import 'dashboard_page.dart';
import 'kunjungan_page.dart';
import 'profile_page.dart';

class MainShell extends StatefulWidget {
  final KunjunganRepository repo;
  final User user;
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;

  const MainShell({
    super.key,
    required this.repo,
    required this.user,
    required this.isDark,
    required this.onThemeChanged,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  List<KunjunganItem> _items = [];
  int _pendingCount = 0;
  bool _isSyncing = false;
  bool _isOnline = true;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  String get _userId => widget.user.id;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadLocalAndSync();
    _connSub = Connectivity().onConnectivityChanged.listen((results) {
      final online = !results.contains(ConnectivityResult.none);
      if (mounted) setState(() => _isOnline = online);
      if (online) _syncNow(silent: true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncNow(silent: true);
  }

  Future<void> _loadLocal() async {
    final items = await widget.repo.getLocal(_userId);
    final pending = await widget.repo.countPending(_userId);
    if (mounted) {
      setState(() {
        _items = items;
        _pendingCount = pending;
      });
    }
  }

  Future<void> _loadLocalAndSync() async {
    await _loadLocal();
    await _syncNow(silent: true);
  }

  Future<void> _syncNow({bool silent = false}) async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      await widget.repo.sync(_userId);
      await _loadLocal();
      if (mounted && !silent) {
        SnackbarHelper.showSuccess(
          context,
          'Data kunjungan berhasil diunggah.',
        );
      }
    } catch (_) {
      await _loadLocal();
      if (mounted && !silent) {
        SnackbarHelper.showError(
          context,
          'Sinyal tidak tersedia. Catatan tetap aman di perangkat.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  // ---------- CRUD terpusat, dipakai Dasbor dan halaman Kunjungan ----------

  Future<void> _tambahKunjungan() async {
    final hasil = await showKunjunganForm(context);
    if (hasil == null) return;
    final item = await widget.repo.create(
      userId: _userId,
      judul: hasil.judul,
      isi: hasil.isi,
      kategori: hasil.kategori,
    );
    await _loadLocal();
    if (!mounted) return;
    SnackbarHelper.showSuccess(
      context,
      'Kunjungan ${item.judul} tersimpan di perangkat.',
    );
    _syncNow(silent: true);
  }

  Future<void> _ubahKunjungan(KunjunganItem item) async {
    final hasil = await showKunjunganForm(context, editItem: item);
    if (hasil == null) return;
    await widget.repo.update(
      item,
      judul: hasil.judul,
      isi: hasil.isi,
      kategori: hasil.kategori,
    );
    await _loadLocal();
    if (!mounted) return;
    SnackbarHelper.showSuccess(context, 'Perubahan catatan disimpan.');
    _syncNow(silent: true);
  }

  Future<void> _hapusKunjungan(KunjunganItem item) async {
    await widget.repo.softDelete(item);
    await _loadLocal();
    if (!mounted) return;
    SnackbarHelper.showUndo(
      context,
      message: 'Catatan ${item.judul} dihapus.',
      onUndo: () async {
        await widget.repo.restore(item);
        await _loadLocal();
        _syncNow(silent: true);
      },
    );
    _syncNow(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardPage(
            userEmail: widget.user.email ?? '-',
            items: _items,
            pendingCount: _pendingCount,
            isOnline: _isOnline,
            isSyncing: _isSyncing,
            onSyncPressed: () => _syncNow(),
            onAddPressed: _tambahKunjungan,
            onOpenList: () => setState(() => _selectedIndex = 1),
          ),
          KunjunganPage(
            items: _items,
            pendingCount: _pendingCount,
            isSyncing: _isSyncing,
            onAdd: _tambahKunjungan,
            onEdit: _ubahKunjungan,
            onDelete: _hapusKunjungan,
            onSyncPressed: () => _syncNow(),
          ),
          ProfilePage(
            user: widget.user,
            items: _items,
            pendingCount: _pendingCount,
            isDark: widget.isDark,
            isSyncing: _isSyncing,
            onThemeChanged: widget.onThemeChanged,
            onSyncPressed: () => _syncNow(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dasbor',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _pendingCount > 0,
              label: Text('$_pendingCount'),
              child: const Icon(Icons.assignment_outlined),
            ),
            selectedIcon: const Icon(Icons.assignment_rounded),
            label: 'Kunjungan',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
