# Kedai-Ku

Aplikasi pemesanan untuk kafe dan warung kecil. Pembeli memilih menu, mengatur varian,
dan memesan untuk diambil pada jam tertentu. Pemilik menerima pesanan dalam satu antrean.

- **Domain:** Local Business Solutions
- **Stack:** Flutter (Android), SQLite lokal, Supabase lewat REST (paket `http`, tanpa SDK)
- **Status:** G2 (Data) selesai

## Fitur saat ini

- Menu dari server, dengan cache lokal yang tetap terbaca saat offline
- Daftar dan masuk; token disimpan di penyimpanan aman sistem
- Pesanan dibuat dan disimpan di perangkat lebih dulu, lalu dikirim ke server;
  pesanan yang dibuat saat offline dikirim otomatis saat jaringan kembali
- Kegagalan dibedakan: tidak ada koneksi, sesi berakhir, ditolak server, server bermasalah
- Pemilik: lihat pesanan masuk dan ubah statusnya, tambah/ubah/hapus menu
- Hak akses dijaga server (Row Level Security), bukan hanya disembunyikan di aplikasi

## Menyiapkan

1. Buat proyek di [supabase.com](https://supabase.com), lalu jalankan `sql/schema.sql`
   di SQL Editor.
2. Di Authentication > Providers > Email, matikan "Confirm email" (untuk pengembangan).
3. Salin `env.example.json` menjadi `env.json`, lalu isi URL dan anon key dari
   Project Settings > API. `env.json` ada di `.gitignore` dan tidak boleh di-commit.
4. `flutter pub get`

## Menjalankan

Gunakan emulator Android atau HP asli. SQLite dan penyimpanan aman tidak berjalan di web.

```
flutter run --dart-define-from-file=env.json
```

## Menjadi pemilik

Daftar di aplikasi, lalu jalankan di SQL Editor (ganti emailnya):

```sql
update public.profiles set role = 'owner'
where id = (select id from auth.users where email = 'email-anda@contoh.com');
```

Keluar lalu masuk lagi; ikon "Kelola kedai" muncul di bar atas.

## Struktur

```
lib/
  main.dart, app_services.dart
  config/      konfigurasi dari env.json
  core/        ApiClient (HTTP), jenis error, penyimpanan token, SQLite, format
  data/        MenuRepository, OrderRepository (server + cache + antrean)
  features/
    auth/      masuk/daftar, status sesi
    menu/      model dan layar menu
    cart/      keranjang
    orders/    pesanan dan status
    owner/     pesanan masuk dan kelola menu
    account/   info akun
sql/schema.sql schema, aturan akses (RLS), data awal
test/          tes logika
docs/sketsa/   foto sketsa layar
```

## Alur data

```
Layar -> Repository -> [ApiClient (REST) | LocalDb (SQLite)]
```

Layar tidak memanggil server atau database langsung. Repository memutuskan apakah data
berasal dari server atau cache lokal.

## Tes

```
flutter test
```