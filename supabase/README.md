# Supabase Setup

Jalankan isi [schema.sql](schema.sql) di SQL Editor Supabase.

Status setelah schema ini dipasang:
- List komentar aktif.
- Kirim komentar aktif.
- Struktur tabel sudah siap untuk reply, edit, delete, dan like.
- Frontend saat ini masih memakai mode dasar Supabase direct: read + create komentar.

Tabel utama:
- `public.comments`: menyimpan komentar utama dan reply.
- `public.comment_likes`: menyimpan like per sesi.
- `public.comments_threaded`: view ringan untuk konsumsi frontend jika nanti ingin dipakai.

Kolom penting di `comments`:
- `uuid`: id komentar.
- `own`: token privat per komentar untuk edit/delete dari client.
- `parent_uuid`: relasi reply ke komentar induk.
- `presence`: status hadir/tidak hadir.
- `comment`: isi komentar.
- `gif_url`: url GIF jika nanti fitur GIF diaktifkan penuh.
- `like_count`: cache jumlah like.
- `is_admin`: penanda komentar admin.
- `ip`, `user_agent`: metadata opsional.

Jika ingin saya lanjutkan integrasi frontend ke schema penuh ini, langkah berikut yang paling natural:
1. Aktifkan reply berbasis `parent_uuid`.
2. Aktifkan like berbasis tabel `comment_likes`.
3. Aktifkan edit/delete berbasis kolom `own`.
