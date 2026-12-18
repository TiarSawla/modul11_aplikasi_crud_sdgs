import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'stok_pangan_repository.dart';

class StokPanganPage extends StatefulWidget {
  const StokPanganPage({super.key});

  @override
  State<StokPanganPage> createState() => _StokPanganPageState();
}

class _StokPanganPageState extends State<StokPanganPage> {
  final repo = StokPanganRepository();
  final form = GlobalKey<FormState>();
  final nama = TextEditingController();
  final jumlah = TextEditingController();
  final status = TextEditingController();
  final kadaluarsa = TextEditingController();
  late Future<List<StokPangan>> items;
  int? editingId;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    items = repo.list();
  }

  @override
  void dispose() {
    nama.dispose();
    jumlah.dispose();
    status.dispose();
    kadaluarsa.dispose();
    super.dispose();
  }

  void refresh() {
    setState(() {
      items = repo.list();
    });
  }

  void resetForm() {
    form.currentState?.reset();
    nama.clear();
    jumlah.clear();
    status.clear();
    kadaluarsa.clear();
    editingId = null;
  }

  void startEdit(StokPangan row) {
    setState(() {
      form.currentState?.reset();
      editingId = row['id'] as int;
      nama.text = row['nama_bahan'] as String;
      jumlah.text = angka(row['jumlah'] as num);
      status.text = row['status_pakai'] as String;
      kadaluarsa.text = row['tanggal_kadaluarsa'] as String;
    });
  }

  Future<void> runAction(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      final text = switch (error) {
        PostgrestException e => e.message,
        AuthException e => e.message,
        StateError e => e.message.toString(),
        _ => 'Permintaan gagal. Periksa koneksi dan coba lagi.',
      };
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  double? parseJumlah(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    final id = editingId;
    final namaBahan = nama.text.trim();
    final qty = parseJumlah(jumlah.text)!;
    final statusPakai = status.text.trim();
    final tanggal = DateTime.parse(kadaluarsa.text.trim());
    await runAction(() async {
      if (id == null) {
        await repo.add(namaBahan, qty, statusPakai, tanggal);
      } else {
        await repo.edit(id, namaBahan, qty, statusPakai, tanggal);
      }
      if (!mounted) return;
      resetForm();
      refresh();
    });
  }

  Future<void> confirmDelete(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Hapus bahan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await runAction(() async {
      await repo.remove(id);
      if (!mounted) return;
      if (editingId == id) resetForm();
      refresh();
    });
  }

  String? requiredText(String? value) =>
      (value ?? '').trim().isEmpty ? 'Wajib diisi' : null;

  String? validateJumlah(String? value) {
    final parsed = parseJumlah(value ?? '');
    return parsed == null || parsed <= 0 ? 'Isi angka lebih dari 0' : null;
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(kadaluarsa.text) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) kadaluarsa.text = tanggalIso(picked);
  }

  String? validateTanggal(String? value) =>
      DateTime.tryParse((value ?? '').trim()) == null
      ? 'Pilih tanggal kadaluarsa'
      : null;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('StokPangan'),
      actions: [
        IconButton(
          tooltip: 'Muat ulang',
          icon: const Icon(Icons.refresh),
          onPressed: busy ? null : refresh,
        ),
        TextButton(
          onPressed: busy
              ? null
              : () => runAction(() => Supabase.instance.client.auth.signOut()),
          child: const Text('Keluar'),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Form(
          key: form,
          child: Column(
            children: [
              Text(editingId == null ? 'Tambah bahan' : 'Edit bahan'),
              TextFormField(
                controller: nama,
                enabled: !busy,
                maxLength: 100,
                validator: requiredText,
                decoration: const InputDecoration(labelText: 'Nama bahan'),
              ),
              TextFormField(
                controller: jumlah,
                enabled: !busy,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: validateJumlah,
                decoration: const InputDecoration(labelText: 'Jumlah'),
              ),
              SizedBox(height: 15),
              TextFormField(
                controller: status,
                enabled: !busy,
                maxLength: 50,
                validator: requiredText,
                decoration: const InputDecoration(labelText: 'Status pakai'),
              ),
              SizedBox(height: 15),
              TextFormField(
                controller: kadaluarsa,
                readOnly: true,
                enabled: !busy,
                validator: validateTanggal,
                onTap: busy ? null : pickDate,
                decoration: const InputDecoration(
                  labelText: 'Tanggal kadaluarsa',
                  suffixIcon: Icon(Icons.calendar_month),
                ),
              ),
              SizedBox(height: 15),
              FilledButton(
                onPressed: busy ? null : save,
                child: Text(busy ? 'Memproses...' : 'Simpan'),
              ),
              SizedBox(height: 15),
              if (editingId != null)
                TextButton(
                  onPressed: busy ? null : () => setState(resetForm),
                  child: const Text('Batal edit'),
                ),
            ],
          ),
        ),
        const Divider(),
        FutureBuilder<List<StokPangan>>(
          future: items,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return const Text('Gagal memuat. Tekan ikon Muat ulang.');
            }
            final rows = snap.data ?? <StokPangan>[];
            if (rows.isEmpty) return const Text('Belum ada bahan.');
            return Column(
              children: rows
                  .map(
                    (row) => ExpansionTile(
                      title: Text(row['nama_bahan'] as String),
                      subtitle: Text(row['tanggal_kadaluarsa'] as String),
                      children: [
                        ListTile(
                          title: Text(
                            'Jumlah: ${angka(row['jumlah'] as num)}'
                            ' · Status: ${row['status_pakai']}',
                          ),
                        ),
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: busy ? null : () => startEdit(row),
                              child: const Text('Edit'),
                            ),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => confirmDelete(row['id'] as int),
                              child: const Text('Hapus'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    ),
  );
}
