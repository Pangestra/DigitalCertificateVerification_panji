# Digital Certificate Verification

**Final Project P16 – UAS Teknologi Blockchain**

Sistem verifikasi sertifikat digital berbasis blockchain menggunakan smart contract Solidity dan Remix IDE. Sistem mencatat hash SHA-256 sertifikat untuk membantu mendeteksi perubahan dokumen serta memeriksa status penerbitan dan pencabutan sertifikat.

## Anggota Kelompok

| No. | Nama | NIM |
| --- | --- | --- |
| 1 | Panji Pangestu Saputra | 6623600082 |
| 2 | Mohamad Faris Fadil | 6623600089 |

## Latar Belakang

Sertifikat kegiatan dapat dipalsukan atau diubah tanpa sepengetahuan penerbit. Verifikasi secara manual juga membutuhkan waktu dan konfirmasi kepada pihak penerbit. Proyek ini menyediakan registri hash sertifikat yang dapat diperiksa melalui blockchain.

Blockchain dipilih karena riwayat penerbitan dan pencabutan dapat diaudit melalui transaksi dan event. Database terpusat lebih sederhana dan murah jika seluruh pihak mempercayai satu pengelola. Blockchain membantu mengurangi ketergantungan pada pengelola tunggal dalam jaringan yang benar-benar terdistribusi; pada proyek ini, Remix VM digunakan sebagai simulasi lokal, bukan jaringan produksi.

## Fitur Utama

- Penerbitan sertifikat berdasarkan hash SHA-256.
- Verifikasi status sertifikat: `VALID`, `DICABUT`, atau `TIDAK TERDAFTAR`.
- Pencabutan sertifikat tanpa menghapus riwayat penerbitan (soft delete).
- Pengelolaan hak akses penerbit oleh owner.
- Pencegahan pendaftaran hash duplikat dan hash kosong.
- Riwayat aktivitas melalui event blockchain.
- Rekap jumlah sertifikat diterbitkan, dicabut, dan valid.

## Teknologi

| Komponen | Teknologi |
| --- | --- |
| Smart contract | Solidity 0.8.24 |
| IDE dan antarmuka pengujian | Remix IDE |
| Blockchain | Remix VM (Ethereum lokal) |
| Hash dokumen | SHA-256 |
| Repositori | GitHub |

## Arsitektur Sistem

```mermaid
flowchart LR
    A[Dokumen asli off-chain] --> B[Hash SHA-256 lokal]
    B --> C[Remix IDE]
    C --> D[Remix VM / Ethereum lokal]
    D --> E[DigitalCertificateVerification]
    E --> F[Mapping sertifikat dan event]
    E --> G[Status verifikasi]
    G --> C
```

Dokumen asli tetap berada di luar blockchain. Smart contract menyimpan hash, alamat penerbit, waktu penerbitan, waktu pencabutan, dan status pencabutan. Remix IDE berfungsi sebagai antarmuka demonstrasi smart contract; belum ada aplikasi web/CLI terpisah.

## Aktor dan Hak Akses

| Aktor | Hak akses |
| --- | --- |
| Owner | Mengatur penerbit, menerbitkan dan mencabut sertifikat, serta memverifikasi |
| Issuer | Menerbitkan sertifikat dan mencabut sertifikat yang diterbitkannya selama masih berwenang |
| Pemegang sertifikat | Menyimpan dokumen asli dan memeriksa status |
| Verifikator | Memeriksa status sertifikat tanpa hak mengubah data |

## Struktur Smart Contract

Berkas utama: `DigitalCertificateVerification.sol`.

| Fungsi | Keterangan |
| --- | --- |
| `setIssuer(address,bool)` | Menambah atau mencabut kewenangan penerbit (owner) |
| `issue(bytes32)` | Mendaftarkan hash sertifikat (issuer) |
| `revoke(bytes32)` | Mencabut sertifikat (owner atau penerbit asli yang masih berwenang) |
| `verifyByHash(bytes32)` | Membaca status, alamat penerbit, dan timestamp |
| `verifyStatus(bytes32)` | Membaca status dalam bentuk teks |
| `totalValid()` | Menghitung jumlah sertifikat yang masih valid |

Getter otomatis: `owner()`, `issuers(address)`, `totalIssued()`, dan `totalRevoked()`.

Model data menggunakan `struct Certificate`, `mapping(address => bool) issuers`, dan `mapping(bytes32 => Certificate) certificates`. Event yang tersedia: `IssuerUpdated`, `CertificateIssued`, dan `CertificateRevoked`.

## Cara Menjalankan di Remix IDE

