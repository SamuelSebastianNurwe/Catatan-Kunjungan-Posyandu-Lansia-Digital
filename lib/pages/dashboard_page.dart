import 'package:flutter/material.dart';

import '../data/kunjungan_model.dart';

class DashboardPage extends StatelessWidget {
  final String userEmail;
  final List<KunjunganItem> items;
  final int pendingCount;
  final bool isOnline;
  final bool isSyncing;
  final VoidCallback onSyncPressed;
  final VoidCallback onAddPressed;
  final VoidCallback onOpenList;

  const DashboardPage({
    super.key,
    required this.userEmail,
    required this.items,
    required this.pendingCount,
    required this.isOnline,
    required this.isSyncing,
    required this.onSyncPressed,
    required this.onAddPressed,
    required this.onOpenList,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hariIni = tanggalHariIni();
    final kunjunganHariIni = items.where((k) => k.tanggal == hariIni).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Posyandu Digital'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: Icon(
                isOnline
                    ? Icons.signal_cellular_alt
                    : Icons.signal_cellular_off,
                size: 16,
                color: isOnline ? colors.primary : colors.error,
              ),
              label: Text(
                isSyncing
                    ? 'Mengunggah...'
                    : (isOnline ? 'Ada sinyal' : 'Tanpa sinyal'),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Halo, Kader ${userEmail.split('@').first}!',
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'Ringkasan kunjungan rumah tanggal $hariIni',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Kunjungan Hari Ini',
                  value: '${kunjunganHariIni.length}',
                  icon: Icons.home_work_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Catatan Tertunda',
                  value: '$pendingCount',
                  icon: Icons.cloud_upload_outlined,
                  highlight: pendingCount > 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 56,
            child: FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Catat Kunjungan Baru'),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: isSyncing ? null : onSyncPressed,
            icon: const Icon(Icons.sync),
            label: Text(
              pendingCount > 0
                  ? 'Unggah $pendingCount catatan tertunda'
                  : 'Sinkronkan dengan puskesmas',
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Text(
                'Kunjungan Hari Ini',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onOpenList,
                child: const Text('Lihat semua'),
              ),
            ],
          ),
          if (kunjunganHariIni.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Belum ada kunjungan hari ini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            )
          else
            ...kunjunganHariIni
                .take(5)
                .map(
                  (k) => Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Text(k.judul)),
                      title: Text('${k.kategori} • ${k.waktu.substring(11)}'),
                      subtitle: Text(
                        k.isi,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: k.dirty
                          ? Icon(Icons.cloud_off, color: colors.error, size: 18)
                          : Icon(
                              Icons.cloud_done,
                              color: colors.primary,
                              size: 18,
                            ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: highlight ? colors.tertiaryContainer : colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.primary),
            const SizedBox(height: 10),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
