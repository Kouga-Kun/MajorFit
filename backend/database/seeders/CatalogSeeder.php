<?php

namespace Database\Seeders;

use App\Models\Career;
use App\Models\Major;
use App\Models\MajorDomainProfile;
use App\Models\RecommendationConfig;
use App\Models\Scholarship;
use App\Models\StudyProgram;
use App\Models\SystemSetting;
use App\Models\University;
use App\Models\User;
use Illuminate\Database\Seeder;

class CatalogSeeder extends Seeder
{
    public function run(): void
    {
        $admin = User::where('role', User::ROLE_ADMIN)->first();

        RecommendationConfig::updateOrCreate(
            ['version' => 1],
            [
                'interest_weight' => 70.00,
                'academic_weight' => 30.00,
                'algorithm_name' => 'majorfit_cosine_attainment_v1',
                'notes' => 'Konfigurasi awal MajorFit: 70% kecocokan minat RIASEC (Cosine Similarity) dan 30% kecocokan kemampuan akademik (Weighted Target Attainment).',
                'is_active' => true,
                'created_by' => $admin?->id,
            ]
        );

        $this->seedSystemSettings($admin?->id);
        $majors = $this->seedMajors();
        $careers = $this->seedCareers($majors);
        $this->seedUniversitiesAndPrograms($majors);
        $this->seedScholarships($majors);
    }

    private function seedSystemSettings(?int $adminId): void
    {
        $defaults = [
            'platform_name' => ['value' => ['text' => 'MajorFit'], 'group' => 'general', 'description' => 'Nama resmi platform MajorFit'],
            'support_email' => ['value' => ['text' => 'support@majorfit.id'], 'group' => 'general', 'description' => 'Email dukungan siswa dan sekolah'],
            'allow_student_registration' => ['value' => ['enabled' => true], 'group' => 'auth', 'description' => 'Mengizinkan pendaftaran mandiri akun siswa'],
            'academic_test_default_duration' => ['value' => ['minutes' => 30], 'group' => 'assessment', 'description' => 'Durasi bawaan tes kemampuan akademik (menit)'],
            'recommendation_disclaimer' => [
                'value' => ['text' => 'Skor MajorFit merupakan Indeks Kecocokan (Compatibility Index) berbasis data tes minat dan kemampuan akademik, bukan prediksi atau jaminan kelulusan.'],
                'group' => 'recommendation',
                'description' => 'Pernyataan transparansi rekomendasi untuk siswa',
            ],
        ];

        foreach ($defaults as $key => $cfg) {
            SystemSetting::updateOrCreate(
                ['key' => $key],
                [
                    'value' => $cfg['value'],
                    'group' => $cfg['group'],
                    'description' => $cfg['description'],
                    'updated_by' => $adminId,
                ]
            );
        }
    }

