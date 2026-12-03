<?php

namespace Database\Seeders;

use App\Models\Assessment;
use App\Models\AssessmentDomain;
use App\Models\AssessmentOption;
use App\Models\AssessmentQuestion;
use App\Models\User;
use Illuminate\Database\Seeder;

class AssessmentSeeder extends Seeder
{
    public function run(): void
    {
        $admin = User::where('role', User::ROLE_ADMIN)->first();

        $this->seedRiasecAssessment($admin?->id);
        $this->seedAcademicAssessment($admin?->id);
    }

    private function seedRiasecAssessment(?int $adminId): void
    {
        $riasec = Assessment::updateOrCreate(
            ['code' => 'RIASEC_STD', 'version' => 1],
            [
                'type' => Assessment::TYPE_RIASEC,
                'title' => 'Tes Minat Karier RIASEC MajorFit',
                'description' => 'Mengukur kecenderungan minat belajar dan karier berdasarkan enam dimensi teori Holland RIASEC (Realistic, Investigative, Artistic, Social, Enterprising, Conventional).',
                'instructions' => 'Bacalah setiap pernyataan dengan saksama, lalu pilih tingkat kesesuaian yang paling menggambarkan diri Anda dari skala 1 (Sangat Tidak Sesuai) sampai 5 (Sangat Sesuai). Tidak ada jawaban benar atau salah.',
                'duration_minutes' => null,
                'is_active' => true,
                'created_by' => $adminId,
            ]
        );

        $domainsData = [
            ['code' => 'R', 'name' => 'Realistic', 'description' => 'Minat terhadap aktivitas teknis, praktikal, perangkat keras, dan kerja nyata di lapangan.', 'sort_order' => 1],
            ['code' => 'I', 'name' => 'Investigative', 'description' => 'Minat terhadap analisis data, riset ilmiah, pemecahan masalah logis, dan eksplorasi konsep.', 'sort_order' => 2],
            ['code' => 'A', 'name' => 'Artistic', 'description' => 'Minat terhadap kreativitas, desain visual, seni, media ekspresif, dan penciptaan karya orisinal.', 'sort_order' => 3],
            ['code' => 'S', 'name' => 'Social', 'description' => 'Minat terhadap interaksi manusia, pengajaran, konseling, kesehatan, dan kolaborasi sosial.', 'sort_order' => 4],
            ['code' => 'E', 'name' => 'Enterprising', 'description' => 'Minat terhadap kepemimpinan, negosiasi, bisnis, strategi pemasaran, dan pengambilan keputusan.', 'sort_order' => 5],
            ['code' => 'C', 'name' => 'Conventional', 'description' => 'Minat terhadap pengelolaan data terstruktur, ketelitian angka, administrasi, dan prosedur sistematis.', 'sort_order' => 6],
        ];

        $domains = [];
        foreach ($domainsData as $d) {
            $domains[$d['code']] = AssessmentDomain::updateOrCreate(
                ['assessment_id' => $riasec->id, 'code' => $d['code']],
                [
                    'name' => $d['name'],
                    'description' => $d['description'],
                    'weight' => 1.00,
                    'sort_order' => $d['sort_order'],
                ]
            );
        }

        if ($riasec->questions()->count() > 0) {
            return;
        }

        $questions = [
            // Realistic (R) - 5 items (1 reversed)
            ['R', 'Saya senang merakit, memperbaiki, atau memahami cara kerja perangkat elektronik dan mesin.', false],
            ['R', 'Saya lebih menikmati proyek praktik langsung di laboratorium atau bengkel dibanding diskusi teori semata.', false],
            ['R', 'Saya tertarik merancang atau membangun struktur fisik, jaringan komputer, atau prototipe alat.', false],
            ['R', 'Saya merasa bersemangat ketika menyelesaikan masalah teknis dengan alat atau perangkat lunak khusus.', false],
            ['R', 'Saya cenderung menghindari kegiatan yang melibatkan perakitan alat atau pekerjaan teknis lapangan.', true],

            // Investigative (I) - 5 items (1 reversed)
            ['I', 'Saya suka menganalisis pola dari sekumpulan data untuk menemukan akar suatu permasalahan.', false],
            ['I', 'Saya tertarik membaca artikel ilmiah, teknologi terbaru, atau eksperimen sains di waktu luang.', false],
            ['I', 'Saya menikmati memecahkan soal logika, pemrograman, atau teka-teki analitis yang menantang.', false],
            ['I', 'Saya selalu ingin tahu alasan ilmiah di balik cara kerja suatu sistem atau fenomena.', false],
            ['I', 'Saya cepat merasa bosan jika harus melakukan penelitian mendalam terhadap suatu topik.', true],

            // Artistic (A) - 5 items (1 reversed)
            ['A', 'Saya senang membuat desain visual, ilustrasi, video, atau tata letak presentasi yang estetik.', false],
            ['A', 'Saya merasa nyaman mengekspresikan ide secara bebas melalui tulisan kreatif, musik, atau karya visual.', false],
            ['A', 'Saya sering memperhatikan detail warna, tipografi, dan keindahan desain pada aplikasi atau produk sehari-hari.', false],
            ['A', 'Saya lebih menyukai tugas yang memberi ruang imajinasi dan pendekatan orisinal daripada aturan baku.', false],
            ['A', 'Saya kurang tertarik mengeksplorasi kegiatan seni, desain, atau pengembangan konsep kreatif.', true],

            // Social (S) - 5 items (1 reversed)
            ['S', 'Saya merasa senang ketika dapat membantu teman memahami materi pelajaran yang sulit.', false],
            ['S', 'Saya mudah berempati dan suka mendengarkan cerita atau permasalahan orang lain untuk memberi dukungan.', false],
            ['S', 'Saya menikmati kegiatan sukarela, organisasi sosial, atau proyek tim yang berdampak langsung ke masyarakat.', false],
            ['S', 'Saya tertarik mempelajari perilaku manusia, psikologi, pendidikan, atau pelayanan kesehatan.', false],
            ['S', 'Saya merasa tidak nyaman jika pekerjaan saya menuntut banyak interaksi untuk membimbing orang lain.', true],

            // Enterprising (E) - 5 items (1 reversed)
            ['E', 'Saya percaya diri saat memimpin kelompok, membagi tugas, dan mempresentasikan ide di depan banyak orang.', false],
            ['E', 'Saya tertarik merancang strategi bisnis, kampanye pemasaran, atau kegiatan kewirausahaan di sekolah.', false],
            ['E', 'Saya menikmati proses negosiasi dan meyakinkan orang lain terhadap gagasan yang saya yakini.', false],
            ['E', 'Saya suka mengambil inisiatif dalam proyek baru dan menargetkan pencapaian yang ambisius.', false],
            ['E', 'Saya lebih suka menghindari peran kepemimpinan atau tanggung jawab mengambil keputusan strategis.', true],

            // Conventional (C) - 5 items (1 reversed)
            ['C', 'Saya senang menyusun jadwal, catatan keuangan, atau tabel data secara rapi dan terstruktur.', false],
            ['C', 'Saya teliti dalam memeriksa kembali laporan, angka, atau detail dokumen agar tidak terjadi kesalahan.', false],
            ['C', 'Saya merasa nyaman bekerja mengikuti prosedur standar yang jelas dan target yang terukur.', false],
            ['C', 'Saya tertarik mengelola basis data, pembukuan, atau sistem pengarsipan digital secara sistematis.', false],
            ['C', 'Saya tidak menyukai pekerjaan yang menuntut ketelitian tinggi terhadap angka dan dokumentasi rutin.', true],
        ];

        $likertLabels = [
            1 => 'Sangat Tidak Sesuai',
            2 => 'Tidak Sesuai',
            3 => 'Netral',
            4 => 'Sesuai',
            5 => 'Sangat Sesuai',
        ];

        foreach ($questions as $index => [$code, $text, $isReversed]) {
            $q = AssessmentQuestion::create([
                'assessment_id' => $riasec->id,
                'domain_id' => $domains[$code]->id,
                'question_text' => $text,
                'question_type' => AssessmentQuestion::TYPE_LIKERT,
                'is_reversed' => $isReversed,
                'weight' => 1.00,
                'sort_order' => $index + 1,
                'is_active' => true,
            ]);

            foreach ($likertLabels as $val => $label) {
                AssessmentOption::create([
                    'question_id' => $q->id,
                    'option_label' => (string) $val,
                    'option_text' => $label,
                    'score_value' => $val,
                    'is_correct' => false,
                    'sort_order' => $val,
                ]);
            }
        }
    }