1. Buka [Remix IDE](https://remix.ethereum.org/).
2. Unggah berkas `DigitalCertificateVerification.sol` melalui File Explorer.
3. Buka Solidity Compiler dan pilih versi **0.8.24**.
4. Klik **Compile DigitalCertificateVerification.sol**.
5. Buka Deploy & Run Transactions dan pilih environment **Remix VM**.
6. Pilih kontrak `DigitalCertificateVerification`, kemudian klik **Deploy**.
7. Buka bagian Deployed Contracts. Akun deploy otomatis menjadi owner dan issuer.
8. Jalankan fungsi yang tersedia untuk menguji penerbitan, verifikasi, pencabutan, dan hak akses.

### Membuat Hash Sertifikat

Gunakan dokumen dummy, misalnya `sertifikat.pdf`. Pada Windows PowerShell:

```powershell
'0x' + (Get-FileHash -LiteralPath '.\sertifikat.pdf' -Algorithm SHA256).Hash.ToLower()
```

Salin hasil berupa `0x` diikuti 64 digit heksadesimal ke parameter `bytes32` di Remix. Hash dibuat di luar smart contract; kontrak tidak menerima berkas PDF secara langsung.

### Demonstrasi

1. Panggil `verifyStatus` dengan hash dokumen yang belum terdaftar: target `TIDAK TERDAFTAR`.
2. Dari akun owner, panggil `issue` menggunakan hash tersebut dan konfirmasi transaksi.
3. Panggil `verifyStatus` kembali: target `VALID`.
4. Ubah isi dokumen dummy, hitung hash baru, dan verifikasi: target `TIDAK TERDAFTAR`.
5. Panggil `revoke` dengan hash asli dari akun owner.
6. Verifikasi hash asli kembali: target `DICABUT`.
7. Uji akun lain yang tidak berwenang dengan memanggil `issue`: transaksi seharusnya ditolak.

Nilai enum yang dikembalikan `verifyByHash`: `0` = tidak terdaftar, `1` = valid, `2` = dicabut. Fungsi baca (`view`) tidak membutuhkan transaksi on-chain ketika dipanggil sebagai `eth_call`.

## Rencana Pengujian

Tabel berikut berisi skenario dan hasil yang diharapkan, bukan hasil pengujian aktual. Gunakan deployment baru atau kondisi awal yang sesuai untuk tiap skenario. H adalah hash nonnol yang belum terdaftar, Z adalah hash nol (`bytes32(0)`), dan B adalah akun selain owner.

| No. | Skenario | Hasil yang diharapkan |
| --- | --- | --- |
| 1 | Verifikasi H sebelum didaftarkan | `TIDAK TERDAFTAR` |
| 2 | Owner menerbitkan H | Berhasil, event `CertificateIssued` |
| 3 | Verifikasi H setelah diterbitkan | `VALID` |
| 4 | Owner menerbitkan H lagi | Revert `AlreadyRegistered` |
| 5 | Owner menerbitkan Z | Revert `InvalidHash` |
| 6 | B yang bukan issuer menerbitkan hash baru | Revert `NotAuthorizedIssuer` |
| 7 | B mencoba mengubah role issuer | Revert `NotOwner` |
| 8 | Owner memberikan role issuer kepada B | Berhasil, event `IssuerUpdated` |
| 9 | B yang telah berwenang menerbitkan hash baru | Berhasil |
| 10 | B mencoba mencabut sertifikat milik owner | Revert `NotAllowedToRevoke` |
| 11 | Owner mencabut H yang valid | Berhasil, event `CertificateRevoked` |
| 12 | Verifikasi H yang sudah dicabut | `DICABUT` |
| 13 | Owner mencabut H yang sudah dicabut | Revert `AlreadyRevoked` |
| 14 | Owner mengatur issuer ke alamat nol | Revert `InvalidAddress` |
| 15 | Owner mencabut hak issuer B, lalu B mencoba menerbitkan hash baru | Revert `NotAuthorizedIssuer` |

Bukti pengujian, receipt transaksi, gas used, alamat deployment, ABI, serta hasil test aktual perlu dicatat setelah pengujian dilakukan. Pengujian otomatis dan mutation testing belum disediakan.

## Analisis Keamanan

| Risiko | Mitigasi | Keterbatasan |
| --- | --- | --- |
| Penerbit tidak berwenang | Modifier `onlyIssuer` dan `onlyOwner` | Keamanan bergantung pada pengelolaan akun owner |
| Hash duplikat atau kosong | Validasi hash dan penolakan duplikasi | Hash tidak membuktikan isi dokumen benar secara faktual |
| Pencabutan ilegal | Pemeriksaan owner atau penerbit asli yang masih berwenang | Owner memiliki hak pencabutan yang luas |
| Perubahan dokumen | Pemeriksaan ulang hash SHA-256 | Perubahan format/metadata file juga mengubah hash |
| Kebocoran data dan kunci | Dokumen asli off-chain, akun latihan saja | Hash dan metadata on-chain dapat terlihat publik |

Tidak menggunakan aset kripto nyata, private key pribadi, atau seed phrase pribadi. Kontrak tidak menerima pembayaran atau melakukan transfer dana. Proyek edukasi ini belum melalui audit keamanan profesional.

## Struktur Repositori

Struktur yang disarankan untuk unggahan awal:

```text
digital-certificate-verification/
├── contracts/
│   └── DigitalCertificateVerification.sol
├── README.md
└── .gitignore
```

Untuk pengumpulan P16 lengkap, tambahkan `tests/`, `app/` atau `notebooks/`, `docs/`, `scripts/`, berkas deployment (alamat, ABI, jaringan, chainId), laporan teknis dan bukti pengujian sesuai panduan dosen.

## Status Proyek

Source smart contract tersedia. Kompilasi, deployment, hasil pengujian aktual, aplikasi terintegrasi terpisah, laporan teknis, dan publikasi GitHub masih perlu diselesaikan/diverifikasi. Proyek ini tidak mengklaim telah memenuhi seluruh komponen P16 sebelum bukti tersebut tersedia.

## Referensi dan Atribusi

- Panduan Praktikum Pasca-UTS Teknologi Blockchain (P9–P16), @hapsa, 4 November 2026, khususnya Bagian 5–7.
- [Dokumentasi Solidity 0.8.24](https://docs.soliditylang.org/en/v0.8.24/).
- [Remix IDE](https://remix.ethereum.org/).
- Source smart contract disusun dengan bantuan ChatGPT sebagai bahan pembelajaran; anggota kelompok perlu memahami, memeriksa, menguji, dan mendokumentasikan kontribusinya sendiri.

Lisensi source smart contract: MIT (sesuai SPDX pada berkas Solidity).