    private function seedMajors(): array
    {
        $majorsData = [
            [
                'slug' => 'teknik-informatika',
                'name' => 'Teknik Informatika',
                'category' => 'SAINTEK',
                'field_of_study' => 'Teknologi Informasi & Komputasi',
                'degree_level' => 'S1',
                'short_description' => 'Mempelajari rekayasa perangkat lunak, algoritma, kecerdasan buatan, dan arsitektur sistem komputasi.',
                'description' => 'Program studi Teknik Informatika berfokus pada prinsip ilmu komputer, pengembangan perangkat lunak berskala besar, pemrosesan data, keamanan siber, dan kecerdasan buatan untuk memecahkan persoalan dunia nyata.',
                'core_courses' => ['Algoritma & Struktur Data', 'Pemrograman Berorientasi Objek', 'Basis Data', 'Rekayasa Perangkat Lunak', 'Kecerdasan Buatan', 'Jaringan Komputer'],
                'required_competencies' => ['Pemecahan Masalah Logis', 'Pemikiran Algoritmik', 'Analisis Kuantitatif', 'Pembelajaran Mandiri Teknologi'],
                'career_outlook' => 'Permintaan tinggi di industri teknologi, perbankan digital, e-commerce, manufaktur modern, hingga riset AI.',
                'riasec' => ['R' => 65, 'I' => 95, 'A' => 45, 'S' => 35, 'E' => 50, 'C' => 70],
                'academic' => ['NUM' => 80, 'VER' => 65, 'LOG' => 90, 'SPA' => 70],
            ],
            [
                'slug' => 'sistem-informasi',
                'name' => 'Sistem Informasi',
                'category' => 'Interdisipliner',
                'field_of_study' => 'Teknologi & Bisnis Digital',
                'degree_level' => 'S1',
                'short_description' => 'Menjembatani kebutuhan bisnis organisasi dengan perancangan sistem teknologi informasi dan analisis data.',
                'description' => 'Sistem Informasi memadukan teknologi informasi, analisis proses bisnis, manajemen proyek digital, dan tata kelola data untuk membantu organisasi mengambil keputusan strategis.',
                'core_courses' => ['Analisis & Perancangan Sistem', 'Manajemen Basis Data', 'Intelijen Bisnis', 'Tata Kelola TI', 'Interaksi Manusia & Komputer', 'Manajemen Proyek TI'],
                'required_competencies' => ['Analisis Bisnis', 'Komunikasi Tim', 'Pemodelan Data', 'Pemikiran Sistematis'],
                'career_outlook' => 'Sangat dibutuhkan pada transformasi digital korporasi, konsultan teknologi, startup produk digital, dan analitik bisnis.',
                'riasec' => ['R' => 45, 'I' => 80, 'A' => 45, 'S' => 55, 'E' => 75, 'C' => 85],
                'academic' => ['NUM' => 75, 'VER' => 75, 'LOG' => 80, 'SPA' => 60],
            ],
            [
                'slug' => 'teknik-elektro',
                'name' => 'Teknik Elektro',
                'category' => 'SAINTEK',
                'field_of_study' => 'Rekayasa & Teknik',
                'degree_level' => 'S1',
                'short_description' => 'Fokus pada sistem kelistrikan, elektronika, kendali otomatis, robotika, dan telekomunikasi.',
                'description' => 'Teknik Elektro mempelajari perancangan rangkaian elektronik, sistem tenaga listrik, instrumentasi, kendali industri, embedded systems, dan infrastruktur telekomunikasi modern.',
                'core_courses' => ['Rangkaian Listrik', 'Elektronika Digital', 'Sistem Kendali', 'Mikrokontroler & Embedded System', 'Sinyal & Sistem', 'Energi Terbarukan'],
                'required_competencies' => ['Ketelitian Teknis', 'Analisis Fisika & Matematika', 'Visualisasi Rangkaian', 'Eksperimen Laboratorium'],
                'career_outlook' => 'Peluang luas di sektor energi, otomasi industri, IoT, kendaraan listrik, dan telekomunikasi.',
                'riasec' => ['R' => 92, 'I' => 88, 'A' => 30, 'S' => 30, 'E' => 45, 'C' => 65],
                'academic' => ['NUM' => 85, 'VER' => 60, 'LOG' => 85, 'SPA' => 80],
            ],
            [
                'slug' => 'teknik-sipil',
                'name' => 'Teknik Sipil',
                'category' => 'SAINTEK',
                'field_of_study' => 'Rekayasa & Infrastruktur',
                'degree_level' => 'S1',
                'short_description' => 'Merancang, membangun, dan mengelola infrastruktur seperti gedung, jembatan, jalan, dan sumber daya air.',
                'description' => 'Teknik Sipil mencakup mekanika struktur, geoteknik, transportasi, manajemen konstruksi, serta rekayasa lingkungan untuk membangun infrastruktur yang aman dan berkelanjutan.',
                'core_courses' => ['Statika & Mekanika Bahan', 'Struktur Beton & Baja', 'Mekanika Tanah', 'Hidrologi', 'Manajemen Konstruksi', 'Gambar Teknik'],
                'required_competencies' => ['Visualisasi Spasial', 'Perhitungan Struktur', 'Manajemen Lapangan', 'Ketelitian Standar Keselamatan'],
                'career_outlook' => 'Stabil dan berkelanjutan di perusahaan konstruksi, konsultan perencanaan infrastruktur, BUMN karya, dan sektor properti.',
                'riasec' => ['R' => 90, 'I' => 75, 'A' => 45, 'S' => 40, 'E' => 60, 'C' => 70],
                'academic' => ['NUM' => 82, 'VER' => 60, 'LOG' => 78, 'SPA' => 88],
            ],
            [
                'slug' => 'kedokteran',
                'name' => 'Kedokteran',
                'category' => 'SAINTEK',
                'field_of_study' => 'Kesehatan & Kedokteran',
                'degree_level' => 'S1',
                'short_description' => 'Mempelajari ilmu biomedis, diagnosis klinis, pencegahan penyakit, dan pelayanan kesehatan manusia.',
                'description' => 'Pendidikan Kedokteran memadukan penguasaan ilmu sains hayati dan empati pelayanan klinis untuk mendiagnosis, mengobati, serta meningkatkan derajat kesehatan masyarakat.',
                'core_courses' => ['Anatomi Manusia', 'Fisiologi', 'Biokimia Kedokteran', 'Patologi Klinik', 'Farmakologi', 'Etika Kedokteran'],
                'required_competencies' => ['Ketekunan Belajar Tinggi', 'Empati & Komunikasi Pasien', 'Analisis Klinis', 'Ketelitian Diagnostik'],
                'career_outlook' => 'Kebutuhan tenaga medis terus tinggi di rumah sakit, puskesmas, klinik spesialis, riset biomedis, dan kesehatan masyarakat.',
                'riasec' => ['R' => 55, 'I' => 95, 'A' => 25, 'S' => 90, 'E' => 40, 'C' => 60],
                'academic' => ['NUM' => 78, 'VER' => 82, 'LOG' => 85, 'SPA' => 75],
            ],
            [
                'slug' => 'psikologi',
                'name' => 'Psikologi',
                'category' => 'SOSHUM',
                'field_of_study' => 'Ilmu Sosial & Perilaku',
                'degree_level' => 'S1',
                'short_description' => 'Memahami proses mental, perkembangan kepribadian, perilaku manusia, dan dinamika organisasi.',
                'description' => 'Jurusan Psikologi mempelajari perilaku dan proses kognitif manusia dalam konteks klinis, pendidikan, perkembangan anak, sosial, serta psikologi industri dan organisasi.',
                'core_courses' => ['Psikologi Umum', 'Psikologi Perkembangan', 'Psikologi Sosial', 'Asesmen Psikologi', 'Statistika Psikologi', 'Psikologi Industri & Organisasi'],
                'required_competencies' => ['Empati & Mendengarkan Aktif', 'Analisis Riset Perilaku', 'Komunikasi Interpersonal', 'Etika Profesional'],
                'career_outlook' => 'Lulusan berkarier di pengembangan SDM (HR), konseling pendidikan, riset pengguna (UX Research), hingga psikolog profesi.',
                'riasec' => ['R' => 25, 'I' => 80, 'A' => 55, 'S' => 95, 'E' => 55, 'C' => 50],
                'academic' => ['NUM' => 62, 'VER' => 85, 'LOG' => 75, 'SPA' => 55],
            ],
            [
                'slug' => 'desain-komunikasi-visual',
                'name' => 'Desain Komunikasi Visual',
                'category' => 'Interdisipliner',
                'field_of_study' => 'Seni, Desain & Media Kreatif',
                'degree_level' => 'S1',
                'short_description' => 'Mengolah pesan menjadi karya visual efektif melalui ilustrasi, tipografi, branding, dan desain digital.',
                'description' => 'Desain Komunikasi Visual (DKV) melatih kepekaan estetika, riset audiens, dan penguasaan teknologi kreatif untuk menghasilkan identitas merek, antarmuka digital, ilustrasi, dan media interaktif.',
                'core_courses' => ['Dasar Desain & Nirmana', 'Tipografi', 'Ilustrasi Digital', 'Desain Identitas Merek', 'Desain UI/UX', 'Motion Graphics'],
                'required_competencies' => ['Kreativitas Visual', 'Kepekaan Komposisi & Spasial', 'Storytelling Visual', 'Kolaborasi Proyek Kreatif'],
                'career_outlook' => 'Berkembang pesat di agensi kreatif, produk digital (UI/UX), studio animasi, media, dan industri merek global.',
                'riasec' => ['R' => 50, 'I' => 50, 'A' => 96, 'S' => 55, 'E' => 65, 'C' => 40],
                'academic' => ['NUM' => 55, 'VER' => 72, 'LOG' => 65, 'SPA' => 90],
            ],
            [
                'slug' => 'manajemen',
                'name' => 'Manajemen',
                'category' => 'SOSHUM',
                'field_of_study' => 'Bisnis & Ekonomi',
                'degree_level' => 'S1',
                'short_description' => 'Mempelajari pengelolaan organisasi, strategi bisnis, pemasaran, keuangan, dan kepemimpinan tim.',
                'description' => 'Program studi Manajemen membekali mahasiswa dengan prinsip perencanaan strategis, manajemen pemasaran, operasional, sumber daya manusia, keuangan perusahaan, dan kewirausahaan.',
                'core_courses' => ['Pengantar Bisnis & Manajemen', 'Manajemen Pemasaran', 'Manajemen Keuangan', 'Manajemen SDM', 'Perilaku Organisasi', 'Manajemen Strategis'],
                'required_competencies' => ['Kepemimpinan & Kolaborasi', 'Pengambilan Keputusan', 'Komunikasi Persuasif', 'Literasi Bisnis'],
                'career_outlook' => 'Fleksibel lintas industri: management trainee, analis bisnis, pemasaran digital, produk, hingga pendiri usaha.',
                'riasec' => ['R' => 30, 'I' => 55, 'A' => 50, 'S' => 70, 'E' => 95, 'C' => 75],
                'academic' => ['NUM' => 72, 'VER' => 80, 'LOG' => 74, 'SPA' => 55],
            ],
            [
                'slug' => 'akuntansi',
                'name' => 'Akuntansi',
                'category' => 'SOSHUM',
                'field_of_study' => 'Keuangan & Akuntansi',
                'degree_level' => 'S1',
                'short_description' => 'Fokus pada pelaporan keuangan, audit, perpajakan, pengendalian internal, dan analisis finansial.',
                'description' => 'Akuntansi melatih ketelitian dan integritas dalam menyusun laporan keuangan standar, melakukan audit independen, perencanaan pajak, serta evaluasi kinerja keuangan entitas bisnis maupun publik.',
                'core_courses' => ['Akuntansi Keuangan Menengah', 'Akuntansi Biaya', 'Auditing', 'Perpajakan', 'Sistem Informasi Akuntansi', 'Analisis Laporan Keuangan'],
                'required_competencies' => ['Ketelitian Numerik', 'Integritas & Kepatuhan', 'Analisis Terstruktur', 'Pengolahan Data Keuangan'],
                'career_outlook' => 'Kebutuhan konsisten di kantor akuntan publik, perusahaan multinasional, lembaga keuangan, dan sektor pemerintahan.',
                'riasec' => ['R' => 30, 'I' => 65, 'A' => 20, 'S' => 45, 'E' => 70, 'C' => 96],
                'academic' => ['NUM' => 88, 'VER' => 70, 'LOG' => 80, 'SPA' => 50],
            ],
            [
                'slug' => 'ilmu-komunikasi',
                'name' => 'Ilmu Komunikasi',
                'category' => 'SOSHUM',
                'field_of_study' => 'Komunikasi & Media',
                'degree_level' => 'S1',
                'short_description' => 'Mempelajari strategi komunikasi massa, hubungan masyarakat, jurnalistik, dan produksi konten digital.',
                'description' => 'Ilmu Komunikasi mengembangkan kemampuan merancang strategi komunikasi organisasi, manajemen reputasi publik, komunikasi pemasaran terpadu, serta literasi media digital.',
                'core_courses' => ['Teori Komunikasi', 'Public Relations', 'Komunikasi Pemasaran', 'Jurnalistik Digital', 'Produksi Media', 'Riset Audiens'],
                'required_competencies' => ['Komunikasi Lisan & Tulisan', 'Kreativitas Pesan', 'Empati Audiens', 'Manajemen Kampanye'],
                'career_outlook' => 'Terbuka luas di bidang PR korporasi, media digital, strategi konten, periklanan, dan komunikasi publik.',
                'riasec' => ['R' => 25, 'I' => 50, 'A' => 85, 'S' => 82, 'E' => 85, 'C' => 45],
                'academic' => ['NUM' => 55, 'VER' => 88, 'LOG' => 68, 'SPA' => 60],
            ],
            [
                'slug' => 'ilmu-hukum',
                'name' => 'Ilmu Hukum',
                'category' => 'SOSHUM',
                'field_of_study' => 'Hukum & Kebijakan',
                'degree_level' => 'S1',
                'short_description' => 'Mempelajari sistem perundang-undangan, argumentasi hukum, kontrak bisnis, dan penyelesaian sengketa.',
                'description' => 'Ilmu Hukum membekali mahasiswa dengan analisis normatif, penyusunan kontrak, hukum perdata, pidana, tata negara, serta keterampilan advokasi dan kepatuhan regulasi.',
                'core_courses' => ['Pengantar Ilmu Hukum', 'Hukum Perdata', 'Hukum Pidana', 'Hukum Tata Negara', 'Hukum Bisnis & Kontrak', 'Kemahiran Litigasi'],
                'required_competencies' => ['Argumentasi Verbal Tajam', 'Penalaran Logis', 'Ketelitian Dokumen', 'Etika & Integritas'],
                'career_outlook' => 'Berkarier sebagai advokat, legal officer perusahaan, notaris, jaksa, hakim, atau analis kebijakan publik.',
                'riasec' => ['R' => 20, 'I' => 75, 'A' => 40, 'S' => 65, 'E' => 88, 'C' => 80],
                'academic' => ['NUM' => 58, 'VER' => 92, 'LOG' => 85, 'SPA' => 45],
            ],
            [
                'slug' => 'teknologi-pendidikan',
                'name' => 'Teknologi Pendidikan',
                'category' => 'Interdisipliner',
                'field_of_study' => 'Pendidikan & Pembelajaran Digital',
                'degree_level' => 'S1',
                'short_description' => 'Merancang kurikulum, media pembelajaran interaktif, dan ekosistem edtech yang efektif bagi peserta didik.',
                'description' => 'Teknologi Pendidikan menggabungkan ilmu pedagogi, desain instruksional, dan pemanfaatan media digital untuk meningkatkan kualitas pengalaman belajar di sekolah maupun pelatihan korporasi.',
                'core_courses' => ['Desain Pembelajaran', 'Pengembangan Media Interaktif', 'Psikologi Belajar', 'Evaluasi Pendidikan', 'Manajemen LMS & EdTech', 'Kurikulum Modern'],
                'required_competencies' => ['Empati Pedagogis', 'Kreativitas Media', 'Struktur Penyampaian Materi', 'Adaptasi Teknologi'],
                'career_outlook' => 'Berkembang di sekolah modern, perusahaan edtech, tim Learning & Development korporasi, dan konsultan kurikulum.',
                'riasec' => ['R' => 40, 'I' => 65, 'A' => 78, 'S' => 92, 'E' => 55, 'C' => 60],
                'academic' => ['NUM' => 60, 'VER' => 82, 'LOG' => 72, 'SPA' => 70],
            ],
        ];

        $map = [];
        foreach ($majorsData as $item) {
            $riasec = $item['riasec'];
            $academic = $item['academic'];
            unset($item['riasec'], $item['academic']);

            $major = Major::updateOrCreate(
                ['slug' => $item['slug']],
                array_merge($item, ['is_active' => true])
            );

            foreach ($riasec as $code => $score) {
                MajorDomainProfile::updateOrCreate(
                    ['major_id' => $major->id, 'profile_type' => 'riasec', 'domain_code' => $code],
                    ['target_score' => $score, 'weight' => 1.00]
                );
            }

            foreach ($academic as $code => $score) {
                MajorDomainProfile::updateOrCreate(
                    ['major_id' => $major->id, 'profile_type' => 'academic', 'domain_code' => $code],
                    ['target_score' => $score, 'weight' => 1.00]
                );
            }

            $map[$major->slug] = $major;
        }

        return $map;
    }

