<?php

namespace App\Console\Commands;

use App\Services\PddiktiCsvImportService;
use Illuminate\Console\Command;

class ImportPddiktiCsv extends Command
{
    protected $signature = 'majorfit:import-pddikti
                            {--prodi= : Path ke file program-studi-bersih.csv}
                            {--pt= : Path opsional ke file perguruan-tinggi.csv}';

    protected $description = 'Mengimpor dataset perguruan tinggi dan program studi PDDikti (CSV) ke database MajorFit';

    public function handle(PddiktiCsvImportService $importer): int
    {
        $prodiPath = $this->option('prodi') ?: database_path('data/program-studi-bersih.csv');
        $ptPath = $this->option('pt') ?: database_path('data/perguruan-tinggi.csv');

        if (! is_file($prodiPath)) {
            $this->error("File CSV program studi tidak ditemukan: {$prodiPath}");
            return self::FAILURE;
        }

        $this->info("Memulai import dataset PDDikti dari: {$prodiPath}");
        $start = microtime(true);

        $stats = $importer->import($prodiPath, is_file($ptPath) ? $ptPath : null);
        $elapsed = round(microtime(true) - $start, 2);

        $this->newLine();
        $this->info("Import selesai dalam {$elapsed} detik!");
        $this->table(
            ['Metrik', 'Jumlah'],
            [
                ['Perguruan Tinggi Baru Ditambahkan', number_format($stats['universities_inserted'])],
                ['Total Perguruan Tinggi di Database', number_format($stats['universities_total'])],
                ['Program Studi Baru Ditambahkan', number_format($stats['study_programs_inserted'])],
                ['Program Studi Terhubung ke Katalog Jurusan', number_format($stats['study_programs_linked_to_major'])],
                ['Total Program Studi di Database', number_format($stats['study_programs_total'])],
                ['Total Katalog Jurusan (Majors)', number_format($stats['majors_total'])],
            ]
        );

        return self::SUCCESS;
    }
}
