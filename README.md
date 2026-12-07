Battleship

Game Battleship 2D sederhana yang dibuat menggunakan Godot Engine 4.7. Pemain menyusun penempatan kapal sendiri, lalu bertanding melawan komputer. Komputer menempatkan kapal dan memilih serangan secara acak.

## Menjalankan proyek

### Versi Windows yang sudah dibuild

Jalankan `Battleship.exe` dari folder proyek dengan klik dua kali

### Dari Godot Editor

1. Buka Godot Project Manager.
2. Pilih Import, lalu pilih file `project.godot` dari folder proyek ini.
3. Buka proyek dan tekan F6 untuk menjalankan scene yang sedang dibuka, atau F5 untuk menjalankan proyek dari menu utama.

Scene utama proyek adalah `main_menu.tscn`.

## Cara bermain

1. Pilih PLAY pada menu utama.
2. Seret setiap kapal dari daftar ke kotak-kotak di papan pemain.
3. Gunakan tombol di samping kapal untuk memutarnya 90 derajat.
4. Kapal boleh berdampingan, tetapi tidak boleh saling menempati kotak yang sama. Jika penempatan atau rotasi menimpa kapal lain, pilih OVERRIDE untuk memindahkan kapal yang tertimpa kembali ke daftar, atau CANCEL untuk membatalkan.
5. Setelah semua kapal ditempatkan, pilih START BATTLE.
6. Pilih kotak pada papan komputer untuk menyerang. Serangan komputer dilakukan secara acak.
7. Tenggelamkan seluruh kapal lawan untuk menang.

## Mekanisme komputer

- Penempatan kapal: Komputer memilih posisi dan arah kapal secara acak. Jika posisi yang dipilih keluar dari papan atau bertumpang tindih dengan kapal lain, komputer mencoba posisi lain sampai seluruh armadanya berhasil ditempatkan.
- Serangan: Setiap giliran, komputer memilih satu kotak yang belum pernah diserangnya secara acak. Komputer tidak memakai pola atau strategi untuk mencari kapal pemain.

## Kapal

| Kapal | Panjang |
| --- | ---: |
| Carrier | 5 kotak |
| Battleship | 4 kotak |
| Cruiser | 3 kotak |
| Submarine | 3 kotak |
| Destroyer | 2 kotak |

## Aset

Semua aset berada di folder `assets/`:

- `assets/logo.png` - logo pada menu utama.
- `assets/icon.png` - ikon aplikasi dan ikon file Windows hasil export.
- `assets/ships/` - gambar kapal. Gambar kapal dipasang pada properti `ship_textures` di `game.tscn`, dengan urutan Carrier, Battleship, Cruiser, Submarine, Destroyer.
- `assets/audio/` - efek suara yang digunakan game:
  - `button.mp3` untuk tombol menu dan tombol antarmuka.
  - `click.wav` untuk penempatan kapal yang berhasil dan serangan pemain yang mengenai kapal lawan.
  - `invalid.wav` untuk rotasi yang tidak valid dan serangan komputer yang mengenai kapal pemain.
  - `win.wav` dan `lose.wav` untuk hasil permainan.


## Struktur berkas

board_cell.gd : Logika drag dan drop pada board\
game.gd       : Antarmuka, aturan permainan, dan AI komputer\
game.tscn     : Scene permainan dan referensi gambar kapal\
main_menu.gd  : Logika serta antarmuka menu utama\
main_menu.tsc : Scene menu utama\
project.godot : Pengaturan proyek Godot\
ship_token.gd : Logika drag kapal dari daftar


## Kredit

**Tim Mawar 1998**

Anggota: 
 - Razy De Averroes
 - Rayhan Raza Khayr Raashid
 - Zienard Rafif Naryama
 - Daffa Nur Ra'uf

GitHub Repo: https://github.com/nara-yama/Battleship