    private function seedCareers(array $majors): array
    {
        $careersData = [
            [
                'slug' => 'software-engineer',
                'title' => 'Software Engineer',
                'category' => 'Teknologi & Rekayasa',
                'description' => 'Merancang, membangun, menguji, dan memelihara aplikasi web, mobile, maupun sistem backend yang andal dan aman.',
                'responsibilities' => ['Menulis kode bersih dan teruji', 'Merancang arsitektur aplikasi', 'Melakukan code review dan debugging', 'Berkolaborasi dengan tim produk dan desain'],
                'required_skills' => ['Algoritma & Struktur Data', 'Pemrograman Web/Mobile', 'Git & CI/CD', 'Basis Data Relasional'],
                'education_requirements' => 'S1 Teknik Informatika, Ilmu Komputer, Sistem Informasi, atau pendidikan vokasi terkait.',
                'career_path' => ['Junior Software Engineer', 'Mid-Level Software Engineer', 'Senior Software Engineer', 'Tech Lead / Principal Engineer'],
                'growth_outlook' => 'Prospek pertumbuhan sangat baik seiring digitalisasi berbagai sektor industri.',
                'majors' => ['teknik-informatika', 'sistem-informasi', 'teknik-elektro'],
            ],
            [
                'slug' => 'data-analyst',
                'title' => 'Data Analyst',
                'category' => 'Data & Analitik',
                'description' => 'Mengumpulkan, membersihkan, menganalisis, dan memvisualisasikan data untuk membantu pengambilan keputusan berbasis bukti.',
                'responsibilities' => ['Menyusun query dan laporan data', 'Membangun dashboard KPI', 'Mengidentifikasi tren bisnis', 'Mempresentasikan temuan kepada pemangku kepentingan'],
                'required_skills' => ['SQL & Spreadsheet Lanjutan', 'Statistika Terapan', 'Visualisasi Data', 'Python / R Dasar'],
                'education_requirements' => 'S1 Sistem Informasi, Teknik Informatika, Statistika, Matematika, atau Akuntansi.',
                'career_path' => ['Junior Data Analyst', 'Data Analyst', 'Senior Data Analyst', 'Analytics Manager / Data Scientist'],
                'growth_outlook' => 'Kebutuhan meningkat signifikan di perusahaan teknologi, keuangan, ritel, dan kesehatan.',
                'majors' => ['sistem-informasi', 'teknik-informatika', 'akuntansi', 'manajemen'],
            ],
            [
                'slug' => 'ui-ux-designer',
                'title' => 'UI/UX Designer',
                'category' => 'Desain & Produk Digital',
                'description' => 'Merancang antarmuka dan pengalaman pengguna aplikasi digital agar intuitif, estetis, dan menjawab kebutuhan pengguna.',
                'responsibilities' => ['Melakukan riset kebutuhan pengguna', 'Membuat wireframe dan prototipe interaktif', 'Membangun design system konsisten', 'Menguji kemudahan penggunaan (usability testing)'],
                'required_skills' => ['Design Thinking', 'Figma & Prototyping', 'Tipografi & Tata Letak', 'Riset Pengguna'],
                'education_requirements' => 'S1 Desain Komunikasi Visual, Sistem Informasi, Teknik Informatika, atau Psikologi.',
                'career_path' => ['Junior UI/UX Designer', 'Product Designer', 'Senior Product Designer', 'Design Lead / Head of Design'],
                'growth_outlook' => 'Permintaan stabil dan terus tumbuh di perusahaan produk digital dan konsultan desain.',
                'majors' => ['desain-komunikasi-visual', 'sistem-informasi', 'psikologi', 'teknologi-pendidikan'],
            ],
            [
                'slug' => 'product-manager',
                'title' => 'Product Manager',
                'category' => 'Bisnis & Produk Digital',
                'description' => 'Menentukan visi, prioritas fitur, dan peta jalan produk digital dengan menyeimbangkan kebutuhan pengguna, bisnis, dan teknologi.',
                'responsibilities' => ['Menyusun roadmap produk', 'Menulis spesifikasi kebutuhan fitur', 'Menganalisis metrik adopsi pengguna', 'Menyelaraskan tim engineering, desain, dan bisnis'],
                'required_skills' => ['Strategi Produk', 'Komunikasi Lintas Tim', 'Analisis Metrik', 'Prioritisasi Masalah'],
                'education_requirements' => 'S1 Sistem Informasi, Manajemen, Teknik Informatika, atau disiplin terkait.',
                'career_path' => ['Associate Product Manager', 'Product Manager', 'Senior Product Manager', 'VP of Product'],
                'growth_outlook' => 'Peran kunci di perusahaan teknologi dan korporasi yang membangun layanan digital.',
                'majors' => ['sistem-informasi', 'manajemen', 'teknik-informatika'],
            ],
            [
                'slug' => 'electrical-automation-engineer',
                'title' => 'Electrical & Automation Engineer',
                'category' => 'Teknologi & Rekayasa',
                'description' => 'Merancang dan mengoptimalkan sistem kelistrikan, otomasi industri, perangkat IoT, serta kendali energi.',
                'responsibilities' => ['Merancang skema rangkaian dan panel kendali', 'Menguji prototipe elektronik', 'Memastikan keselamatan sistem kelistrikan', 'Memelihara keandalan mesin otomatis'],
                'required_skills' => ['Elektronika & PLC', 'Analisis Rangkaian', 'CAD Elektrikal', 'Pemecahan Masalah Teknis'],
                'education_requirements' => 'S1/D4 Teknik Elektro atau Teknik Mekatronika.',
                'career_path' => ['Junior Electrical Engineer', 'Project Engineer', 'Senior Automation Engineer', 'Engineering Manager'],
                'growth_outlook' => 'Peluang kuat pada transisi energi terbarukan, otomasi manufaktur, dan teknologi kendaraan listrik.',
                'majors' => ['teknik-elektro', 'teknik-informatika'],
            ],
            [
                'slug' => 'civil-structural-engineer',
                'title' => 'Civil & Structural Engineer',
                'category' => 'Konstruksi & Infrastruktur',
                'description' => 'Merencanakan, menghitung kekuatan struktur, dan mengawasi pembangunan gedung, jembatan, serta infrastruktur publik.',
                'responsibilities' => ['Menganalisis beban dan kekuatan struktur', 'Menyusun gambar kerja konstruksi', 'Mengawasi mutu dan keselamatan proyek', 'Berkoordinasi dengan arsitek dan kontraktor'],
                'required_skills' => ['Analisis Struktur', 'AutoCAD / BIM', 'Manajemen Proyek Konstruksi', 'Standar Bangunan'],
                'education_requirements' => 'S1 Teknik Sipil.',
                'career_path' => ['Site Engineer', 'Structural Engineer', 'Project Manager', 'Principal Civil Engineer'],
                'growth_outlook' => 'Kebutuhan berkelanjutan pada proyek infrastruktur, gedung komersial, dan pengembangan kawasan.',
                'majors' => ['teknik-sipil'],
            ],
            [
                'slug' => 'dokter-umum',
                'title' => 'Dokter Umum',
                'category' => 'Kesehatan & Medis',
                'description' => 'Memberikan pemeriksaan medis primer, diagnosis penyakit, tatalaksana pengobatan, dan edukasi pencegahan kesehatan kepada pasien.',
                'responsibilities' => ['Melakukan anamnesis dan pemeriksaan fisik', 'Menetapkan diagnosis serta terapi medis', 'Memberikan edukasi kesehatan preventif', 'Merujuk kasus lanjutan ke dokter spesialis'],
                'required_skills' => ['Ilmu Klinis & Diagnostik', 'Komunikasi Empatik', 'Ketelitian Tindakan Medis', 'Pengambilan Keputusan Cepat'],
                'education_requirements' => 'S1 Kedokteran dilanjutkan Pendidikan Profesi Dokter dan Uji Kompetensi.',
                'career_path' => ['Dokter Internship', 'Dokter Umum', 'Dokter Spesialis (PPDS)', 'Konsultan Medis / Direktur Rumah Sakit'],
                'growth_outlook' => 'Profesi esensial dengan kebutuhan pelayanan kesehatan yang tinggi di seluruh wilayah Indonesia.',
                'majors' => ['kedokteran'],
            ],
            [
                'slug' => 'psikolog-konselor',
                'title' => 'Psikolog & Konselor Pendidikan',
                'category' => 'Kesehatan Mental & SDM',
                'description' => 'Membantu individu, siswa, atau keluarga memahami potensi diri, mengelola emosi, serta mengatasi tantangan belajar dan psikologis.',
                'responsibilities' => ['Melakukan asesmen psikologis', 'Memberikan sesi konseling terstruktur', 'Menyusun program pengembangan diri', 'Menjaga kerahasiaan dan etika profesi'],
                'required_skills' => ['Asesmen Psikologi', 'Konseling & Empati', 'Observasi Perilaku', 'Penulisan Laporan Psikologis'],
                'education_requirements' => 'S1 Psikologi (dilanjutkan Pendidikan Profesi Psikolog untuk praktik psikolog klinis/pendidikan).',
                'career_path' => ['Asisten Psikolog / Konselor Sekolah', 'Psikolog Profesi', 'Psikolog Senior', 'Kepala Biro Psikologi / Konsultan'],
                'growth_outlook' => 'Kesadaran kesehatan mental dan bimbingan siswa terus meningkat di sekolah dan perusahaan.',
                'majors' => ['psikologi', 'teknologi-pendidikan'],
            ],
            [
                'slug' => 'hr-talent-specialist',
                'title' => 'HR & Talent Development Specialist',
                'category' => 'SDM & Organisasi',
                'description' => 'Mengelola rekrutmen, pelatihan kompetensi, budaya kerja, dan pengembangan karier karyawan dalam organisasi.',
                'responsibilities' => ['Menyeleksi dan mewawancarai kandidat', 'Merancang program pelatihan karyawan', 'Mengevaluasi kinerja dan kepuasan kerja', 'Mendukung budaya organisasi yang sehat'],
                'required_skills' => ['Wawancara Berbasis Kompetensi', 'Komunikasi Organisasi', 'Analisis SDM', 'Perencanaan Pelatihan'],
                'education_requirements' => 'S1 Psikologi, Manajemen, atau Ilmu Hukum.',
                'career_path' => ['HR Officer', 'HR Specialist', 'HR Business Partner', 'HR Manager / Chief People Officer'],
                'growth_outlook' => 'Dibutuhkan di hampir seluruh perusahaan skala menengah hingga korporasi multinasional.',
                'majors' => ['psikologi', 'manajemen', 'ilmu-hukum'],
            ],
            [
                'slug' => 'brand-visual-designer',
                'title' => 'Brand & Visual Designer',
                'category' => 'Desain & Media Kreatif',
                'description' => 'Membangun identitas visual yang kuat bagi merek melalui logo, sistem grafis, kemasan, dan materi kampanye digital.',
                'responsibilities' => ['Mengembangkan konsep visual merek', 'Menyusun brand guidelines', 'Merancang aset promosi lintas kanal', 'Berkolaborasi dengan tim pemasaran'],
                'required_skills' => ['Desain Grafis & Ilustrasi', 'Tipografi & Warna', 'Konsep Branding', 'Adobe Creative / Figma'],
                'education_requirements' => 'S1 Desain Komunikasi Visual atau Ilmu Komunikasi.',
                'career_path' => ['Junior Graphic Designer', 'Brand Designer', 'Art Director', 'Creative Director'],
                'growth_outlook' => 'Terus berkembang seiring pertumbuhan ekonomi kreatif dan kebutuhan diferensiasi merek digital.',
                'majors' => ['desain-komunikasi-visual', 'ilmu-komunikasi'],
            ],
            [
                'slug' => 'financial-analyst',
                'title' => 'Financial Analyst',
                'category' => 'Keuangan & Bisnis',
                'description' => 'Menganalisis laporan keuangan, proyeksi arus kas, risiko investasi, dan kelayakan bisnis bagi perusahaan maupun investor.',
                'responsibilities' => ['Menyusun model keuangan dan anggaran', 'Mengevaluasi kinerja profitabilitas', 'Memberikan rekomendasi efisiensi biaya', 'Memantau tren ekonomi dan pasar'],
                'required_skills' => ['Analisis Laporan Keuangan', 'Financial Modeling', 'Akuntansi Manajemen', 'Ketelitian Kuantitatif'],
                'education_requirements' => 'S1 Akuntansi, Manajemen Keuangan, atau Ilmu Ekonomi.',
                'career_path' => ['Junior Financial Analyst', 'Financial Analyst', 'Senior Finance Manager', 'Chief Financial Officer (CFO)'],
                'growth_outlook' => 'Prospek solid di perbankan, perusahaan publik, fintech, dan konsultan keuangan.',
                'majors' => ['akuntansi', 'manajemen'],
            ],
            [
                'slug' => 'akuntan-auditor',
                'title' => 'Akuntan & Auditor',
                'category' => 'Keuangan & Bisnis',
                'description' => 'Menyusun serta memeriksa kewajaran laporan keuangan dan memastikan kepatuhan organisasi terhadap standar akuntansi dan pajak.',
                'responsibilities' => ['Menyusun laporan keuangan periodik', 'Melakukan audit kepatuhan dan pengendalian internal', 'Menghitung kewajiban perpajakan', 'Memberikan rekomendasi tata kelola keuangan'],
                'required_skills' => ['Standar Akuntansi (PSAK)', 'Audit Internal/Eksternal', 'Perpajakan', 'Integritas & Ketelitian'],
                'education_requirements' => 'S1 Akuntansi (dapat dilanjutkan sertifikasi profesi Akuntan/CPA).',
                'career_path' => ['Junior Auditor / Staff Accounting', 'Senior Auditor', 'Audit Manager', 'Partner KAP / Controller'],
                'growth_outlook' => 'Kebutuhan profesional keuangan dan audit tetap tinggi di seluruh sektor usaha.',
                'majors' => ['akuntansi'],
            ],
            [
                'slug' => 'digital-marketing-strategist',
                'title' => 'Digital Marketing Strategist',
                'category' => 'Pemasaran & Komunikasi',
                'description' => 'Merancang dan mengoptimalkan strategi pemasaran digital untuk menjangkau audiens secara tepat dan terukur.',
                'responsibilities' => ['Merencanakan kampanye digital lintas kanal', 'Menganalisis konversi dan perilaku audiens', 'Mengelola strategi konten dan SEO', 'Mengukur efektivitas anggaran pemasaran'],
                'required_skills' => ['Strategi Pemasaran', 'Analitik Kampanye', 'Copywriting & Komunikasi', 'Riset Pasar'],
                'education_requirements' => 'S1 Manajemen, Ilmu Komunikasi, atau Sistem Informasi.',
                'career_path' => ['Digital Marketing Executive', 'Digital Marketing Strategist', 'Marketing Manager', 'Head of Growth / CMO'],
                'growth_outlook' => 'Permintaan tinggi di era perdagangan digital dan ekspansi merek lokal maupun global.',
                'majors' => ['manajemen', 'ilmu-komunikasi', 'desain-komunikasi-visual'],
            ],
            [
                'slug' => 'public-relations-specialist',
                'title' => 'Public Relations & Corporate Communication',
                'category' => 'Pemasaran & Komunikasi',
                'description' => 'Membangun dan menjaga citra positif organisasi melalui hubungan media, komunikasi publik, serta manajemen krisis.',
                'responsibilities' => ['Menyusun siaran pers dan narasi korporasi', 'Menjalin hubungan dengan media dan komunitas', 'Mengelola komunikasi saat krisis', 'Menyelenggarakan acara publik'],
                'required_skills' => ['Penulisan Publik', 'Public Speaking', 'Manajemen Relasi Media', 'Strategi Reputasi'],
                'education_requirements' => 'S1 Ilmu Komunikasi atau Manajemen.',
                'career_path' => ['PR Officer', 'PR Specialist', 'Corporate Communication Manager', 'VP Corporate Affairs'],
                'growth_outlook' => 'Dibutuhkan oleh perusahaan, lembaga publik, dan organisasi nirlaba.',
                'majors' => ['ilmu-komunikasi', 'manajemen'],
            ],
            [
                'slug' => 'corporate-legal-counsel',
                'title' => 'Corporate Legal Counsel',
                'category' => 'Hukum & Kepatuhan',
                'description' => 'Meninjau kontrak kerja sama, menjaga kepatuhan regulasi, dan memberikan nasihat hukum bagi operasional perusahaan.',
                'responsibilities' => ['Menyusun dan meninjau perjanjian bisnis', 'Memastikan kepatuhan perizinan dan regulasi', 'Mendampingi penyelesaian sengketa hukum', 'Menyusun kajian risiko hukum'],
                'required_skills' => ['Legal Drafting', 'Analisis Regulasi', 'Negosiasi Hukum', 'Ketelitian Kontrak'],
                'education_requirements' => 'S1 Ilmu Hukum (dapat dilanjutkan profesi Advokat).',
                'career_path' => ['Junior Legal Officer', 'Legal Counsel', 'Senior Legal Manager', 'General Counsel'],
                'growth_outlook' => 'Stabil dan semakin penting seiring kompleksitas regulasi bisnis digital dan korporasi.',
                'majors' => ['ilmu-hukum'],
            ],
            [
                'slug' => 'instructional-edtech-designer',
                'title' => 'Instructional & EdTech Designer',
                'category' => 'Pendidikan & Pembelajaran',
                'description' => 'Merancang pengalaman belajar digital, modul kurikulum interaktif, serta evaluasi pembelajaran berbasis teknologi.',
                'responsibilities' => ['Merancang alur materi pembelajaran', 'Mengembangkan konten e-learning interaktif', 'Mengevaluasi efektivitas program belajar', 'Berkolaborasi dengan pengajar dan tim teknologi'],
                'required_skills' => ['Desain Instruksional', 'Pengelolaan LMS', 'Storyboarding Materi', 'Evaluasi Hasil Belajar'],
                'education_requirements' => 'S1 Teknologi Pendidikan, Psikologi, atau Sistem Informasi.',
                'career_path' => ['Instructional Designer', 'Senior Learning Designer', 'Learning Experience Lead', 'Head of Learning & Development'],
                'growth_outlook' => 'Meningkat pesat di industri EdTech, institusi pendidikan, dan pelatihan korporasi.',
                'majors' => ['teknologi-pendidikan', 'psikologi', 'desain-komunikasi-visual'],
            ],
        ];

        $map = [];
        foreach ($careersData as $c) {
            $majorSlugs = $c['majors'];
            unset($c['majors']);

            $career = Career::updateOrCreate(
                ['slug' => $c['slug']],
                array_merge($c, ['is_active' => true])
            );

            $majorIds = [];
            foreach ($majorSlugs as $slug) {
                if (isset($majors[$slug])) {
                    $majorIds[] = $majors[$slug]->id;
                }
            }
            $career->majors()->syncWithoutDetaching($majorIds);
            $map[$career->slug] = $career;
        }

        return $map;
    }

