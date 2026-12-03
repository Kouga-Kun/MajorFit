<?php

namespace Database\Seeders;

use App\Models\StudentProfile;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        User::updateOrCreate(
            ['email' => 'admin@majorfit.id'],
            [
                'name' => 'Administrator MajorFit',
                'password' => Hash::make('AdminMajorFit123!'),
                'role' => User::ROLE_ADMIN,
                'status' => User::STATUS_ACTIVE,
                'email_verified_at' => now(),
            ]
        );

        $budi = User::updateOrCreate(
            ['email' => 'budi.santoso@student.majorfit.id'],
            [
                'name' => 'Budi Santoso',
                'password' => Hash::make('StudentMajorFit123!'),
                'role' => User::ROLE_STUDENT,
                'status' => User::STATUS_ACTIVE,
                'email_verified_at' => now(),
            ]
        );

        StudentProfile::updateOrCreate(
            ['user_id' => $budi->id],
            [
                'education_level' => 'SMA',
                'school_name' => 'SMA Negeri 8 Jakarta',
                'grade_level' => '12',
                'major_track' => 'MIPA',
                'phone' => '081234567890',
                'city' => 'Jakarta Selatan',
                'province' => 'DKI Jakarta',
                'birth_date' => '2009-05-14',
                'target_graduation_year' => 2027,
                'bio' => 'Tertarik pada pengembangan perangkat lunak, analisis data, dan teknologi terapan.',
            ]
        );

        $siti = User::updateOrCreate(
            ['email' => 'siti.rahma@student.majorfit.id'],
            [
                'name' => 'Siti Rahmawati',
                'password' => Hash::make('StudentMajorFit123!'),
                'role' => User::ROLE_STUDENT,
                'status' => User::STATUS_ACTIVE,
                'email_verified_at' => now(),
            ]
        );

        StudentProfile::updateOrCreate(
            ['user_id' => $siti->id],
            [
                'education_level' => 'SMK',
                'school_name' => 'SMK Negeri 4 Bandung',
                'grade_level' => '11',
                'major_track' => 'Rekayasa Perangkat Lunak',
                'phone' => '081298765432',
                'city' => 'Bandung',
                'province' => 'Jawa Barat',
                'birth_date' => '2010-02-22',
                'target_graduation_year' => 2028,
                'bio' => 'Sedang mengeksplorasi jurusan kuliah yang sesuai dengan minat desain digital dan teknologi.',
            ]
        );

        $dimas = User::updateOrCreate(
            ['email' => 'dimas.pratama@student.majorfit.id'],
            [
                'name' => 'Dimas Pratama',
                'password' => Hash::make('StudentMajorFit123!'),
                'role' => User::ROLE_STUDENT,
                'status' => User::STATUS_ACTIVE,
                'email_verified_at' => now(),
            ]
        );

        StudentProfile::updateOrCreate(
            ['user_id' => $dimas->id],
            [
                'education_level' => 'SMA',
                'school_name' => 'SMA Negeri 3 Yogyakarta',
                'grade_level' => '10',
                'major_track' => 'IPS',
                'phone' => '081355667788',
                'city' => 'Yogyakarta',
                'province' => 'DI Yogyakarta',
                'birth_date' => '2011-08-19',
                'target_graduation_year' => 2029,
                'bio' => 'Aktif di organisasi OSIS dan menyukai kegiatan komunikasi serta kewirausahaan.',
            ]
        );
    }
}
