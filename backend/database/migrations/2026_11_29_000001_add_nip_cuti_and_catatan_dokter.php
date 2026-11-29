<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('dokter', function (Blueprint $table) {
            if (!Schema::hasColumn('dokter', 'dokter_nip')) {
                $table->string('dokter_nip', 30)->nullable()->unique('uq_dokter_nip')->after('dokter_user_id');
            }
        });

        Schema::table('jadwal', function (Blueprint $table) {
            if (!Schema::hasColumn('jadwal', 'jadwal_keterangan_cuti')) {
                $table->string('jadwal_keterangan_cuti', 255)->nullable()->after('jadwal_status');
            }
        });

        Schema::table('rekam_medis', function (Blueprint $table) {
            if (!Schema::hasColumn('rekam_medis', 'rekam_medis_catatan_dokter')) {
                $table->text('rekam_medis_catatan_dokter')->nullable()->after('rekam_medis_resep_obat');
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('dokter', function (Blueprint $table) {
            if (Schema::hasColumn('dokter', 'dokter_nip')) {
                $table->dropUnique('uq_dokter_nip');
                $table->dropColumn('dokter_nip');
            }
        });

        Schema::table('jadwal', function (Blueprint $table) {
            if (Schema::hasColumn('jadwal', 'jadwal_keterangan_cuti')) {
                $table->dropColumn('jadwal_keterangan_cuti');
            }
        });

        Schema::table('rekam_medis', function (Blueprint $table) {
            if (Schema::hasColumn('rekam_medis', 'rekam_medis_catatan_dokter')) {
                $table->dropColumn('rekam_medis_catatan_dokter');
            }
        });
    }
};
