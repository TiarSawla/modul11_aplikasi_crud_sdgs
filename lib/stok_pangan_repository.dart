import 'package:supabase_flutter/supabase_flutter.dart';

typedef StokPangan = Map<String, dynamic>;

String tanggalIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

String angka(num v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

class StokPanganRepository {
  final _db = Supabase.instance.client;

  Future<List<StokPangan>> list() async {
    return await _db
        .from('stok_pangan')
        .select('id, nama_bahan, jumlah, status_pakai, tanggal_kadaluarsa')
        .order('created_at', ascending: false)
        .order('id', ascending: false);
  }

  Future<void> add(
    String namaBahan,
    double jumlah,
    String statusPakai,
    DateTime kadaluarsa,
  ) async {
    await _db.from('stok_pangan').insert({
      'nama_bahan': namaBahan,
      'jumlah': jumlah,
      'status_pakai': statusPakai,
      'tanggal_kadaluarsa': tanggalIso(kadaluarsa),
    });
  }

  Future<void> edit(
    int id,
    String namaBahan,
    double jumlah,
    String statusPakai,
    DateTime kadaluarsa,
  ) async {
    final result = await _db
        .from('stok_pangan')
        .update({
          'nama_bahan': namaBahan,
          'jumlah': jumlah,
          'status_pakai': statusPakai,
          'tanggal_kadaluarsa': tanggalIso(kadaluarsa),
        })
        .eq('id', id)
        .select('id')
        .maybeSingle();
    if (result == null) throw StateError('Bahan tidak dapat diubah.');
  }

  Future<void> remove(int id) async {
    final result = await _db
        .from('stok_pangan')
        .delete()
        .eq('id', id)
        .select('id')
        .maybeSingle();
    if (result == null) throw StateError('Bahan tidak dapat dihapus.');
  }
}
