import 'package:flutter/material.dart';

import '../data/kunjungan_model.dart';

class KunjunganPage extends StatefulWidget {
  final List<KunjunganItem> items;
  final int pendingCount;
  final bool isSyncing;
  final VoidCallback onAdd;
  final ValueChanged<KunjunganItem> onEdit;
  final ValueChanged<KunjunganItem> onDelete;
  final VoidCallback onSyncPressed;

  const KunjunganPage({
    super.key,
    required this.items,
    required this.pendingCount,
    required this.isSyncing,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onSyncPressed,
  });

  @override
  State<KunjunganPage> createState() => _KunjunganPageState();
}

class _KunjunganPageState extends State<KunjunganPage> {
  String _query = '';

  IconData _iconKategori(String kategori) => switch (kategori) {
    'Ibu Hamil' => Icons.pregnant_woman,
    'Balita' => Icons.child_care,
    _ => Icons.elderly,
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final q = _query.toLowerCase();
    final filtered = widget.items
        .where(
          (k) =>
              k.judul.toLowerCase().contains(q) ||
              k.isi.toLowerCase().contains(q),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Catatan Kunjungan (${widget.pendingCount} tertunda)'),
        actions: [
          IconButton(
            tooltip: 'Sinkronkan',
            onPressed: widget.isSyncing ? null : widget.onSyncPressed,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onAdd,
        icon: const Icon(Icons.add),
        label: const Text('Kunjungan'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SearchBar(
              hintText: 'Cari inisial warga atau catatan...',
              leading: const Icon(Icons.search),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      widget.items.isEmpty
                          ? 'Belum ada catatan kunjungan.'
                          : 'Tidak ada catatan yang cocok.',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final k = filtered[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Icon(_iconKategori(k.kategori)),
                          ),
                          title: Text(
                            '${k.judul} • ${k.kategori}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${k.waktu}${k.dirty ? '  (belum diunggah)' : ''}'
                            '\n${k.isi}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          isThreeLine: true,
                          onTap: () => widget.onEdit(k),
                          trailing: IconButton(
                            tooltip: 'Hapus',
                            icon: Icon(
                              Icons.delete_outline,
                              color: colors.error,
                            ),
                            onPressed: () => widget.onDelete(k),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
