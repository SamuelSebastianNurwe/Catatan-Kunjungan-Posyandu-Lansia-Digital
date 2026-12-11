import 'package:flutter/material.dart';

import '../data/kunjungan_model.dart';

/// Data yang dikembalikan form setelah kader menekan Simpan.
class KunjunganFormResult {
  final String judul;
  final String isi;
  final String kategori;
  const KunjunganFormResult(this.judul, this.isi, this.kategori);
}

/// Menampilkan AlertDialog untuk mencatat atau mengubah kunjungan.
/// Mengembalikan null jika kader menekan Batal.
Future<KunjunganFormResult?> showKunjunganForm(
  BuildContext context, {
  KunjunganItem? editItem,
}) {
  return showDialog<KunjunganFormResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _KunjunganFormDialog(editItem: editItem),
  );
}

class _KunjunganFormDialog extends StatefulWidget {
  final KunjunganItem? editItem;
  const _KunjunganFormDialog({this.editItem});

  @override
  State<_KunjunganFormDialog> createState() => _KunjunganFormDialogState();
}

class _KunjunganFormDialogState extends State<_KunjunganFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judulCtrl;
  late final TextEditingController _isiCtrl;
  late String _kategori;

  @override
  void initState() {
    super.initState();
    _judulCtrl = TextEditingController(text: widget.editItem?.judul ?? '');
    _isiCtrl = TextEditingController(text: widget.editItem?.isi ?? '');
    _kategori = widget.editItem?.kategori ?? kategoriSasaran.first;
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _isiCtrl.dispose();
    super.dispose();
  }

  void _simpan() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      KunjunganFormResult(_judulCtrl.text, _isiCtrl.text, _kategori),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.editItem != null;
    return AlertDialog(
      icon: const Icon(Icons.medical_services_outlined),
      title: Text(isEdit ? 'Ubah Catatan Kunjungan' : 'Catat Kunjungan'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<String>(
                segments: kategoriSasaran
                    .map((k) => ButtonSegment(value: k, label: Text(k)))
                    .toList(),
                selected: {_kategori},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _kategori = s.first),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _judulCtrl,
                maxLength: 10,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Inisial Warga',
                  hintText: 'Contoh: SN',
                  helperText: 'Cukup inisial untuk menjaga privasi',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Inisial warga wajib diisi'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _isiCtrl,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Hasil Pemeriksaan / Tensi',
                  hintText: 'Contoh: Tensi 130/85, BB 58 kg, keluhan pusing',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Hasil pemeriksaan wajib diisi'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _simpan, child: const Text('Simpan')),
      ],
    );
  }
}
