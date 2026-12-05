<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            UserSeeder::class,
            AssessmentSeeder::class,
            CatalogSeeder::class,
            ExtendedMajorsAndCareersSeeder::class,
            ComprehensiveCareersSeeder::class,
            SampleStudentJourneySeeder::class,
        ]);
    }
}