    private function seedAcademicAssessment(?int $adminId): void
    {
        $academic = Assessment::updateOrCreate(
            ['code' => 'ACADEMIC_STD', 'version' => 1],
            [
                'type' => Assessment::TYPE_ACADEMIC,
                'title' => 'Tes Kemampuan Akademik MajorFit',
                'description' => 'Mengukur kesiapan kemampuan akademik siswa SMA/SMK pada empat dimensi utama: Numerik, Verbal, Logika, dan Spasial.',
                'instructions' => 'Kerjakan seluruh 20 soal pilihan ganda dengan teliti dalam batas waktu 30 menit. Jawaban tersimpan otomatis setiap kali Anda memilih opsi. Penilaian dihitung secara objektif di server.',
                'duration_minutes' => 30,
                'is_active' => true,
                'created_by' => $adminId,
            ]
        );

        $domainsData = [
            ['code' => 'NUM', 'name' => 'Numerik', 'description' => 'Kemampuan berhitung, analisis angka, proporsi, dan interpretasi data kuantitatif.', 'sort_order' => 1],
            ['code' => 'VER', 'name' => 'Verbal', 'description' => 'Kemampuan memahami bacaan, sinonim/antonim, analogi bahasa, dan penarikan gagasan utama.', 'sort_order' => 2],
            ['code' => 'LOG', 'name' => 'Logika', 'description' => 'Kemampuan penalaran deduktif, silogisme, pola deret, dan pemecahan masalah sistematis.', 'sort_order' => 3],
            ['code' => 'SPA', 'name' => 'Spasial', 'description' => 'Kemampuan visualisasi ruang, geometri dasar, rotasi bentuk, dan hubungan posisi.', 'sort_order' => 4],
        ];

        $domains = [];
        foreach ($domainsData as $d) {
            $domains[$d['code']] = AssessmentDomain::updateOrCreate(
                ['assessment_id' => $academic->id, 'code' => $d['code']],
                [
                    'name' => $d['name'],
                    'description' => $d['description'],
                    'weight' => 1.00,
                    'sort_order' => $d['sort_order'],
                ]
            );
        }

        if ($academic->questions()->count() > 0) {
            return;
        }

        // 20 verified, accurate academic questions (5 per domain)
        $questions = [
            // NUM (5)
            [
                'NUM',
                'Sebuah perpustakaan sekolah membeli 120 buku baru. Sebanyak 35% merupakan buku sains, 25% buku sastra, dan sisanya buku teknologi. Berapa jumlah buku teknologi yang dibeli?',
                [
                    ['A', '36 buku', false],
                    ['B', '42 buku', false],
                    ['C', '48 buku', true], // 40% of 120 = 48
                    ['D', '54 buku', false],
                ],
            ],
            [
                'NUM',
                'Jika 3x + 7 = 28, maka berapakah nilai dari 5x - 4?',
                [
                    ['A', '29', false],
                    ['B', '31', true], // x = 7, 5(7)-4 = 31
                    ['C', '33', false],
                    ['D', '35', false],
                ],
            ],
            [
                'NUM',
                'Rata-rata nilai 4 ulangan matematika Dika adalah 82. Jika pada ulangan ke-5 Dika memperoleh nilai 92, berapakah rata-rata barunya?',
                [
                    ['A', '83', false],
                    ['B', '84', true], // (328 + 92) / 5 = 420 / 5 = 84
                    ['C', '85', false],
                    ['D', '86', false],
                ],
            ],
            [
                'NUM',
                'Sebuah proyek desain diselesaikan oleh 6 siswa dalam 10 hari. Jika kecepatan kerja sama, berapa hari dibutuhkan oleh 10 siswa untuk menyelesaikan proyek yang sama?',
                [
                    ['A', '5 hari', false],
                    ['B', '6 hari', true], // 6*10 / 10 = 6
                    ['C', '7 hari', false],
                    ['D', '8 hari', false],
                ],
            ],
            [
                'NUM',
                'Harga sebuah kursus persiapan ujian adalah Rp800.000. Jika diberikan diskon 15%, berapa biaya yang harus dibayar?',
                [
                    ['A', 'Rp640.000', false],
                    ['B', 'Rp660.000', false],
                    ['C', 'Rp680.000', true], // 800000 * 0.85 = 680000
                    ['D', 'Rp720.000', false],
                ],
            ],

            // VER (5)
            [
                'VER',
                'Pilih pasangan kata yang memiliki hubungan analogi paling tepat dengan: "ARSITEK : BANGUNAN".',
                [
                    ['A', 'Dokter : Rumah Sakit', false],
                    ['B', 'Komponis : Lagu', true],
                    ['C', 'Guru : Kapur', false],
                    ['D', 'Pilot : Bandara', false],
                ],
            ],
            [
                'VER',
                'Sinonim paling tepat untuk kata "KREDIBEL" dalam konteks akademik adalah...',
                [
                    ['A', 'Dapat dipercaya', true],
                    ['B', 'Bersifat sementara', false],
                    ['C', 'Sangat rumit', false],
                    ['D', 'Tidak terukur', false],
                ],
            ],
            [
                'VER',
                'Antonim yang tepat dari kata "KONVERGEN" adalah...',
                [
                    ['A', 'Sejajar', false],
                    ['B', 'Divergen', true],
                    ['C', 'Terpusat', false],
                    ['D', 'Konsisten', false],
                ],
            ],
            [
                'VER',
                'Bacalah kalimat berikut: "Meskipun perkembangan kecerdasan buatan mempercepat pengolahan data, kemampuan berpikir kritis manusia tetap menjadi penentu kualitas keputusan." Gagasan utama kalimat tersebut adalah...',
                [
                    ['A', 'Kecerdasan buatan menggantikan seluruh peran manusia.', false],
                    ['B', 'Pengolahan data modern selalu bebas dari kesalahan.', false],
                    ['C', 'Berpikir kritis manusia tetap krusial dalam pengambilan keputusan di era AI.', true],
                    ['D', 'Teknologi AI menghambat kecepatan pengolahan informasi.', false],
                ],
            ],
            [
                'VER',
                'Hubungan kata "HIPOTESIS : PENELITIAN" setara dengan...',
                [
                    ['A', 'Sketsa : Karya Lukis', true],
                    ['B', 'Hadiah : Pemenang', false],
                    ['C', 'Hujan : Payung', false],
                    ['D', 'Kursi : Ruang Kelas', false],
                ],
            ],

            // LOG (5)
            [
                'LOG',
                'Perhatikan pola deret bilangan berikut: 3, 6, 11, 18, 27, ... Bilangan selanjutnya adalah...',
                [
                    ['A', '36', false],
                    ['B', '38', true], // +3, +5, +7, +9, +11 -> 27+11 = 38
                    ['C', '40', false],
                    ['D', '42', false],
                ],
            ],
            [
                'LOG',
                'Semua peserta klub robotika mahir menggunakan mikrokontroler. Sebagian siswa kelas XII adalah peserta klub robotika. Kesimpulan yang paling valid adalah...',
                [
                    ['A', 'Semua siswa kelas XII mahir menggunakan mikrokontroler.', false],
                    ['B', 'Sebagian siswa kelas XII mahir menggunakan mikrokontroler.', true],
                    ['C', 'Tidak ada siswa kelas XII yang ikut klub robotika.', false],
                    ['D', 'Semua yang mahir mikrokontroler adalah siswa kelas XII.', false],
                ],
            ],
            [
                'LOG',
                'Lima siswa (A, B, C, D, E) mengantre presentasi. A maju sebelum B tetapi setelah C. D maju paling akhir. E maju tepat sebelum C. Siapakah yang presentasi urutan ketiga?',
                [
                    ['A', 'A', true], // Order: E, C, A, B, D -> 3rd is A
                    ['B', 'B', false],
                    ['C', 'C', false],
                    ['D', 'E', false],
                ],
            ],
            [
                'LOG',
                'Jika pernyataan "Jika hujan deras, maka kegiatan upacara dipindahkan ke aula" bernilai benar, dan diketahui kegiatan upacara TIDAK dipindahkan ke aula, maka dapat disimpulkan bahwa...',
                [
                    ['A', 'Hari ini hujan deras.', false],
                    ['B', 'Hari ini tidak hujan deras.', true], // Modus tollens
                    ['C', 'Aula sedang digunakan untuk rapat.', false],
                    ['D', 'Upacara dibatalkan seluruhnya.', false],
                ],
            ],
            [
                'LOG',
                'Perhatikan pola huruf berikut: B, E, H, K, N, ... Huruf selanjutnya adalah...',
                [
                    ['A', 'P', false],
                    ['B', 'Q', true], // +3 steps: B(2), E(5), H(8), K(11), N(14), Q(17)
                    ['C', 'R', false],
                    ['D', 'S', false],
                ],
            ],

            // SPA (5)
            [
                'SPA',
                'Sebuah kubus memiliki panjang rusuk 4 cm dan seluruh permukaan luarnya dicat biru, lalu dipotong menjadi kubus-kubus kecil berukuran 1 cm × 1 cm × 1 cm. Berapa banyak kubus kecil yang TIDAK terkena cat sama sekali?',
                [
                    ['A', '4 kubus', false],
                    ['B', '8 kubus', true], // (4-2)^3 = 2^3 = 8
                    ['C', '16 kubus', false],
                    ['D', '24 kubus', false],
                ],
            ],
            [
                'SPA',
                'Sebuah jaring-jaring kubus berbentuk tanda tambah (+). Sisi tengah menjadi alas, sisi atas-bawah-kiri-kanan dilipat ke atas membentuk dinding, dan satu sisi tambahan menempel di ujung sisi kanan. Sisi tambahan tersebut akan menjadi...',
                [
                    ['A', 'Tutup atas kubus', true],
                    ['B', 'Dinding depan kubus', false],
                    ['C', 'Alas kedua kubus', false],
                    ['D', 'Dinding kiri kubus', false],
                ],
            ],
            [
                'SPA',
                'Jika sebuah panah menunjuk ke arah Utara (atas), kemudian diputar 90° searah jarum jam, lalu diputar lagi 180°, ke arah manakah panah tersebut sekarang menunjuk?',
                [
                    ['A', 'Utara', false],
                    ['B', 'Timur', false],
                    ['C', 'Selatan', false],
                    ['D', 'Barat', true], // N -> E -> W
                ],
            ],
            [
                'SPA',
                'Sebuah persegi panjang berukuran panjang 12 cm dan lebar 8 cm dipotong tepat di sepanjang salah satu diagonalnya. Berapakah luas masing-masing segitiga yang terbentuk?',
                [
                    ['A', '36 cm²', false],
                    ['B', '42 cm²', false],
                    ['C', '48 cm²', true], // (12*8)/2 = 48
                    ['D', '96 cm²', false],
                ],
            ],
            [
                'SPA',
                'Sebuah balok kayu berukuran 6 cm × 4 cm × 3 cm dilihat tepat dari sisi depan (bidang 6 cm × 3 cm) lalu diputar 90° secara horizontal pada sumbu vertikal. Ukuran tampak depan yang terlihat sekarang adalah...',
                [
                    ['A', '6 cm × 4 cm', false],
                    ['B', '4 cm × 3 cm', true], // Horizontal rotation swaps length(6) with depth(4), height(3) unchanged
                    ['C', '6 cm × 3 cm', false],
                    ['D', '4 cm × 6 cm', false],
                ],
            ],
        ];

        foreach ($questions as $idx => [$code, $text, $options]) {
            $q = AssessmentQuestion::create([
                'assessment_id' => $academic->id,
                'domain_id' => $domains[$code]->id,
                'question_text' => $text,
                'question_type' => AssessmentQuestion::TYPE_MULTIPLE_CHOICE,
                'is_reversed' => false,
                'weight' => 1.00,
                'sort_order' => $idx + 1,
                'is_active' => true,
            ]);

            foreach ($options as $optIdx => [$label, $optText, $isCorrect]) {
                AssessmentOption::create([
                    'question_id' => $q->id,
                    'option_label' => $label,
                    'option_text' => $optText,
                    'score_value' => $isCorrect ? 1 : 0,
                    'is_correct' => $isCorrect,
                    'sort_order' => $optIdx + 1,
                ]);
            }
        }
    }
}
