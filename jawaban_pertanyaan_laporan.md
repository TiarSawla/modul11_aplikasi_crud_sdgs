# Jawaban Pertanyaan Pemahaman Kode

## 1. Mengapa pengecekan `if (!mounted) return;` perlu dilakukan sebelum memanggil `ScaffoldMessenger.of(context).showSnackBar(...)` setelah operasi `async`?

Operasi `async` seperti `signInWithPassword`, `insert`, `update`, atau `delete` membutuhkan waktu, dan selama menunggu proses itu selesai pengguna dapat berpindah halaman, menekan tombol Keluar, atau widget halaman tersebut dihapus dari widget tree (misalnya karena `StreamBuilder` mengganti `StokPanganPage` dengan `AuthPage` saat sesi berakhir). Apabila setelah `await` kode langsung memanggil `ScaffoldMessenger.of(context)`, maka `context` yang dipakai adalah context milik widget yang sudah tidak terpasang lagi di tree. Flutter akan melempar error *"Looking up a deactivated widget's ancestor is unsafe"* karena `ScaffoldMessenger.of(context)` harus menelusuri ancestor dari context yang masih aktif. Pengecekan `if (!mounted) return;` memastikan widget masih terpasang sebelum `context` digunakan, sehingga aplikasi tidak crash dan tidak mencoba menampilkan `SnackBar` pada halaman yang sudah tidak ada. Pola yang sama juga dipakai pada blok `finally` (`if (mounted) setState(() => busy = false);`) agar `setState` tidak dipanggil pada State yang sudah di-dispose.

## 2. Apa fungsi method `dispose()` pada `TextEditingController` di halaman autentikasi maupun formulir CRUD?

`TextEditingController` adalah objek yang menyimpan isi kolom teks dan mendaftarkan dirinya sebagai listener ke `TextEditingValue` serta ke widget-widget `TextField`/`TextFormField` yang memakainya. Selama halaman masih hidup, controller harus tetap ada. Ketika halaman ditutup, method `dispose()` pada State dipanggil oleh framework; di situlah controller harus di-dispose (`email.dispose()`, `password.dispose()`, `nama.dispose()`, `jumlah.dispose()`, `status.dispose()`, `kadaluarsa.dispose()`, lalu `super.dispose()`). Fungsinya adalah melepaskan listener dan membebaskan memori yang dipakai controller sehingga tidak terjadi kebocoran memori (memory leak). Jika controller tidak di-dispose, Flutter akan melaporkan error *"A TextEditingController was used after being disposed"* atau assertion kebocoran pada mode debug ketika objek tersebut masih memegang referensi ke elemen yang sudah hancur.

## 3. Pada policy `UPDATE` di tabel Anda, apa perbedaan peran klausa `USING` dan klausa `WITH CHECK`?

Pada policy `stok_pangan_ubah`:

```sql
create policy stok_pangan_ubah on public.stok_pangan
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
```

Klausa `USING` menentukan baris lama mana yang boleh dipilih untuk diubah. PostgreSQL mengevaluasi `USING` terhadap isi baris sebelum perubahan dilakukan; baris yang tidak lolos (misalnya `user_id` milik akun lain) tidak akan terlihat oleh perintah `UPDATE` sehingga tidak bisa diubah. Klausa `WITH CHECK` menentukan apakah baris hasil perubahan (nilai baru setelah `UPDATE`) masih memenuhi syarat untuk disimpan. `WITH CHECK` dievaluasi terhadap nilai baris sesudah perubahan, sehingga mencegah pengguna mengubah kepemilikan data, misalnya mengganti `user_id` menjadi milik akun lain atau mengubah data hingga melanggar aturan kepemilikan. Keduanya saling melengkapi: `USING` melindungi baris yang sudah ada dari perubahan oleh bukan pemiliknya, sedangkan `WITH CHECK` melindungi integritas kepemilikan setelah perubahan. Karena keduanya memakai `(select auth.uid()) = user_id`, hasilnya adalah pengguna hanya dapat mengubah barisnya sendiri dan baris hasil ubahan tetap menjadi miliknya.

## 4. Mengapa `service_role / secret key` tidak boleh digunakan di dalam kode aplikasi Flutter?

`service_role` key adalah kunci rahasia server yang melewati seluruh kebijakan Row Level Security dan memiliki hak penuh atas database (membaca, menulis, dan menghapus data semua pengguna, serta mengakses layanan administratif). Kunci ini dirancang hanya untuk dipakai di sisi server yang tepercaya, seperti Edge Function atau backend. Kode Flutter yang dikompilasi menjadi APK dapat dibongkar (decompile) atau diperiksa string-nya dengan mudah, sehingga kunci yang ditanam di aplikasi dapat diambil siapa pun. Jika `service_role` key bocor, penyerang dapat membaca dan menghapus seluruh data semua akun tanpa terhalang RLS. Oleh karena itu aplikasi klien hanya boleh memakai `publishable key` (`sb_publishable_...`) yang bersifat publik dan aksesnya dibatasi oleh kebijakan RLS serta `GRANT` kolom di database. Karena itu pula kredensial dibaca lewat `--dart-define-from-file=supabase.json` dan file `supabase.json` tidak di-commit ke repositori.