    private function seedUniversitiesAndPrograms(array $majors): void
    {
        $universities = [
            [
                'slug' => 'universitas-indonesia',
                'name' => 'Universitas Indonesia',
                'short_name' => 'UI',
                'location_city' => 'Depok',
                'location_province' => 'Jawa Barat',
                'type' => 'PTN',
                'description' => 'Perguruan tinggi negeri riset komprehensif di Indonesia dengan beragam rumpun ilmu sains, teknik, kesehatan, dan sosial humaniora. Kunjungi situs resmi untuk informasi jalur masuk dan program studi terkini.',
                'official_website' => 'https://www.ui.ac.id',
                'contact_email' => 'humas-ui@ui.ac.id',
                'programs' => [
                    ['Ilmu Komputer', 'S1', 'Fakultas Ilmu Komputer', 'teknik-informatika'],
                    ['Sistem Informasi', 'S1', 'Fakultas Ilmu Komputer', 'sistem-informasi'],
                    ['Pendidikan Dokter', 'S1', 'Fakultas Kedokteran', 'kedokteran'],
                    ['Psikologi', 'S1', 'Fakultas Psikologi', 'psikologi'],
                    ['Ilmu Hukum', 'S1', 'Fakultas Hukum', 'ilmu-hukum'],
                    ['Akuntansi', 'S1', 'Fakultas Ekonomi dan Bisnis', 'akuntansi'],
                ],
            ],
            [
                'slug' => 'institut-teknologi-bandung',
                'name' => 'Institut Teknologi Bandung',
                'short_name' => 'ITB',
                'location_city' => 'Bandung',
                'location_province' => 'Jawa Barat',
                'type' => 'PTN',
                'description' => 'Perguruan tinggi negeri yang berfokus pada sains, teknik, seni rupa, desain, serta bisnis dan manajemen. Informasi daya tampung dan penerimaan resmi tersedia di laman resmi ITB.',
                'official_website' => 'https://www.itb.ac.id',
                'contact_email' => 'humas@itb.ac.id',
                'programs' => [
                    ['Teknik Informatika', 'S1', 'Sekolah Teknik Elektro dan Informatika', 'teknik-informatika'],
                    ['Teknik Elektro', 'S1', 'Sekolah Teknik Elektro dan Informatika', 'teknik-elektro'],
                    ['Teknik Sipil', 'S1', 'Fakultas Teknik Sipil dan Lingkungan', 'teknik-sipil'],
                    ['Desain Komunikasi Visual', 'S1', 'Fakultas Seni Rupa dan Desain', 'desain-komunikasi-visual'],
                    ['Manajemen', 'S1', 'Sekolah Bisnis dan Manajemen', 'manajemen'],
                ],
            ],
            [
                'slug' => 'universitas-gadjah-mada',
                'name' => 'Universitas Gadjah Mada',
                'short_name' => 'UGM',
                'location_city' => 'Sleman',
                'location_province' => 'DI Yogyakarta',
                'type' => 'PTN',
                'description' => 'Perguruan tinggi negeri unggulan di Yogyakarta dengan spektrum fakultas yang luas mulai dari kedokteran, teknik, psikologi, hukum, hingga ekonomi dan sosial.',
                'official_website' => 'https://ugm.ac.id',
                'contact_email' => 'humas@ugm.ac.id',
                'programs' => [
                    ['Ilmu Komputer', 'S1', 'Fakultas MIPA', 'teknik-informatika'],
                    ['Kedokteran', 'S1', 'Fakultas Kedokteran, Kesehatan Masyarakat, dan Keperawatan', 'kedokteran'],
                    ['Psikologi', 'S1', 'Fakultas Psikologi', 'psikologi'],
                    ['Ilmu Komunikasi', 'S1', 'Fakultas Ilmu Sosial dan Ilmu Politik', 'ilmu-komunikasi'],
                    ['Hukum', 'S1', 'Fakultas Hukum', 'ilmu-hukum'],
                    ['Teknik Sipil', 'S1', 'Fakultas Teknik', 'teknik-sipil'],
                ],
            ],
            [
                'slug' => 'institut-teknologi-sepuluh-nopember',
                'name' => 'Institut Teknologi Sepuluh Nopember',
                'short_name' => 'ITS',
                'location_city' => 'Surabaya',
                'location_province' => 'Jawa Timur',
                'type' => 'PTN',
                'description' => 'Perguruan tinggi negeri berbasis teknologi, kelautan, rekayasa, dan desain di Surabaya dengan ekosistem inovasi industri.',
                'official_website' => 'https://www.its.ac.id',
                'contact_email' => 'humas@its.ac.id',
                'programs' => [
                    ['Teknik Informatika', 'S1', 'FTEIC', 'teknik-informatika'],
                    ['Sistem Informasi', 'S1', 'FTEIC', 'sistem-informasi'],
                    ['Teknik Elektro', 'S1', 'FTEIC', 'teknik-elektro'],
                    ['Teknik Sipil', 'S1', 'FTSPK', 'teknik-sipil'],
                    ['Desain Komunikasi Visual', 'S1', 'FDKBD', 'desain-komunikasi-visual'],
                ],
            ],
            [
                'slug' => 'universitas-padjadjaran',
                'name' => 'Universitas Padjadjaran',
                'short_name' => 'UNPAD',
                'location_city' => 'Sumedang',
                'location_province' => 'Jawa Barat',
                'type' => 'PTN',
                'description' => 'Perguruan tinggi negeri di Jawa Barat yang dikenal kuat pada bidang komunikasi, kedokteran, psikologi, hukum, dan ekonomi.',
                'official_website' => 'https://www.unpad.ac.id',
                'contact_email' => 'humas@unpad.ac.id',
                'programs' => [
                    ['Ilmu Komunikasi', 'S1', 'Fakultas Ilmu Komunikasi', 'ilmu-komunikasi'],
                    ['Kedokteran', 'S1', 'Fakultas Kedokteran', 'kedokteran'],
                    ['Psikologi', 'S1', 'Fakultas Psikologi', 'psikologi'],
                    ['Akuntansi', 'S1', 'Fakultas Ekonomi dan Bisnis', 'akuntansi'],
                    ['Ilmu Hukum', 'S1', 'Fakultas Hukum', 'ilmu-hukum'],
                ],
            ],
            [
                'slug' => 'universitas-pendidikan-indonesia',
                'name' => 'Universitas Pendidikan Indonesia',
                'short_name' => 'UPI',
                'location_city' => 'Bandung',
                'location_province' => 'Jawa Barat',
                'type' => 'PTN',
                'description' => 'Perguruan tinggi negeri yang memiliki kekuatan utama pada ilmu pendidikan, teknologi pembelajaran, serta berbagai program studi non-kependidikan.',
                'official_website' => 'https://www.upi.edu',
                'contact_email' => 'humas@upi.edu',
                'programs' => [
                    ['Teknologi Pendidikan', 'S1', 'Fakultas Ilmu Pendidikan', 'teknologi-pendidikan'],
                    ['Psikologi', 'S1', 'Fakultas Ilmu Pendidikan', 'psikologi'],
                    ['Desain Komunikasi Visual', 'S1', 'FPSD', 'desain-komunikasi-visual'],
                    ['Ilmu Komputer', 'S1', 'FPMIPA', 'teknik-informatika'],
                ],
            ],
            [
                'slug' => 'binus-university',
                'name' => 'Universitas Bina Nusantara',
                'short_name' => 'BINUS',
                'location_city' => 'Jakarta Barat',
                'location_province' => 'DKI Jakarta',
                'type' => 'PTS',
                'description' => 'Perguruan tinggi swasta yang menekankan integrasi kurikulum dengan kebutuhan industri digital, teknologi informasi, desain, dan bisnis.',
                'official_website' => 'https://binus.ac.id',
                'contact_email' => 'infobinus@binus.edu',
                'programs' => [
                    ['Computer Science', 'S1', 'School of Computer Science', 'teknik-informatika'],
                    ['Information Systems', 'S1', 'School of Information Systems', 'sistem-informasi'],
                    ['Visual Communication Design', 'S1', 'School of Design', 'desain-komunikasi-visual'],
                    ['Management', 'S1', 'BINUS Business School', 'manajemen'],
                    ['Accounting', 'S1', 'School of Accounting', 'akuntansi'],
                ],
            ],
            [
                'slug' => 'telkom-university',
                'name' => 'Telkom University',
                'short_name' => 'Tel-U',
                'location_city' => 'Bandung',
                'location_province' => 'Jawa Barat',
                'type' => 'PTS',
                'description' => 'Perguruan tinggi swasta berbasis teknologi informasi, telekomunikasi, rekayasa industri, ekonomi digital, dan industri kreatif.',
                'official_website' => 'https://telkomuniversity.ac.id',
                'contact_email' => 'info@telkomuniversity.ac.id',
                'programs' => [
                    ['Informatika', 'S1', 'Fakultas Informatika', 'teknik-informatika'],
                    ['Sistem Informasi', 'S1', 'Fakultas Rekayasa Industri', 'sistem-informasi'],
                    ['Teknik Elektro', 'S1', 'Fakultas Teknik Elektro', 'teknik-elektro'],
                    ['Desain Komunikasi Visual', 'S1', 'Fakultas Industri Kreatif', 'desain-komunikasi-visual'],
                    ['Ilmu Komunikasi', 'S1', 'Fakultas Komunikasi dan Ilmu Sosial', 'ilmu-komunikasi'],
                ],
            ],
        ];

        foreach ($universities as $uData) {
            $programs = $uData['programs'];
            unset($uData['programs']);

            $univ = University::updateOrCreate(
                ['slug' => $uData['slug']],
                array_merge($uData, ['is_active' => true])
            );

            foreach ($programs as [$progName, $degree, $faculty, $majorSlug]) {
                StudyProgram::updateOrCreate(
                    ['university_id' => $univ->id, 'name' => $progName, 'degree_level' => $degree],
                    [
                        'major_id' => $majors[$majorSlug]->id ?? null,
                        'faculty' => $faculty,
                        'description' => "Program studi {$degree} {$progName} di {$univ->name} ({$faculty}). Silakan merujuk ke laman resmi kampus untuk kurikulum dan persyaratan pendaftaran terbaru.",
                        'official_url' => $univ->official_website,
                        'is_active' => true,
                    ]
                );
            }
        }
    }

