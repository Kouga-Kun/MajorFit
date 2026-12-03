<?php

namespace App\Services;

use App\Models\Major;
use App\Models\StudyProgram;
use App\Models\University;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class PddiktiCsvImportService
{
    private const LLDIKTI_MAP = [
        '1' => ['region' => 'LLDIKTI Wilayah I', 'province' => 'Sumatera Utara', 'city' => 'Medan'],
        '2' => ['region' => 'LLDIKTI Wilayah II', 'province' => 'Sumatera Selatan', 'city' => 'Palembang'],
        '3' => ['region' => 'LLDIKTI Wilayah III', 'province' => 'DKI Jakarta', 'city' => 'Jakarta'],
        '4' => ['region' => 'LLDIKTI Wilayah IV', 'province' => 'Jawa Barat', 'city' => 'Bandung'],
        '5' => ['region' => 'LLDIKTI Wilayah V', 'province' => 'DI Yogyakarta', 'city' => 'Yogyakarta'],
        '6' => ['region' => 'LLDIKTI Wilayah VI', 'province' => 'Jawa Tengah', 'city' => 'Semarang'],
        '7' => ['region' => 'LLDIKTI Wilayah VII', 'province' => 'Jawa Timur', 'city' => 'Surabaya'],
        '8' => ['region' => 'LLDIKTI Wilayah VIII', 'province' => 'Bali', 'city' => 'Denpasar'],
        '9' => ['region' => 'LLDIKTI Wilayah IX', 'province' => 'Sulawesi Selatan', 'city' => 'Makassar'],
        '10' => ['region' => 'LLDIKTI Wilayah X', 'province' => 'Sumatera Barat', 'city' => 'Padang'],
        '11' => ['region' => 'LLDIKTI Wilayah XI', 'province' => 'Kalimantan Selatan', 'city' => 'Banjarmasin'],
        '12' => ['region' => 'LLDIKTI Wilayah XII', 'province' => 'Maluku', 'city' => 'Ambon'],
        '13' => ['region' => 'LLDIKTI Wilayah XIII', 'province' => 'Aceh', 'city' => 'Banda Aceh'],
        '14' => ['region' => 'LLDIKTI Wilayah XIV', 'province' => 'Papua', 'city' => 'Jayapura'],
        '15' => ['region' => 'LLDIKTI Wilayah XV', 'province' => 'Nusa Tenggara Timur', 'city' => 'Kupang'],
        '16' => ['region' => 'LLDIKTI Wilayah XVI', 'province' => 'Gorontalo', 'city' => 'Gorontalo'],
    ];

    private const CITY_PROVINCE_MAP = [
        'BANDA ACEH' => ['Banda Aceh', 'Aceh'],
        'LHOKSEUMAWE' => ['Lhokseumawe', 'Aceh'],
        'ACEH' => ['Banda Aceh', 'Aceh'],
        'MEDAN' => ['Medan', 'Sumatera Utara'],
        'PEMATANGSIANTAR' => ['Pematangsiantar', 'Sumatera Utara'],
        'PADANGSIDIMPUAN' => ['Padangsidimpuan', 'Sumatera Utara'],
        'DELI SERDANG' => ['Deli Serdang', 'Sumatera Utara'],
        'SUMATERA UTARA' => ['Medan', 'Sumatera Utara'],
        'PADANG' => ['Padang', 'Sumatera Barat'],
        'BUKITTINGGI' => ['Bukittinggi', 'Sumatera Barat'],
        'BOEKITTINGGI' => ['Bukittinggi', 'Sumatera Barat'],
        'PAYAKUMBUH' => ['Payakumbuh', 'Sumatera Barat'],
        'BATUSANGKAR' => ['Batusangkar', 'Sumatera Barat'],
        'PEKANBARU' => ['Pekanbaru', 'Riau'],
        'RIAU' => ['Pekanbaru', 'Riau'],
        'BATAM' => ['Batam', 'Kepulauan Riau'],
        'TANJUNGPINANG' => ['Tanjungpinang', 'Kepulauan Riau'],
        'JAMBI' => ['Jambi', 'Jambi'],
        'PALEMBANG' => ['Palembang', 'Sumatera Selatan'],
        'BENGKULU' => ['Bengkulu', 'Bengkulu'],
        'BANDAR LAMPUNG' => ['Bandar Lampung', 'Lampung'],
        'LAMPUNG' => ['Bandar Lampung', 'Lampung'],
        'METRO' => ['Metro', 'Lampung'],
        'BANGKA BELITUNG' => ['Pangkalpinang', 'Kepulauan Bangka Belitung'],
        'JAKARTA' => ['Jakarta', 'DKI Jakarta'],
        'BOGOR' => ['Bogor', 'Jawa Barat'],
        'DEPOK' => ['Depok', 'Jawa Barat'],
        'BEKASI' => ['Bekasi', 'Jawa Barat'],
        'BANDUNG' => ['Bandung', 'Jawa Barat'],
        'CIMAHI' => ['Cimahi', 'Jawa Barat'],
        'CIREBON' => ['Cirebon', 'Jawa Barat'],
        'TASIKMALAYA' => ['Tasikmalaya', 'Jawa Barat'],
        'GARUT' => ['Garut', 'Jawa Barat'],
        'SUKABUMI' => ['Sukabumi', 'Jawa Barat'],
        'KARAWANG' => ['Karawang', 'Jawa Barat'],
        'SUMEDANG' => ['Sumedang', 'Jawa Barat'],
        'INDRAMAYU' => ['Indramayu', 'Jawa Barat'],
        'SUBANG' => ['Subang', 'Jawa Barat'],
        'PURWAKARTA' => ['Purwakarta', 'Jawa Barat'],
        'TANGERANG' => ['Tangerang', 'Banten'],
        'SERANG' => ['Serang', 'Banten'],
        'CILEGON' => ['Cilegon', 'Banten'],
        'BANTEN' => ['Serang', 'Banten'],
        'YOGYAKARTA' => ['Yogyakarta', 'DI Yogyakarta'],
        'SLEMAN' => ['Sleman', 'DI Yogyakarta'],
        'BANTUL' => ['Bantul', 'DI Yogyakarta'],
        'SEMARANG' => ['Semarang', 'Jawa Tengah'],
        'SURAKARTA' => ['Surakarta', 'Jawa Tengah'],
        'SOLO' => ['Surakarta', 'Jawa Tengah'],
        'PURWOKERTO' => ['Purwokerto', 'Jawa Tengah'],
        'MAGELANG' => ['Magelang', 'Jawa Tengah'],
        'PEKALONGAN' => ['Pekalongan', 'Jawa Tengah'],
        'TEGAL' => ['Tegal', 'Jawa Tengah'],
        'SALATIGA' => ['Salatiga', 'Jawa Tengah'],
        'KUDUS' => ['Kudus', 'Jawa Tengah'],
        'KLATEN' => ['Klaten', 'Jawa Tengah'],
        'CILACAP' => ['Cilacap', 'Jawa Tengah'],
        'KEBUMEN' => ['Kebumen', 'Jawa Tengah'],
        'BREBES' => ['Brebes', 'Jawa Tengah'],
        'PATI' => ['Pati', 'Jawa Tengah'],
        'SURABAYA' => ['Surabaya', 'Jawa Timur'],
        'MALANG' => ['Malang', 'Jawa Timur'],
        'JEMBER' => ['Jember', 'Jawa Timur'],
        'KEDIRI' => ['Kediri', 'Jawa Timur'],
        'MADIUN' => ['Madiun', 'Jawa Timur'],
        'GRESIK' => ['Gresik', 'Jawa Timur'],
        'SIDOARJO' => ['Sidoarjo', 'Jawa Timur'],
        'MOJOKERTO' => ['Mojokerto', 'Jawa Timur'],
        'BLITAR' => ['Blitar', 'Jawa Timur'],
        'PONOROGO' => ['Ponorogo', 'Jawa Timur'],
        'TULUNGAGUNG' => ['Tulungagung', 'Jawa Timur'],
        'BANYUWANGI' => ['Banyuwangi', 'Jawa Timur'],
        'LAMONGAN' => ['Lamongan', 'Jawa Timur'],
        'JOMBANG' => ['Jombang', 'Jawa Timur'],
        'PASURUAN' => ['Pasuruan', 'Jawa Timur'],
        'PROBOLINGGO' => ['Probolinggo', 'Jawa Timur'],
        'PAMEKASAN' => ['Pamekasan', 'Jawa Timur'],
        'BANGKALAN' => ['Bangkalan', 'Jawa Timur'],
        'MADURA' => ['Bangkalan', 'Jawa Timur'],
        'DENPASAR' => ['Denpasar', 'Bali'],
        'SINGARAJA' => ['Singaraja', 'Bali'],
        'BALI' => ['Denpasar', 'Bali'],
        'MATARAM' => ['Mataram', 'Nusa Tenggara Barat'],
        'BIMA' => ['Bima', 'Nusa Tenggara Barat'],
        'LOMBOK' => ['Mataram', 'Nusa Tenggara Barat'],
        'SUMBAWA' => ['Sumbawa', 'Nusa Tenggara Barat'],
        'KUPANG' => ['Kupang', 'Nusa Tenggara Timur'],
        'FLORES' => ['Ende', 'Nusa Tenggara Timur'],
        'TIMOR' => ['Kefamenanu', 'Nusa Tenggara Timur'],
        'PONTIANAK' => ['Pontianak', 'Kalimantan Barat'],
        'SINGKAWANG' => ['Singkawang', 'Kalimantan Barat'],
        'PALANGKA RAYA' => ['Palangka Raya', 'Kalimantan Tengah'],
        'PALANGKARAYA' => ['Palangka Raya', 'Kalimantan Tengah'],
        'BANJARMASIN' => ['Banjarmasin', 'Kalimantan Selatan'],
        'BANJARBARU' => ['Banjarbaru', 'Kalimantan Selatan'],
        'SAMARINDA' => ['Samarinda', 'Kalimantan Timur'],
        'BALIKPAPAN' => ['Balikpapan', 'Kalimantan Timur'],
        'TARAKAN' => ['Tarakan', 'Kalimantan Utara'],
        'MAKASSAR' => ['Makassar', 'Sulawesi Selatan'],
        'PAREPARE' => ['Parepare', 'Sulawesi Selatan'],
        'PALOPO' => ['Palopo', 'Sulawesi Selatan'],
        'BONE' => ['Watampone', 'Sulawesi Selatan'],
        'MANADO' => ['Manado', 'Sulawesi Utara'],
        'TOMOHON' => ['Tomohon', 'Sulawesi Utara'],
        'PALU' => ['Palu', 'Sulawesi Tengah'],
        'KENDARI' => ['Kendari', 'Sulawesi Tenggara'],
        'BAUBAU' => ['Baubau', 'Sulawesi Tenggara'],
        'GORONTALO' => ['Gorontalo', 'Gorontalo'],
        'MAMUJU' => ['Mamuju', 'Sulawesi Barat'],
        'AMBON' => ['Ambon', 'Maluku'],
        'TERNATE' => ['Ternate', 'Maluku Utara'],
        'JAYAPURA' => ['Jayapura', 'Papua'],
        'MERAUKE' => ['Merauke', 'Papua Selatan'],
        'SORONG' => ['Sorong', 'Papua Barat Daya'],
        'MANOKWARI' => ['Manokwari', 'Papua Barat'],
        'PAPUA' => ['Jayapura', 'Papua'],
    ];

    private const KNOWN_PTN_KEYWORDS = [
        'UNIVERSITAS INDONESIA',
        'INSTITUT TEKNOLOGI BANDUNG',
        'UNIVERSITAS GADJAH MADA',
        'INSTITUT TEKNOLOGI SEPULUH NOPEMBER',
        'INSTITUT PERTANIAN BOGOR',
        'UNIVERSITAS PADJADJARAN',
        'UNIVERSITAS DIPONEGORO',
        'UNIVERSITAS AIRLANGGA',
        'UNIVERSITAS BRAWIJAYA',
        'UNIVERSITAS HASANUDDIN',
        'UNIVERSITAS SUMATERA UTARA',
        'UNIVERSITAS ANDALAS',
        'UNIVERSITAS SRIWIJAYA',
        'UNIVERSITAS SEBELAS MARET',
        'UNIVERSITAS PENDIDIKAN INDONESIA',
        'UNIVERSITAS PENDIDIKAN GANESHA',
        'UNIVERSITAS NEGERI ',
        'UNIVERSITAS UDAYANA',
        'UNIVERSITAS SYIAH KUALA',
        'UNIVERSITAS LAMBUNG MANGKURAT',
        'UNIVERSITAS MULAWARMAN',
        'UNIVERSITAS TANJUNGPURA',
        'UNIVERSITAS SAM RATULANGI',
        'UNIVERSITAS PATTIMURA',
        'UNIVERSITAS CENDERAWASIH',
        'UNIVERSITAS MATARAM',
        'UNIVERSITAS NUSA CENDANA',
        'UNIVERSITAS JENDERAL SOEDIRMAN',
        'UNIVERSITAS LAMPUNG',
        'UNIVERSITAS RIAU',
        'UNIVERSITAS JAMBI',
        'UNIVERSITAS BENGKULU',
        'UNIVERSITAS BANGKA BELITUNG',
        'UNIVERSITAS SULTAN AGENG TIRTAYASA',
        'UNIVERSITAS SINGAPERBANGSA KARAWANG',
        'UNIVERSITAS SILIWANGI',
        'UNIVERSITAS TRUNOJOYO',
        'UNIVERSITAS JEMBER',
        'UNIVERSITAS HALU OLEO',
        'UNIVERSITAS TADULAKO',
        'UNIVERSITAS KHAIRUN',
        'UNIVERSITAS BORNEO TARAKAN',
        'UNIVERSITAS PALANGKA RAYA',
        'UNIVERSITAS PAPUA',
        'UNIVERSITAS MUSAMUS',
        'UNIVERSITAS TIMOR',
        'UNIVERSITAS TEUKU UMAR',
        'UNIVERSITAS SAMUDRA',
        'UNIVERSITAS MALIKUSSALEH',
        'UNIVERSITAS SULAWESI BARAT',
        'UNIVERSITAS SEMBILANBELAS NOVEMBER',
        'UNIVERSITAS TERBUKA',
        'UNIVERSITAS PEMBANGUNAN NASIONAL VETERAN',
        'UPN VETERAN',
        'INSTITUT TEKNOLOGI SUMATERA',
        'INSTITUT TEKNOLOGI KALIMANTAN',
        'INSTITUT SENI INDONESIA',
        'INSTITUT SENI BUDAYA INDONESIA',
        'UNIVERSITAS ISLAM NEGERI',
        'UIN ',
        'INSTITUT AGAMA ISLAM NEGERI',
        'IAIN ',
        'SEKOLAH TINGGI AGAMA ISLAM NEGERI',
        'STAIN ',
        'INSTITUT AGAMA KRISTEN NEGERI',
        'INSTITUT HINDU DHARMA NEGERI',
        'POLITEKNIK NEGERI ',
    ];

    private const PTK_KEYWORDS = [
        'AKADEMI ANGKATAN',
        'AKADEMI MILITER',
        'AKADEMI KEPOLISIAN',
        'POLITEKNIK KEUANGAN NEGARA STAN',
        'POLITEKNIK STATISTIKA STIS',
        'INSTITUT PEMERINTAHAN DALAM NEGERI',
        'SEKOLAH TINGGI INTELIJEN NEGARA',
        'POLITEKNIK SIBER DAN SANDI NEGARA',
        'POLITEKNIK ILMU PEMASYARAKATAN',
        'POLITEKNIK IMIGRASI',
        'SEKOLAH TINGGI METEOROLOGI',
        'SEKOLAH TINGGI PERTANAHAN',
        'POLITEKNIK KESEHATAN KEMENKES',
        'POLTEKKES KEMENKES',
        'POLITEKNIK TRANSPORTASI',
        'POLITEKNIK PELAYARAN',
        'POLITEKNIK PENERBANGAN',
        'POLITEKNIK PERKERETAAPIAN',
        'SEKOLAH TINGGI ILMU PELAYARAN',
        'UNIVERSITAS PERTAHANAN',
    ];

    private const ACRONYMS = [
        'UI', 'ITB', 'UGM', 'ITS', 'IPB', 'UNPAD', 'UPI', 'UNDIP', 'UNAIR', 'UB', 'UNS', 'USU', 'UNHAS',
        'UNAND', 'UNSRI', 'UNY', 'UNNES', 'UNESA', 'UIN', 'IAIN', 'STAIN', 'IAKN', 'STAKN', 'STABN',
        'STIKES', 'STIE', 'STMIK', 'STIKOM', 'STKIP', 'STAI', 'STIH', 'STIS', 'STIP', 'STIT', 'STIA',
        'STBA', 'STPN', 'STPP', 'STTD', 'STTN', 'STTM', 'STT', 'ITK', 'ITERA', 'ISI', 'ISBI', 'IKIP',
        'UPN', 'PGRI', 'YAI', 'YKPN', 'LP3I', 'BSI', 'BINUS', 'AAU', 'AAL', 'AKMIL', 'AKPOL', 'STAN',
        'STIN', 'IPDN', 'K3', 'PAUD', 'PGSD', 'PGMI', 'PIAUD', 'BK', 'DKV', 'TI', 'SI', 'PT', 'RI',
        'DKI', 'DIY', 'NTB', 'NTT', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X',
        'IT', 'AI', 'TI', 'TKJ', 'RPL', 'MIPA', 'IPS', 'IPA', 'SD', 'SMP', 'SMA', 'SMK', 'MI', 'MTS',
        'BUMN', 'BRI', 'BCA', 'PLN', 'TELKOM', 'AKTAN', 'YPK', 'AMIK', 'AKBID', 'AKPER', 'AKFAR',
    ];

    private const LOWER_WORDS = ['dan', 'di', 'ke', 'dari', 'yang', 'untuk', 'pada', 'atau', 'serta'];

    private const KNOWN_CAMPUS_METADATA = [
        'universitas sebelas maret' => ['Surakarta', 'Jawa Tengah', 'https://uns.ac.id', 'UNS', 'PTN'],
        'universitas brawijaya' => ['Malang', 'Jawa Timur', 'https://ub.ac.id', 'UB', 'PTN'],
        'universitas hasanuddin' => ['Makassar', 'Sulawesi Selatan', 'https://unhas.ac.id', 'UNHAS', 'PTN'],
        'institut pertanian bogor' => ['Bogor', 'Jawa Barat', 'https://ipb.ac.id', 'IPB', 'PTN'],
        'universitas diponegoro' => ['Semarang', 'Jawa Tengah', 'https://undip.ac.id', 'UNDIP', 'PTN'],
        'universitas sumatera utara' => ['Medan', 'Sumatera Utara', 'https://usu.ac.id', 'USU', 'PTN'],
        'universitas airlangga' => ['Surabaya', 'Jawa Timur', 'https://unair.ac.id', 'UNAIR', 'PTN'],
        'universitas andalas' => ['Padang', 'Sumatera Barat', 'https://unand.ac.id', 'UNAND', 'PTN'],
        'universitas sriwijaya' => ['Palembang', 'Sumatera Selatan', 'https://unsri.ac.id', 'UNSRI', 'PTN'],
        'universitas udayana' => ['Badung', 'Bali', 'https://unud.ac.id', 'UNUD', 'PTN'],
        'universitas syiah kuala' => ['Banda Aceh', 'Aceh', 'https://usk.ac.id', 'USK', 'PTN'],
        'universitas jenderal soedirman' => ['Purwokerto', 'Jawa Tengah', 'https://unsoed.ac.id', 'UNSOED', 'PTN'],
        'universitas lambung mangkurat' => ['Banjarmasin', 'Kalimantan Selatan', 'https://ulm.ac.id', 'ULM', 'PTN'],
        'universitas mulawarman' => ['Samarinda', 'Kalimantan Timur', 'https://unmul.ac.id', 'UNMUL', 'PTN'],
        'universitas tanjungpura' => ['Pontianak', 'Kalimantan Barat', 'https://untan.ac.id', 'UNTAN', 'PTN'],
        'universitas sam ratulangi' => ['Manado', 'Sulawesi Utara', 'https://unsrat.ac.id', 'UNSRAT', 'PTN'],
        'universitas pattimura' => ['Ambon', 'Maluku', 'https://unpatti.ac.id', 'UNPATTI', 'PTN'],
        'universitas cenderawasih' => ['Jayapura', 'Papua', 'https://uncen.ac.id', 'UNCEN', 'PTN'],
        'universitas halu oleo' => ['Kendari', 'Sulawesi Tenggara', 'https://uho.ac.id', 'UHO', 'PTN'],
        'universitas tadulako' => ['Palu', 'Sulawesi Tengah', 'https://untad.ac.id', 'UNTAD', 'PTN'],
        'universitas nusa cendana' => ['Kupang', 'Nusa Tenggara Timur', 'https://undana.ac.id', 'UNDANA', 'PTN'],
        'universitas sultan ageng tirtayasa' => ['Serang', 'Banten', 'https://untirta.ac.id', 'UNTIRTA', 'PTN'],
        'universitas siliwangi' => ['Tasikmalaya', 'Jawa Barat', 'https://unsil.ac.id', 'UNSIL', 'PTN'],
        'universitas trunojoyo' => ['Bangkalan', 'Jawa Timur', 'https://trunojoyo.ac.id', 'UTM', 'PTN'],
        'universitas malikussaleh' => ['Lhokseumawe', 'Aceh', 'https://unimal.ac.id', 'UNIMAL', 'PTN'],
        'universitas terbuka' => ['Tangerang Selatan', 'Banten', 'https://www.ut.ac.id', 'UT', 'PTN'],
        'universitas negeri yogyakarta' => ['Sleman', 'DI Yogyakarta', 'https://www.uny.ac.id', 'UNY', 'PTN'],
        'universitas negeri semarang' => ['Semarang', 'Jawa Tengah', 'https://unnes.ac.id', 'UNNES', 'PTN'],
        'universitas negeri malang' => ['Malang', 'Jawa Timur', 'https://um.ac.id', 'UM', 'PTN'],
        'universitas negeri surabaya' => ['Surabaya', 'Jawa Timur', 'https://www.unesa.ac.id', 'UNESA', 'PTN'],
        'universitas negeri jakarta' => ['Jakarta Timur', 'DKI Jakarta', 'https://www.unj.ac.id', 'UNJ', 'PTN'],
        'universitas negeri padang' => ['Padang', 'Sumatera Barat', 'https://unp.ac.id', 'UNP', 'PTN'],
        'universitas negeri medan' => ['Medan', 'Sumatera Utara', 'https://www.unimed.ac.id', 'UNIMED', 'PTN'],
        'universitas negeri makassar' => ['Makassar', 'Sulawesi Selatan', 'https://unm.ac.id', 'UNM', 'PTN'],
        'universitas pendidikan ganesha' => ['Singaraja', 'Bali', 'https://undiksha.ac.id', 'UNDIKSHA', 'PTN'],
        'universitas jember' => ['Jember', 'Jawa Timur', 'https://unej.ac.id', 'UNEJ', 'PTN'],
        'universitas lampung' => ['Bandar Lampung', 'Lampung', 'https://www.unila.ac.id', 'UNILA', 'PTN'],
        'universitas riau' => ['Pekanbaru', 'Riau', 'https://unri.ac.id', 'UNRI', 'PTN'],
        'universitas jambi' => ['Jambi', 'Jambi', 'https://www.unja.ac.id', 'UNJA', 'PTN'],
        'universitas bengkulu' => ['Bengkulu', 'Bengkulu', 'https://www.unib.ac.id', 'UNIB', 'PTN'],
        'universitas mataram' => ['Mataram', 'Nusa Tenggara Barat', 'https://unram.ac.id', 'UNRAM', 'PTN'],
        'universitas palangka raya' => ['Palangka Raya', 'Kalimantan Tengah', 'https://www.upr.ac.id', 'UPR', 'PTN'],
        'universitas bangka belitung' => ['Bangka', 'Kepulauan Bangka Belitung', 'https://www.ubb.ac.id', 'UBB', 'PTN'],
        'universitas singaperbangsa karawang' => ['Karawang', 'Jawa Barat', 'https://unsika.ac.id', 'UNSIKA', 'PTN'],
        'universitas borneo tarakan' => ['Tarakan', 'Kalimantan Utara', 'https://ubt.ac.id', 'UBT', 'PTN'],
        'universitas khairun' => ['Ternate', 'Maluku Utara', 'https://unkhair.ac.id', 'UNKHAIR', 'PTN'],
        'institut teknologi sumatera' => ['Lampung Selatan', 'Lampung', 'https://www.itera.ac.id', 'ITERA', 'PTN'],
        'institut teknologi kalimantan' => ['Balikpapan', 'Kalimantan Timur', 'https://itk.ac.id', 'ITK', 'PTN'],
        'universitas pembangunan nasional veteran jakarta' => ['Jakarta Selatan', 'DKI Jakarta', 'https://www.upnvj.ac.id', 'UPNVJ', 'PTN'],
        'universitas pembangunan nasional veteran yogyakarta' => ['Sleman', 'DI Yogyakarta', 'https://www.upnyk.ac.id', 'UPNVY', 'PTN'],
        'universitas pembangunan nasional veteran jawa timur' => ['Surabaya', 'Jawa Timur', 'https://www.upnjatim.ac.id', 'UPNVJT', 'PTN'],
        'universitas islam indonesia' => ['Sleman', 'DI Yogyakarta', 'https://www.uii.ac.id', 'UII', 'PTS'],
        'universitas muhammadiyah yogyakarta' => ['Bantul', 'DI Yogyakarta', 'https://www.umy.ac.id', 'UMY', 'PTS'],
        'universitas muhammadiyah malang' => ['Malang', 'Jawa Timur', 'https://www.umm.ac.id', 'UMM', 'PTS'],
        'universitas muhammadiyah surakarta' => ['Sukoharjo', 'Jawa Tengah', 'https://www.ums.ac.id', 'UMS', 'PTS'],
        'universitas ahmad dahlan' => ['Yogyakarta', 'DI Yogyakarta', 'https://uad.ac.id', 'UAD', 'PTS'],
        'universitas trisakti' => ['Jakarta Barat', 'DKI Jakarta', 'https://www.trisakti.ac.id', 'USAKTI', 'PTS'],
        'universitas gunadarma' => ['Depok', 'Jawa Barat', 'https://www.gunadarma.ac.id', 'UG', 'PTS'],
        'universitas tarumanagara' => ['Jakarta Barat', 'DKI Jakarta', 'https://untar.ac.id', 'UNTAR', 'PTS'],
        'universitas pelita harapan' => ['Tangerang', 'Banten', 'https://www.uph.edu', 'UPH', 'PTS'],
        'universitas katolik parahyangan' => ['Bandung', 'Jawa Barat', 'https://unpar.ac.id', 'UNPAR', 'PTS'],
        'universitas kristen petra' => ['Surabaya', 'Jawa Timur', 'https://www.petra.ac.id', 'UKP', 'PTS'],
        'universitas atma jaya yogyakarta' => ['Sleman', 'DI Yogyakarta', 'https://www.uajy.ac.id', 'UAJY', 'PTS'],
        'universitas sanata dharma' => ['Sleman', 'DI Yogyakarta', 'https://www.usd.ac.id', 'USD', 'PTS'],
        'universitas dian nuswantoro' => ['Semarang', 'Jawa Tengah', 'https://dinus.ac.id', 'UDINUS', 'PTS'],
        'universitas mercu buana' => ['Jakarta Barat', 'DKI Jakarta', 'https://www.mercubuana.ac.id', 'UMB', 'PTS'],
        'universitas pasundan' => ['Bandung', 'Jawa Barat', 'https://www.unpas.ac.id', 'UNPAS', 'PTS'],
    ];

    public function enrichKnownCampuses(): int
    {
        $updated = 0;
        foreach (self::KNOWN_CAMPUS_METADATA as $normName => [$city, $province, $website, $short, $type]) {
            $rows = DB::table('universities')
                ->whereRaw('LOWER(name) = ?', [$normName])
                ->get(['id', 'description', 'official_website', 'lldikti_region']);

            foreach ($rows as $row) {
                $desc = $row->description;
                if (is_string($desc) && str_contains($desc, 'dataset PDDikti')) {
                    $desc = str_replace(
                        ['wilayah Indonesia, Nasional', 'Perguruan tinggi (PTS)'],
                        ["wilayah {$city}, {$province}", "Perguruan tinggi ({$type})"],
                        $desc
                    );
                }

                $affected = DB::table('universities')
                    ->where('id', $row->id)
                    ->update([
                        'location_city' => $city,
                        'location_province' => $province,
                        'official_website' => $row->official_website ?: $website,
                        'short_name' => $short,
                        'type' => $type,
                        'description' => $desc,
                        'updated_at' => now(),
                    ]);
                $updated += $affected;
            }
        }
        return $updated;
    }

    public function import(string $prodiCsvPath, ?string $ptCsvPath = null): array
    {
        if (! is_file($prodiCsvPath)) {
            throw new \RuntimeException("File CSV program studi tidak ditemukan: {$prodiCsvPath}");
        }

        $majorIdsBySlug = Major::pluck('id', 'slug')->all();

        // Build existing university lookup map (normalized name -> university id)
        $existingUnivs = University::withTrashed()->get(['id', 'name', 'slug']);
        $univByNorm = [];
        $usedSlugs = [];
        foreach ($existingUnivs as $u) {
            $norm = $this->normalizeKey($u->name);
            $univByNorm[$norm] = $u->id;
            $usedSlugs[$u->slug] = true;
        }

        // Known curated aliases to prevent duplicates against seeded flagship campuses
        $aliasMap = [
            'universitas telkom' => $univByNorm['telkom university'] ?? null,
            'telkom university' => $univByNorm['telkom university'] ?? null,
            'binus university' => $univByNorm['universitas bina nusantara'] ?? null,
        ];

        // Step 1: Collect all universities from perguruan-tinggi.csv (if provided) and program-studi-bersih.csv
        $ptCatalog = []; // normKey => ['raw_name' => ..., 'lldikti' => ...]

        if ($ptCsvPath && is_file($ptCsvPath)) {
            $handle = fopen($ptCsvPath, 'r');
            if ($handle !== false) {
                fgetcsv($handle); // header
                while (($row = fgetcsv($handle)) !== false) {
                    $rawName = $this->cleanWhitespace((string) ($row[1] ?? ''));
                    if ($rawName === '') {
                        continue;
                    }
                    $ll = $this->cleanLldikti((string) ($row[2] ?? ''));
                    $norm = $this->normalizeKey($rawName);
                    if (! isset($ptCatalog[$norm])) {
                        $ptCatalog[$norm] = ['raw_name' => $rawName, 'lldikti' => $ll];
                    } elseif ($ptCatalog[$norm]['lldikti'] === '' && $ll !== '') {
                        $ptCatalog[$norm]['lldikti'] = $ll;
                    }
                }
                fclose($handle);
            }
        }

        $rawPrograms = [];
        $handle = fopen($prodiCsvPath, 'r');
        if ($handle === false) {
            throw new \RuntimeException("Gagal membuka file CSV: {$prodiCsvPath}");
        }

        fgetcsv($handle); // skip header: No,Nama Prodi,Nama PT,Jenjang,LLDikti
        while (($row = fgetcsv($handle)) !== false) {
            $prodiName = $this->cleanWhitespace((string) ($row[1] ?? ''));
            $ptName = $this->cleanWhitespace((string) ($row[2] ?? ''));
            $jenjang = $this->normalizeDegree((string) ($row[3] ?? ''));
            $ll = $this->cleanLldikti((string) ($row[4] ?? ''));

            if ($prodiName === '' || $ptName === '') {
                continue;
            }

            $normPt = $this->normalizeKey($ptName);
            if (! isset($ptCatalog[$normPt])) {
                $ptCatalog[$normPt] = ['raw_name' => $ptName, 'lldikti' => $ll];
            } elseif ($ptCatalog[$normPt]['lldikti'] === '' && $ll !== '') {
                $ptCatalog[$normPt]['lldikti'] = $ll;
            }

            $rawPrograms[] = [
                'norm_pt' => $normPt,
                'prodi_name' => $this->smartTitleCase($prodiName),
                'degree_level' => $jenjang,
            ];
        }
        fclose($handle);

        // Step 2: Bulk-insert missing universities in chunks
        $now = now();
        $newUnivRows = [];
        $insertedUniversities = 0;

        foreach ($ptCatalog as $normPt => $meta) {
            if (isset($univByNorm[$normPt]) || ! empty($aliasMap[$normPt])) {
                continue;
            }

            $displayName = $this->smartTitleCase($meta['raw_name']);
            $displayName = Str::limit($displayName, 195, '');
            $baseSlug = Str::slug(Str::limit($displayName, 145, '')) ?: 'pt-'.substr(md5($normPt), 0, 8);
            $slug = $baseSlug;
            $counter = 2;
            while (isset($usedSlugs[$slug])) {
                $slug = Str::limit($baseSlug, 150, '').'-'.$counter++;
            }
            $usedSlugs[$slug] = true;

            $type = $this->inferUniversityType($meta['raw_name'], $meta['lldikti']);
            [$city, $province, $lldiktiRegion] = $this->inferLocation($meta['raw_name'], $meta['lldikti']);
            $shortName = $this->inferShortName($displayName);

            $desc = "Perguruan tinggi ({$type}) di wilayah {$city}, {$province}"
                .($lldiktiRegion ? " ({$lldiktiRegion})" : '')
                .'. Data perguruan tinggi dan program studi bersumber dari dataset PDDikti; verifikasi status aktif, akreditasi, dan jalur penerimaan terbaru pada situs resmi kampus atau PDDikti.';

            $newUnivRows[] = [
                'slug' => $slug,
                'name' => $displayName,
                'short_name' => $shortName,
                'logo_url' => null,
                'location_city' => $city,
                'location_province' => $province,
                'type' => $type,
                'lldikti_region' => $lldiktiRegion,
                'description' => $desc,
                'official_website' => null,
                'contact_email' => null,
                'contact_phone' => null,
                'is_active' => true,
                'created_at' => $now,
                'updated_at' => $now,
            ];
        }

        foreach (array_chunk($newUnivRows, 400) as $chunk) {
            DB::table('universities')->insert($chunk);
            $insertedUniversities += count($chunk);
        }

        // Reload complete university lookup map
        $allUnivs = DB::table('universities')->select('id', 'name')->get();
        $univByNorm = [];
        foreach ($allUnivs as $u) {
            $univByNorm[$this->normalizeKey($u->name)] = (int) $u->id;
        }
        $aliasMap = [
            'universitas telkom' => $univByNorm['telkom university'] ?? null,
            'telkom university' => $univByNorm['telkom university'] ?? null,
            'binus university' => $univByNorm['universitas bina nusantara'] ?? null,
        ];

        // Step 3: Build existing study program deduplication key set
        $existingProgramKeys = [];
        DB::table('study_programs')->select('university_id', 'name', 'degree_level')->orderBy('id')->chunk(2000, function ($rows) use (&$existingProgramKeys) {
            foreach ($rows as $r) {
                $k = $r->university_id.'|'.mb_strtolower(trim($r->name)).'|'.mb_strtolower(trim($r->degree_level));
                $existingProgramKeys[$k] = true;
            }
        });

        // Step 4: Prepare & bulk-insert deduplicated study programs with automatic major_id linking
        $newProgramRows = [];
        $linkedToMajorCount = 0;

        foreach ($rawPrograms as $item) {
            $univId = $aliasMap[$item['norm_pt']] ?? $univByNorm[$item['norm_pt']] ?? null;
            if (! $univId) {
                continue;
            }

            $prodiName = Str::limit($item['prodi_name'], 195, '');
            $degree = $item['degree_level'];
            $dedupKey = $univId.'|'.mb_strtolower($prodiName).'|'.mb_strtolower($degree);

            if (isset($existingProgramKeys[$dedupKey])) {
                continue;
            }
            $existingProgramKeys[$dedupKey] = true;

            $majorId = $this->matchMajorId($prodiName, $majorIdsBySlug);
            if ($majorId !== null) {
                $linkedToMajorCount++;
            }

            $newProgramRows[] = [
                'university_id' => $univId,
                'major_id' => $majorId,
                'name' => $prodiName,
                'degree_level' => $degree,
                'faculty' => null,
                'description' => "Program studi jenjang {$degree} {$prodiName}. Periksa informasi kurikulum, daya tampung, dan akreditasi terbaru di situs resmi kampus atau PDDikti.",
                'official_url' => null,
                'is_active' => true,
                'created_at' => $now,
                'updated_at' => $now,
            ];
        }

        $insertedPrograms = 0;
        foreach (array_chunk($newProgramRows, 800) as $chunk) {
            DB::table('study_programs')->insert($chunk);
            $insertedPrograms += count($chunk);
        }

        $this->enrichKnownCampuses();

        return [
            'universities_inserted' => $insertedUniversities,
            'universities_total' => University::count(),
            'study_programs_inserted' => $insertedPrograms,
            'study_programs_linked_to_major' => $linkedToMajorCount,
            'study_programs_total' => StudyProgram::count(),
            'majors_total' => Major::count(),
        ];
    }

    private function cleanWhitespace(string $val): string
    {
        return trim((string) preg_replace('/\s+/', ' ', $val));
    }

    private function normalizeKey(string $val): string
    {
        return mb_strtolower($this->cleanWhitespace($val));
    }

    private function cleanLldikti(string $raw): string
    {
        $v = trim($raw);
        if ($v === '') {
            return '';
        }
        $num = (string) (int) round((float) $v);
        return isset(self::LLDIKTI_MAP[$num]) ? $num : '';
    }

    private function normalizeDegree(string $raw): string
    {
        $v = trim($raw);
        if ($v === '') {
            return 'S1/D3';
        }
        $upper = strtoupper($v);
        return match ($upper) {
            'S1', 'S2', 'S3', 'D1', 'D2', 'D3', 'D4' => $upper,
            'S2 TERAPAN' => 'S2 Terapan',
            'PROFESI' => 'Profesi',
            'SPESIALIS', 'SP-1', 'SP1' => 'Spesialis',
            default => Str::limit($v, 20, ''),
        };
    }

    private function inferUniversityType(string $rawName, string $lldikti): string
    {
        $upper = strtoupper($rawName);

        foreach (self::PTK_KEYWORDS as $kw) {
            if (str_contains($upper, $kw)) {
                return 'PTK';
            }
        }

        if (str_starts_with($upper, 'POLITEKNIK')) {
            return 'Politeknik';
        }

        foreach (self::KNOWN_PTN_KEYWORDS as $kw) {
            if (str_contains($upper, $kw)) {
                return 'PTN';
            }
        }

        return $lldikti !== '' ? 'PTS' : 'PTS';
    }

    private function inferLocation(string $rawName, string $lldikti): array
    {
        $upper = strtoupper($rawName);
        $llInfo = self::LLDIKTI_MAP[$lldikti] ?? null;
        $region = $llInfo['region'] ?? null;

        foreach (self::CITY_PROVINCE_MAP as $keyword => [$city, $province]) {
            if (str_contains($upper, $keyword)) {
                return [$city, $province, $region];
            }
        }

        if ($llInfo !== null) {
            return [$llInfo['city'], $llInfo['province'], $region];
        }

        return ['Indonesia', 'Nasional', null];
    }

    private function inferShortName(string $displayName): string
    {
        if (preg_match('/\(([A-Z0-9\-]{2,12})\)/', $displayName, $m)) {
            return $m[1];
        }

        $words = array_values(array_filter(
            preg_split('/[\s\-\/]+/', $displayName) ?: [],
            static fn ($w) => mb_strlen($w) > 1 && ! in_array(mb_strtolower($w), self::LOWER_WORDS, true)
        ));

        $initials = '';
        foreach (array_slice($words, 0, 5) as $w) {
            $initials .= strtoupper(mb_substr($w, 0, 1));
        }

        return $initials !== '' ? Str::limit($initials, 10, '') : 'PT';
    }

    private function smartTitleCase(string $input): string
    {
        $clean = $this->cleanWhitespace($input);
        $tokens = explode(' ', $clean);
        $out = [];

        foreach ($tokens as $idx => $token) {
            $stripped = trim($token, '().,/-');
            $upper = strtoupper($stripped);
            $lower = mb_strtolower($stripped);

            if ($stripped !== '' && in_array($upper, self::ACRONYMS, true)) {
                $out[] = str_replace($stripped, $upper, $token);
            } elseif ($idx > 0 && in_array($lower, self::LOWER_WORDS, true)) {
                $out[] = str_replace($stripped, $lower, $token);
            } else {
                $titled = mb_convert_case(mb_strtolower($token), MB_CASE_TITLE, 'UTF-8');
                $out[] = $titled;
            }
        }

        return implode(' ', $out);
    }

    private function matchMajorId(string $prodiName, array $majorIdsBySlug): ?int
    {
        $n = mb_strtolower($prodiName);

        $rules = [
            'teknik-informatika' => ['teknik informatika', 'ilmu komputer', 'informatika', 'rekayasa perangkat lunak', 'teknologi informasi', 'computer science', 'teknik komputer'],
            'sistem-informasi' => ['sistem informasi', 'manajemen informatika', 'sistem komputer'],
            'teknik-elektro' => ['teknik elektro', 'teknik telekomunikasi', 'teknik elektronika', 'mekatronika', 'teknik biomedis'],
            'teknik-sipil' => ['teknik sipil', 'rekayasa infrastruktur', 'konstruksi sipil', 'teknik lingkungan'],
            'teknik-mesin' => ['teknik mesin', 'teknik otomotif', 'teknik manufaktur', 'teknik dirgantara', 'teknik penerbangan'],
            'teknik-industri' => ['teknik industri', 'manajemen rekayasa', 'teknik logistik'],
            'arsitektur' => ['arsitektur', 'perencanaan wilayah', 'desain interior', 'rancang kota'],
            'kedokteran-gigi' => ['kedokteran gigi', 'dokter gigi'],
            'kedokteran' => ['kedokteran', 'pendidikan dokter'],
            'farmasi' => ['farmasi', 'apoteker'],
            'keperawatan' => ['keperawatan', 'ners'],
            'kebidanan' => ['kebidanan', 'bidan'],
            'kesehatan-masyarakat' => ['kesehatan masyarakat', 'administrasi rumah sakit', 'keselamatan dan kesehatan kerja', 'kesehatan lingkungan'],
            'ilmu-gizi' => ['ilmu gizi', 'gizi', 'dietetika'],
            'psikologi' => ['psikologi'],
            'desain-komunikasi-visual' => ['desain komunikasi visual', 'dkv', 'desain grafis', 'desain produk', 'animasi', 'film dan televisi'],
            'akuntansi' => ['akuntansi', 'perpajakan', 'auditing'],
            'ekonomi-perbankan-syariah' => ['ekonomi syariah', 'perbankan syariah', 'ekonomi islam', 'keuangan syariah'],
            'ekonomi-pembangunan' => ['ekonomi pembangunan', 'ilmu ekonomi', 'ekonomi moneter'],
            'manajemen' => ['manajemen', 'administrasi bisnis', 'administrasi niaga', 'kewirausahaan', 'bisnis digital', 'keuangan dan perbankan'],
            'ilmu-komunikasi' => ['ilmu komunikasi', 'komunikasi', 'jurnalistik', 'hubungan masyarakat', 'penyiaran', 'periklanan'],
            'ilmu-hukum' => ['ilmu hukum', 'hukum'],
            'administrasi-publik' => ['administrasi negara', 'administrasi publik', 'kebijakan publik'],
            'hubungan-internasional' => ['hubungan internasional', 'ilmu pemerintahan', 'ilmu politik'],
            'bahasa-sastra-inggris' => ['bahasa inggris', 'sastra inggris'],
            'pgsd' => ['pendidikan guru sekolah dasar', 'pgsd', 'pendidikan guru madrasah ibtidaiyah', 'pgmi', 'pendidikan anak usia dini', 'paud'],
            'bimbingan-konseling' => ['bimbingan dan konseling', 'bimbingan konseling'],
            'teknologi-pendidikan' => ['teknologi pendidikan', 'kurikulum dan teknologi'],
            'agribisnis' => ['agribisnis', 'sosial ekonomi pertanian'],
            'agroteknologi' => ['agroteknologi', 'agroekoteknologi', 'agronomi', 'ilmu tanah', 'proteksi tanaman', 'kehutanan'],
            'peternakan' => ['peternakan', 'produksi ternak', 'nutrisi dan teknologi pakan'],
            'biologi' => ['biologi', 'mikrobiologi', 'bioteknologi'],
            'matematika-statistika' => ['matematika', 'statistika', 'aktuaria', 'sains data'],
            'pariwisata-perhotelan' => ['pariwisata', 'perhotelan', 'usaha perjalanan wisata', 'hospitality'],
        ];

        foreach ($rules as $slug => $keywords) {
            if (! isset($majorIdsBySlug[$slug])) {
                continue;
            }
            foreach ($keywords as $kw) {
                if (str_contains($n, $kw)) {
                    return (int) $majorIdsBySlug[$slug];
                }
            }
        }

        return null;
    }
}
