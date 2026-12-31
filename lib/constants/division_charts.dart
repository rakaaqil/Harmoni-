/// Definisi 6 divisi dan 36 jenis laporan/chart pada aplikasi Harmoni RS.
library;

class ChartDefinition {
  final String id;
  final String division;
  final String title;
  final String templateFileName;
  final List<String> defaultSeries;

  const ChartDefinition({
    required this.id,
    required this.division,
    required this.title,
    required this.templateFileName,
    required this.defaultSeries,
  });
}

class DivisionCharts {
  DivisionCharts._();

  static const List<String> divisionOrder = [
    'Apotek',
    'Kebidanan',
    'Pendaftaran',
    'Rawat Inap',
    'Rawat Jalan',
    'UGD',
  ];

  static const List<ChartDefinition> all = [
    // a. Apotek (5 chart)
    ChartDefinition(
      id: 'apotek_pemakaian_obat',
      division: 'Apotek',
      title: 'Pemakaian Obat',
      templateFileName: 'apotek_pemakaian_obat.xlsx',
      defaultSeries: ['Paracetamol', 'Amoxicillin', 'Omeprazole', 'Cetirizine', 'Ringer Laktat'],
    ),
    ChartDefinition(
      id: 'apotek_stok_opname',
      division: 'Apotek',
      title: 'Stok Opname',
      templateFileName: 'apotek_stok_opname.xlsx',
      defaultSeries: ['Obat Generik', 'Obat Paten', 'Alkes Habis Pakai', 'Cairan Infus'],
    ),
    ChartDefinition(
      id: 'apotek_obat_kadaluarsa',
      division: 'Apotek',
      title: 'Obat Kadaluarsa',
      templateFileName: 'apotek_obat_kadaluarsa.xlsx',
      defaultSeries: ['< 3 Bulan', '3-6 Bulan', 'Kadaluarsa'],
    ),
    ChartDefinition(
      id: 'apotek_narkotika_psikotropika',
      division: 'Apotek',
      title: 'Laporan Narkotika Psikotropika',
      templateFileName: 'apotek_narkotika_psikotropika.xlsx',
      defaultSeries: ['Narkotika', 'Psikotropika', 'Prekursor'],
    ),
    ChartDefinition(
      id: 'apotek_sipnap',
      division: 'Apotek',
      title: 'SIPNAP',
      templateFileName: 'apotek_sipnap.xlsx',
      defaultSeries: ['Penerimaan', 'Pengeluaran', 'Stok Akhir'],
    ),

    // b. Kebidanan (8 chart)
    ChartDefinition(
      id: 'kebidanan_identifikasi_pasien',
      division: 'Kebidanan',
      title: 'Identifikasi Pasien',
      templateFileName: 'kebidanan_identifikasi_pasien.xlsx',
      defaultSeries: ['Sesuai Standar', 'Perlu Perbaikan'],
    ),
    ChartDefinition(
      id: 'kebidanan_resiko_jatuh',
      division: 'Kebidanan',
      title: 'Resiko Jatuh',
      templateFileName: 'kebidanan_resiko_jatuh.xlsx',
      defaultSeries: ['Risiko Rendah', 'Risiko Sedang', 'Risiko Tinggi'],
    ),
    ChartDefinition(
      id: 'kebidanan_kepatuhan_visite',
      division: 'Kebidanan',
      title: 'Laporan Kepatuhan Visite Dokter',
      templateFileName: 'kebidanan_kepatuhan_visite_dokter.xlsx',
      defaultSeries: ['Tepat Waktu', 'Terlambat'],
    ),
    ChartDefinition(
      id: 'kebidanan_pbj',
      division: 'Kebidanan',
      title: 'PBJ',
      templateFileName: 'kebidanan_pbj.xlsx',
      defaultSeries: ['Normal', 'SC', 'Vakum'],
    ),
    ChartDefinition(
      id: 'kebidanan_shk',
      division: 'Kebidanan',
      title: 'SHK',
      templateFileName: 'kebidanan_shk.xlsx',
      defaultSeries: ['Skrining Dilakukan', 'Positif', 'Negatif'],
    ),
    ChartDefinition(
      id: 'kebidanan_10_penyakit_usia_jk',
      division: 'Kebidanan',
      title: '10 Terbesar Penyakit Berdasarkan Usia dan Jenis Kelamin',
      templateFileName: 'kebidanan_10_terbesar_penyakit.xlsx',
      defaultSeries: ['Laki-laki', 'Perempuan', 'Total Kasus'],
    ),
    ChartDefinition(
      id: 'kebidanan_penyakit_kanker',
      division: 'Kebidanan',
      title: 'Penyakit Kanker',
      templateFileName: 'kebidanan_penyakit_kanker.xlsx',
      defaultSeries: ['Ca Serviks', 'Ca Mammae', 'Ca Ovarium'],
    ),
    ChartDefinition(
      id: 'kebidanan_ekg',
      division: 'Kebidanan',
      title: 'EKG',
      templateFileName: 'kebidanan_ekg.xlsx',
      defaultSeries: ['Normal', 'Abnormal'],
    ),

    // c. Pendaftaran (5 chart)
    ChartDefinition(
      id: 'pendaftaran_jumlah_kunjungan',
      division: 'Pendaftaran',
      title: 'Jumlah Kunjungan Pasien',
      templateFileName: 'pendaftaran_jumlah_kunjungan_pasien.xlsx',
      defaultSeries: ['Pasien Baru', 'Pasien Lama', 'Total Kunjungan'],
    ),
    ChartDefinition(
      id: 'pendaftaran_kunjungan_poli',
      division: 'Pendaftaran',
      title: 'Kunjungan Pasien Berdasarkan Poli',
      templateFileName: 'pendaftaran_kunjungan_poli.xlsx',
      defaultSeries: ['Poli Umum', 'Poli Anak', 'Poli Penyakit Dalam', 'Poli Kebidanan'],
    ),
    ChartDefinition(
      id: 'pendaftaran_kunjungan_jk',
      division: 'Pendaftaran',
      title: 'Kunjungan Berdasarkan Jenis Kelamin',
      templateFileName: 'pendaftaran_kunjungan_jenis_kelamin.xlsx',
      defaultSeries: ['Laki-laki', 'Perempuan'],
    ),
    ChartDefinition(
      id: 'pendaftaran_kunjungan_usia',
      division: 'Pendaftaran',
      title: 'Kunjungan Pasien Berdasarkan Kelompok Usia',
      templateFileName: 'pendaftaran_kunjungan_kelompok_usia.xlsx',
      defaultSeries: ['0-14 Thn', '15-44 Thn', '45-64 Thn', '>65 Thn'],
    ),
    ChartDefinition(
      id: 'pendaftaran_asal_rujukan',
      division: 'Pendaftaran',
      title: 'Jumlah Pasien Berdasarkan Asal Rujukan',
      templateFileName: 'pendaftaran_asal_rujukan.xlsx',
      defaultSeries: ['Puskesmas', 'Klinik', 'Datang Sendiri', 'RS Lain'],
    ),

    // d. Rawat Inap (9 chart)
    ChartDefinition(
      id: 'ranap_rujukan',
      division: 'Rawat Inap',
      title: 'Rujukan Ruang Rawat Inap',
      templateFileName: 'ranap_rujukan.xlsx',
      defaultSeries: ['Rujuk Keluar', 'Rujuk Masuk'],
    ),
    ChartDefinition(
      id: 'ranap_penyakit_usia_jk',
      division: 'Rawat Inap',
      title: 'Penyakit Terbesar Ruang Rawat Inap Berdasarkan Usia dan Jenis Kelamin',
      templateFileName: 'ranap_penyakit_terbesar_usia_jk.xlsx',
      defaultSeries: ['Laki-laki', 'Perempuan', 'Total'],
    ),
    ChartDefinition(
      id: 'ranap_kunjungan_pasien',
      division: 'Rawat Inap',
      title: 'Kunjungan Pasien Rawat Inap',
      templateFileName: 'ranap_kunjungan_pasien.xlsx',
      defaultSeries: ['Umum', 'Kebidanan', 'Anak'],
    ),
    ChartDefinition(
      id: 'ranap_kematian',
      division: 'Rawat Inap',
      title: 'Kematian Ruang Rawat Inap',
      templateFileName: 'ranap_kematian.xlsx',
      defaultSeries: ['Mati < 48 Jam', 'Mati > 48 Jam'],
    ),
    ChartDefinition(
      id: 'ranap_cara_bayar',
      division: 'Rawat Inap',
      title: 'Cara Bayar',
      templateFileName: 'ranap_cara_bayar.xlsx',
      defaultSeries: ['Umum', 'BPJS/KIS', 'Asuransi Lain'],
    ),
    ChartDefinition(
      id: 'ranap_penyakit',
      division: 'Rawat Inap',
      title: 'Penyakit Rawat Inap',
      templateFileName: 'ranap_penyakit.xlsx',
      defaultSeries: ['Kasus Baru', 'Kasus Lama'],
    ),
    ChartDefinition(
      id: 'ranap_penyakit_sebab_luar',
      division: 'Rawat Inap',
      title: 'Penyakit Rawat Inap Sebab Luar',
      templateFileName: 'ranap_penyakit_sebab_luar.xlsx',
      defaultSeries: ['Kecelakaan', 'Cedera Kerja', 'Lainnya'],
    ),
    ChartDefinition(
      id: 'ranap_pengunjung',
      division: 'Rawat Inap',
      title: 'Pengunjung Rawat Inap',
      templateFileName: 'ranap_pengunjung.xlsx',
      defaultSeries: ['Pengunjung Baru', 'Pengunjung Lama'],
    ),
    ChartDefinition(
      id: 'ranap_sensus_harian',
      division: 'Rawat Inap',
      title: 'Sensus Harian Rawat Inap',
      templateFileName: 'ranap_sensus_harian.xlsx',
      defaultSeries: ['Pasien Masuk', 'Pasien Keluar', 'Hari Perawatan'],
    ),

    // e. Rawat Jalan (3 chart)
    ChartDefinition(
      id: 'rajal_kunjungan_poli',
      division: 'Rawat Jalan',
      title: 'Kunjungan Per Poli',
      templateFileName: 'rajal_kunjungan_per_poli.xlsx',
      defaultSeries: ['Poli Umum', 'Poli Gigi', 'Poli Anak', 'Poli Penyakit Dalam'],
    ),
    ChartDefinition(
      id: 'rajal_10_penyakit',
      division: 'Rawat Jalan',
      title: '10 Besar Penyakit',
      templateFileName: 'rajal_10_besar_penyakit.xlsx',
      defaultSeries: ['Laki-laki', 'Perempuan', 'Total'],
    ),
    ChartDefinition(
      id: 'rajal_rujukan_bpjs',
      division: 'Rawat Jalan',
      title: 'Rujukan BPJS',
      templateFileName: 'rajal_rujukan_bpjs.xlsx',
      defaultSeries: ['PBI', 'Non PBI'],
    ),

    // f. UGD (6 chart)
    ChartDefinition(
      id: 'ugd_jumlah_kunjungan',
      division: 'UGD',
      title: 'Jumlah Kunjungan Pasien UGD',
      templateFileName: 'ugd_jumlah_kunjungan.xlsx',
      defaultSeries: ['Rawat Jalan', 'Rawat Inap', 'Rujuk'],
    ),
    ChartDefinition(
      id: 'ugd_10_penyakit',
      division: 'UGD',
      title: '10 Besar Penyakit Pasien UGD',
      templateFileName: 'ugd_10_besar_penyakit.xlsx',
      defaultSeries: ['Laki-laki', 'Perempuan', 'Total'],
    ),
    ChartDefinition(
      id: 'ugd_triase',
      division: 'UGD',
      title: 'Jumlah Pasien Berdasarkan Tingkat Triase',
      templateFileName: 'ugd_tingkat_triase.xlsx',
      defaultSeries: ['Merah (Resusitasi)', 'Kuning (Urgent)', 'Hijau (Non-Urgent)', 'Hitam'],
    ),
    ChartDefinition(
      id: 'ugd_cara_bayar',
      division: 'UGD',
      title: 'Kunjungan Pasien Berdasarkan Cara Bayar',
      templateFileName: 'ugd_cara_bayar.xlsx',
      defaultSeries: ['Umum', 'JKN/KIS', 'Jasaraharja', 'Jamkesda'],
    ),
    ChartDefinition(
      id: 'ugd_tindak_lanjut',
      division: 'UGD',
      title: 'Laporan Tindak Lanjut Pasien UGD',
      templateFileName: 'ugd_tindak_lanjut.xlsx',
      defaultSeries: ['Pulang', 'Rawat Inap', 'Rujuk'],
    ),
    ChartDefinition(
      id: 'ugd_kematian',
      division: 'UGD',
      title: 'Laporan Kematian Pasien UGD',
      templateFileName: 'ugd_kematian.xlsx',
      defaultSeries: ['DOA', 'Meninggal di UGD'],
    ),
  ];

  static List<ChartDefinition> byDivision(String division) {
    final norm = division.trim().toLowerCase();
    return all.where((c) => c.division.toLowerCase() == norm).toList();
  }

  static ChartDefinition? byId(String id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    return null;
  }

  static ChartDefinition primaryForDivision(String division) {
    final list = byDivision(division);
    if (list.isNotEmpty) return list.first;
    return all.first;
  }
}