    private function seedScholarships(array $majors): void
    {
        $scholarships = [
            [
                'slug' => 'kip-kuliah',
                'name' => 'KIP Kuliah Merdeka',
                'provider' => 'Kemendikbudristek RI',
                'category' => 'Pemerintah',
                'education_level' => 'S1 / D4 / D3',
                'description' => 'Program bantuan biaya pendidikan dari Pemerintah Indonesia bagi lulusan SMA/SMK/MA berpotensi akademik baik yang memiliki keterbatasan ekonomi. Verifikasi jadwal dan ketentuan terbaru pada situs resmi KIP Kuliah.',
                'requirements' => ['Siswa SMA/SMK/MA lulusan tahun berjalan atau maksimal 2 tahun sebelumnya', 'Memiliki NISN, NPSN, dan NIK yang valid', 'Lulus seleksi penerimaan mahasiswa baru di PTN/PTS terakreditasi'],
                'eligibility_criteria' => ['Memenuhi kriteria ekonomi sesuai ketentuan resmi Kemendikbudristek', 'Memiliki potensi akademik yang baik'],
                'benefits' => ['Pembebasan biaya pendidikan/UKT sesuai ketentuan', 'Bantuan biaya hidup bulanan sesuai klaster wilayah'],
                'registration_start' => '2027-02-01',
                'deadline' => '2027-10-31',
                'official_website' => 'https://kip-kuliah.kemdikbud.go.id',
                'status' => 'open',
                'majors' => ['teknik-informatika', 'sistem-informasi', 'kedokteran', 'manajemen', 'akuntansi', 'teknologi-pendidikan'],
            ],
            [
                'slug' => 'beasiswa-unggulan-kemendikbud',
                'name' => 'Beasiswa Unggulan Kemendikbudristek',
                'provider' => 'Kemendikbudristek RI',
                'category' => 'Pemerintah',
                'education_level' => 'S1 / S2 / S3',
                'description' => 'Beasiswa bagi masyarakat berprestasi tingkat nasional atau internasional yang diterima pada perguruan tinggi terakreditasi. Pastikan memeriksa panduan resmi pendaftaran setiap tahunnya.',
                'requirements' => ['Surat penerimaan (LoA) dari perguruan tinggi tujuan', 'Sertifikat prestasi akademik/non-akademik', 'Esai kontribusi pendidikan', 'Sertifikat kemampuan bahasa sesuai ketentuan'],
                'eligibility_criteria' => ['Warga Negara Indonesia berprestasi', 'Memenuhi batas usia dan persyaratan akademik panduan resmi'],
                'benefits' => ['Biaya pendidikan (tuition fee)', 'Biaya hidup bulanan', 'Biaya buku'],
                'registration_start' => '2027-07-01',
                'deadline' => '2027-08-15',
                'official_website' => 'https://beasiswaunggulan.kemdikbud.go.id',
                'status' => 'upcoming',
                'majors' => ['teknik-informatika', 'kedokteran', 'psikologi', 'ilmu-hukum', 'desain-komunikasi-visual'],
            ],
            [
                'slug' => 'beasiswa-indonesia-maju',
                'name' => 'Beasiswa Indonesia Maju (BIM)',
                'provider' => 'Puspresnas / Kemendikbudristek RI',
                'category' => 'Pemerintah',
                'education_level' => 'S1 (Dalam & Luar Negeri)',
                'description' => 'Program pembinaan dan beasiswa bagi peserta didik SMA/SMK/MA berprestasi di ajang talenta nasional maupun internasional yang diakui Puspresnas.',
                'requirements' => ['Prestasi terkurasi pada ajang talenta Puspresnas', 'Rapor SMA/SMK semester berjalan', 'Esai dan rekomendasi sekolah'],
                'eligibility_criteria' => ['Siswa SMA/SMK/MA berprestasi di bidang sains, riset, teknologi, seni, atau olahraga'],
                'benefits' => ['Program persiapan pendaftaran kampus', 'Dukungan biaya pendidikan dan biaya hidup bagi penerima program bergelar'],
                'registration_start' => '2027-03-01',
                'deadline' => '2027-05-31',
                'official_website' => 'https://pusatprestasinasional.kemdikbud.go.id',
                'status' => 'open',
                'majors' => ['teknik-informatika', 'teknik-elektro', 'teknik-sipil', 'desain-komunikasi-visual', 'kedokteran'],
            ],
            [
                'slug' => 'beasiswa-teladan-tanoto',
                'name' => 'Program Beasiswa TELADAN',
                'provider' => 'Tanoto Foundation',
                'category' => 'Swasta',
                'education_level' => 'S1 (Perguruan Tinggi Mitra)',
                'description' => 'Program pengembangan kepemimpinan dan dukungan biaya kuliah bagi mahasiswa S1 berprestasi di universitas mitra Tanoto Foundation di Indonesia.',
                'requirements' => ['Terdaftar sebagai mahasiswa S1 semester 1 di universitas mitra', 'Prestasi akademik dan rekam jejak organisasi/kepemimpinan', 'Mengikuti seleksi administrasi, asesmen daring, dan wawancara'],
                'eligibility_criteria' => ['WNI dengan potensi kepemimpinan kuat dan rekam akademik baik'],
                'benefits' => ['Dukungan biaya kuliah', 'Tunjangan biaya hidup bulanan', 'Pelatihan kepemimpinan terstruktur dan jejaring alumni'],
                'registration_start' => '2027-08-01',
                'deadline' => '2027-09-30',
                'official_website' => 'https://www.tanotofoundation.org',
                'status' => 'upcoming',
                'majors' => ['manajemen', 'teknik-informatika', 'sistem-informasi', 'ilmu-komunikasi', 'psikologi'],
            ],
            [
                'slug' => 'beasiswa-bca-ppti-ppbp',
                'name' => 'Beasiswa Program Pendidikan Bisnis & Perbankan / TI BCA',
                'provider' => 'PT Bank Central Asia Tbk',
                'category' => 'Swasta',
                'education_level' => 'Program Pendidikan Khusus Lulusan SMA/SMK',
                'description' => 'Program beasiswa pendidikan bisnis/perbankan (PPBP) dan teknik informatika (PPTI) bagi lulusan SMA/SMK berprestasi di seluruh Indonesia.',
                'requirements' => ['Siswa kelas 12 atau lulusan SMA/SMK sesuai ketentuan usia', 'Nilai rapor memenuhi standar pendaftaran resmi BCA', 'Mengikuti tes seleksi dan wawancara'],
                'eligibility_criteria' => ['Memiliki minat tinggi pada bidang teknologi informasi atau perbankan/bisnis'],
                'benefits' => ['Bebas biaya pendidikan selama program', 'Uang saku bulanan dan buku pelajaran', 'Fasilitas pembelajaran'],
                'registration_start' => '2027-04-01',
                'deadline' => '2027-09-15',
                'official_website' => 'https://karir.bca.co.id/beasiswa-bca',
                'status' => 'open',
                'majors' => ['teknik-informatika', 'sistem-informasi', 'manajemen', 'akuntansi'],
            ],
            [
                'slug' => 'beasiswa-djarum-plus',
                'name' => 'Djarum Beasiswa Plus',
                'provider' => 'Djarum Foundation',
                'category' => 'Swasta',
                'education_level' => 'S1 / D4 (Mahasiswa Aktif Semester IV)',
                'description' => 'Program beasiswa prestasi sekaligus pelatihan soft skills (kepemimpinan, karakter, dan pengabdian masyarakat) bagi mahasiswa S1/D4 perguruan tinggi mitra.',
                'requirements' => ['Mahasiswa S1/D4 semester IV di perguruan tinggi mitra', 'IPK sesuai syarat resmi pendaftaran', 'Aktif berorganisasi di dalam atau luar kampus'],
                'eligibility_criteria' => ['Mahasiswa berprestasi dengan komitmen pengembangan kepemimpinan'],
                'benefits' => ['Dana beasiswa selama 1 tahun', 'Pelatihan soft skills nasional (Character Building, Leadership Development, Community Empowerment)'],
                'registration_start' => '2027-03-15',
                'deadline' => '2027-05-30',
                'official_website' => 'https://djarumbeasiswaplus.org',
                'status' => 'open',
                'majors' => ['manajemen', 'ilmu-komunikasi', 'teknik-informatika', 'ilmu-hukum', 'teknologi-pendidikan'],
            ],
        ];

        foreach ($scholarships as $sData) {
            $majorSlugs = $sData['majors'];
            unset($sData['majors']);

            $scholarship = Scholarship::updateOrCreate(
                ['slug' => $sData['slug']],
                array_merge($sData, ['last_verified_at' => now()])
            );

            $ids = [];
            foreach ($majorSlugs as $slug) {
                if (isset($majors[$slug])) {
                    $ids[] = $majors[$slug]->id;
                }
            }
            $scholarship->majors()->syncWithoutDetaching($ids);
        }
    }
}
