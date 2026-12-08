# Panduan Membangun Proyek KLINIKU v1.0 dari Nol (1:1 Manual Guide)

Dokumen ini adalah panduan teknis langkah demi langkah (*step-by-step*) untuk membangun ulang proyek **KLINIKU v1.0** secara manual dari nol hingga mencapai kesesuaian fungsional dan kode **1:1** (*identical architecture, database schema, security rules, REST API, Mailables, Docker environment, and Vue SPA wiring*).

> **Prasyarat Sistem Host**:
> - Docker Engine & Docker Compose v2 (`docker compose version`)
> - Git (`git --version`)
> - Node.js `>= 22.18` atau `>= 24.12` & npm (untuk frontend Vue 3)
> - PHP CLI & Composer (opsional di host, atau dapat dijalankan langsung melalui container Docker PHP 8.4)

---

## Tahap 0: Inisialisasi Repositori Root

Buat direktori utama proyek dan file konfigurasi Git di root workspace:

```bash
mkdir kliniku && cd kliniku
git init
```

Buat file `.gitignore`:
```gitignore
.env
deploy.zip
*.pdf
```

---

## Tahap 1: Inisialisasi Backend Laravel 13, Docker & Konfigurasi

### 1.1 Membuat Proyek Laravel 13 & Instalasi Library JWT
Jalankan perintah berikut di root `kliniku/`:

```bash
composer create-project "laravel/laravel:^13.0" backend
cd backend
composer require "firebase/php-jwt:^7.2"
```

### 1.2 Konfigurasi `backend/docker-compose.yml`
Buat file `backend/docker-compose.yml` persis sebagai berikut:

```yaml
name: kliniku

services:
  app:
    image: shinsenter/laravel:php8.4-nginx
    container_name: kliniku
    restart: "no"
    ports:
      - "8080:80"
    volumes:
      - .:/var/www/html
    environment:
      TZ: Asia/Jakarta
      APP_URL: http://localhost:8080
      ASSET_URL: http://localhost:8080
      APP_TIMEZONE: Asia/Jakarta
      LARAVEL_AUTO_MIGRATION: 0
      DB_CONNECTION: mysql
      DB_HOST: db
      DB_PORT: 3306
      DB_DATABASE: ${DB_DATABASE:-kliniku}
      DB_USERNAME: ${DB_USERNAME:-kliniku}
      DB_PASSWORD: ${DB_PASSWORD:-secret}
    depends_on:
      db:
        condition: service_healthy
    networks:
      - backend

  db:
    image: mysql:8.4.11
    container_name: kliniku-db
    restart: "no"
    volumes:
      - db-data:/var/lib/mysql
    environment:
      TZ: Asia/Jakarta
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD:-rootsecret}
      MYSQL_DATABASE: ${DB_DATABASE:-kliniku}
      MYSQL_USER: ${DB_USERNAME:-kliniku}
      MYSQL_PASSWORD: ${DB_PASSWORD:-secret}
    ports:
      - "3306:3306"
    healthcheck:
      test: ["CMD-SHELL", "mysqladmin ping -h localhost --silent"]
      interval: 5s
      timeout: 5s
      retries: 20
      start_period: 10s
    networks:
      - backend

networks:
  backend:

volumes:
  db-data:
```

### 1.3 Konfigurasi `backend/.env` & `backend/.env.example`
Salin konfigurasi environment berikut ke `backend/.env.example` dan `backend/.env` (ganti kredensial SMTP & secret key dengan milik Anda pada environment produksi):

```env
APP_NAME=Laravel
APP_ENV=local
APP_KEY=
APP_DEBUG=true
APP_URL=http://localhost:8080

APP_LOCALE=en
APP_FALLBACK_LOCALE=en
APP_FAKER_LOCALE=en_US

APP_MAINTENANCE_DRIVER=file

BCRYPT_ROUNDS=12

LOG_CHANNEL=stack
LOG_STACK=single
LOG_DEPRECATIONS_CHANNEL=null
LOG_LEVEL=debug

DB_CONNECTION=mysql
DB_HOST=db
DB_PORT=3306
DB_DATABASE=kliniku
DB_USERNAME=kliniku
DB_PASSWORD=secret

SESSION_DRIVER=database
SESSION_LIFETIME=120
SESSION_ENCRYPT=false
SESSION_PATH=/
SESSION_DOMAIN=null

BROADCAST_CONNECTION=log
FILESYSTEM_DISK=local
QUEUE_CONNECTION=database

CACHE_STORE=database

MAIL_MAILER=smtp
MAIL_SCHEME=null
MAIL_HOST=smtp.gmail.com
MAIL_PORT=587
MAIL_USERNAME=lintarkertapati@student.uns.ac.id
MAIL_PASSWORD=wbsuwpicpuccabsl
MAIL_ENCRYPTION=tls
MAIL_FROM_ADDRESS="lintarkertapati@student.uns.ac.id"
MAIL_FROM_NAME="KLINIKU"

RECAPTCHA_SITE_KEY=6LfEiisuAAAAAM1dgo05Kv4IqPwYUF5NTWbDUN9V
RECAPTCHA_SECRET_KEY=6LfEiisuAAAAAEPuGqfaxFfGOtUGHNdZq0djWVkd

JWT_SECRET=qOzfscDArQqhNI8PzEzxNC9I1OwRu/T/mnQO+YY3sco=
JWT_TTL=86400
```

Jalankan container Docker dan bangkitkan `APP_KEY`:
```bash
cd backend
cp .env.example .env
docker compose up -d
docker compose exec app php artisan key:generate
```

### 1.4 Konfigurasi `backend/config/services.php`
Tambahkan key `recaptcha` dan `jwt` di bagian bawah `backend/config/services.php`:

```php
<?php

return [

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

    'recaptcha' => [
        'site_key' => env('RECAPTCHA_SITE_KEY', '6LfEiisuAAAAAM1dgo05Kv4IqPwYUF5NTWbDUN9V'),
        'secret_key' => env('RECAPTCHA_SECRET_KEY', '6LfEiisuAAAAAEPuGqfaxFfGOtUGHNdZq0djWVkd'),
    ],

    'jwt' => [
        'secret' => env('JWT_SECRET', env('APP_KEY')),
        'ttl' => (int) env('JWT_TTL', 86400),
    ],

];
```

### 1.5 Konfigurasi `backend/bootstrap/app.php`
Daftarkan rute API, alias middleware `jwt.auth` & `role`, serta handler exception JSON:

```php
<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'jwt.auth' => \App\Http\Middleware\JwtAuthenticate::class,
            'role' => \App\Http\Middleware\CheckRole::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );
    })->create();
```

---

## Tahap 2: Database Migrations & Eloquent Models (1:1)

### 2.1 Membuat File Migrasi
Pastikan 3 migrasi bawaan Laravel (`0001_01_01_000000_create_users_table.php`, `0001_01_01_000001_create_cache_table.php`, `0001_01_01_000002_create_jobs_table.php`) tetap ada, lalu buat **10 file migrasi domain** berikut di `backend/database/migrations/`:

#### 1) `2026_11_21_000001_create_poli_table.php`
```php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('poli', function (Blueprint $table) {
            $table->unsignedTinyInteger('poli_id')->autoIncrement();
            $table->string('poli_nama', 100)->unique('uq_poli_nama');
            $table->string('poli_keterangan', 255)->nullable();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('poli');
    }
};
```

#### 2) `2026_11_21_000002_create_user_table.php`
```php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('user', function (Blueprint $table) {
            $table->string('user_id', 20)->primary();
            $table->enum('user_role', ['dokter', 'staf', 'pasien']);
            $table->string('user_nama', 150);
            $table->char('user_nik', 16)->unique('uq_user_nik');
            $table->string('user_nowa', 15);
            $table->string('user_email', 100)->nullable()->unique('uq_user_email');
            $table->string('user_password', 255);
            $table->enum('user_status', ['aktif', 'nonaktif'])->default('aktif');
            $table->dateTime('user_createdat')->useCurrent();
            $table->dateTime('user_updatedat')->useCurrent()->useCurrentOnUpdate();

            $table->unique(['user_id', 'user_role'], 'uq_user_idrole');
            $table->index('user_role', 'idx_user_role');
            $table->index('user_nama', 'idx_user_nama');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('user');
    }
};
```

#### 3) `2026_11_21_000003_create_dokter_table.php`
```php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('dokter', function (Blueprint $table) {
            $table->string('dokter_user_id', 20)->primary();
            $table->enum('dokter_role', ['dokter', 'staf', 'pasien'])->default('dokter');
            $table->string('dokter_spesialisasi', 100)->nullable();
            $table->string('dokter_sip', 50)->unique('uq_dokter_sip');
            $table->unsignedSmallInteger('dokter_kuotaharian')->default(25);
            $table->unsignedTinyInteger('dokter_poli_id');

            $table->index('dokter_poli_id', 'idx_dokter_poli');

            $table->foreign(['dokter_user_id', 'dokter_role'], 'fk_dokter_user')
                ->references(['user_id', 'user_role'])
                ->on('user')
                ->onDelete('cascade');

            $table->foreign('dokter_poli_id', 'fk_dokter_poli')
                ->references('poli_id')
                ->on('poli')
                ->onUpdate('cascade');
        });

        DB::statement("ALTER TABLE dokter ADD CONSTRAINT ck_dokter_role CHECK (dokter_role = 'dokter')");
    }

    public function down(): void
    {
        Schema::dropIfExists('dokter');
    }
};
```

#### 4) `2026_11_21_000004_create_staf_table.php`
```php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('staf', function (Blueprint $table) {
            $table->string('staf_user_id', 20)->primary();
            $table->enum('staf_role', ['dokter', 'staf', 'pasien'])->default('staf');
            $table->string('staf_jabatan', 100);
            $table->string('staf_shiftnama', 30);
            $table->time('staf_shiftmulai');
            $table->time('staf_shiftselesai');

            $table->foreign(['staf_user_id', 'staf_role'], 'fk_staf_user')
                ->references(['user_id', 'user_role'])
                ->on('user')
                ->onDelete('cascade');
        });

        DB::statement("ALTER TABLE staf ADD CONSTRAINT ck_staf_role CHECK (staf_role = 'staf')");
    }

    public function down(): void
    {
        Schema::dropIfExists('staf');
    }
};
```

#### 5) `2026_11_21_000005_create_pasien_table.php`
```php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('pasien', function (Blueprint $table) {
            $table->string('pasien_user_id', 20)->primary();
            $table->enum('pasien_role', ['dokter', 'staf', 'pasien'])->default('pasien');
            $table->string('pasien_norm', 20)->unique('uq_pasien_norm');
            $table->enum('pasien_jeniskelamin', ['Laki-laki', 'Perempuan']);
            $table->date('pasien_tgllahir');
            $table->string('pasien_alamat', 255);
            $table->char('pasien_nobpjs', 13)->nullable()->unique('uq_pasien_nobpjs');
            $table->enum('pasien_goldarah', ['A', 'B', 'AB', 'O'])->nullable();
            $table->string('pasien_alergiobat', 255)->nullable();
            $table->unsignedTinyInteger('pasien_poli_id')->nullable();

            $table->index('pasien_poli_id', 'idx_pasien_poli');

            $table->foreign(['pasien_user_id', 'pasien_role'], 'fk_pasien_user')
                ->references(['user_id', 'user_role'])
                ->on('user')
                ->onDelete('cascade');

            $table->foreign('pasien_poli_id', 'fk_pasien_poli')
                ->references('poli_id')
                ->on('poli')
                ->onUpdate('cascade')
                ->nullOnDelete();
        });

        DB::statement("ALTER TABLE pasien ADD CONSTRAINT ck_pasien_role CHECK (pasien_role = 'pasien')");
    }

    public function down(): void
    {
        Schema::dropIfExists('pasien');
    }
};
```

#### 6) `2026_11_21_000006_create_jadwal_table.php`
```php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('jadwal', function (Blueprint $table) {
            $table->increments('jadwal_id');
            $table->string('jadwal_dokter_user_id', 20);
            $table->unsignedTinyInteger('jadwal_hari');
            $table->time('jadwal_jammulai');
            $table->time('jadwal_jamselesai');

            $table->unique(['jadwal_dokter_user_id', 'jadwal_hari', 'jadwal_jammulai'], 'uq_jadwal_dokterharijam');

            $table->foreign('jadwal_dokter_user_id', 'fk_jadwal_dokter')
                ->references('dokter_user_id')
                ->on('dokter')
                ->onUpdate('cascade')
                ->onDelete('cascade');
        });

        DB::statement('ALTER TABLE jadwal ADD CONSTRAINT ck_jadwal_hari CHECK (jadwal_hari BETWEEN 1 AND 7)');
        DB::statement('ALTER TABLE jadwal ADD CONSTRAINT ck_jadwal_jam CHECK (jadwal_jamselesai > jadwal_jammulai)');
    }

    public function down(): void
    {
        Schema::dropIfExists('jadwal');
    }
};
```

#### 7) `2026_11_24_000001_update_jadwal_add_kuota_and_status.php`
```php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('jadwal', function (Blueprint $table) {
            $table->unsignedSmallInteger('jadwal_kuota')->default(25)->after('jadwal_jamselesai');
            $table->enum('jadwal_status', ['aktif', 'cuti', 'tutup'])->default('aktif')->after('jadwal_kuota');
        });
    }

    public function down(): void
    {
        Schema::table('jadwal', function (Blueprint $table) {
            $table->dropColumn(['jadwal_kuota', 'jadwal_status']);
        });
    }
};
```

#### 8) `2026_11_24_000002_create_antrean_table.php`
```php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('antrean', function (Blueprint $table) {
            $table->bigIncrements('antrean_id');
            $table->string('antrean_nomor', 20);
            $table->unsignedInteger('antrean_angka');
            $table->string('antrean_pasien_user_id', 20);
            $table->string('antrean_dokter_user_id', 20);
            $table->unsignedTinyInteger('antrean_poli_id');
            $table->unsignedInteger('antrean_jadwal_id')->nullable();
            $table->date('antrean_tanggal');
            $table->enum('antrean_jenis', ['online', 'walkin'])->default('online');
            $table->enum('antrean_status', [
                'menunggu_checkin',
                'menunggu',
                'dipanggil',
                'sedang_diperiksa',
                'selesai',
                'dilewati',
                'batal',
            ])->default('menunggu_checkin');
            $table->string('antrean_qr_code', 64)->unique('uq_antrean_qr_code');
            $table->timestamp('antrean_waktu_checkin')->nullable();
            $table->timestamp('antrean_waktu_panggil')->nullable();
            $table->timestamp('antrean_waktu_selesai')->nullable();
            $table->unsignedTinyInteger('antrean_panggilan_ke')->default(0);
            $table->text('antrean_catatan')->nullable();
            $table->timestamps();

            $table->foreign('antrean_pasien_user_id', 'fk_antrean_pasien')
                ->references('pasien_user_id')
                ->on('pasien')
                ->onDelete('cascade');

            $table->foreign('antrean_dokter_user_id', 'fk_antrean_dokter')
                ->references('dokter_user_id')
                ->on('dokter')
                ->onDelete('cascade');

            $table->foreign('antrean_poli_id', 'fk_antrean_poli')
                ->references('poli_id')
                ->on('poli')
                ->onDelete('cascade');

            $table->foreign('antrean_jadwal_id', 'fk_antrean_jadwal')
                ->references('jadwal_id')
                ->on('jadwal')
                ->onDelete('set null');

            $table->index(['antrean_poli_id', 'antrean_tanggal', 'antrean_status'], 'idx_antrean_poli_tgl_status');
            $table->index(['antrean_dokter_user_id', 'antrean_tanggal'], 'idx_antrean_dokter_tgl');
            $table->index(['antrean_pasien_user_id', 'antrean_tanggal'], 'idx_antrean_pasien_tgl');
            $table->unique(['antrean_poli_id', 'antrean_tanggal', 'antrean_angka'], 'uq_antrean_poli_tgl_angka');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('antrean');
    }
};
```

#### 9) `2026_11_24_000003_create_rekam_medis_table.php`
```php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('rekam_medis', function (Blueprint $table) {
            $table->bigIncrements('rekam_medis_id');
            $table->unsignedBigInteger('rekam_medis_antrean_id')->nullable()->unique('uq_rm_antrean');
            $table->string('rekam_medis_pasien_user_id', 20);
            $table->string('rekam_medis_dokter_user_id', 20);
            $table->unsignedTinyInteger('rekam_medis_poli_id');
            $table->date('rekam_medis_tanggal');

            $table->text('rekam_medis_keluhan');
            $table->text('rekam_medis_diagnosa');
            $table->text('rekam_medis_tanda_vital')->nullable();
            $table->text('rekam_medis_tindakan')->nullable();
            $table->text('rekam_medis_resep_obat')->nullable();
            $table->timestamps();

            $table->foreign('rekam_medis_antrean_id', 'fk_rm_antrean')
                ->references('antrean_id')
                ->on('antrean')
                ->onDelete('set null');

            $table->foreign('rekam_medis_pasien_user_id', 'fk_rm_pasien')
                ->references('pasien_user_id')
                ->on('pasien')
                ->onDelete('cascade');

            $table->foreign('rekam_medis_dokter_user_id', 'fk_rm_dokter')
                ->references('dokter_user_id')
                ->on('dokter')
                ->onDelete('cascade');

            $table->foreign('rekam_medis_poli_id', 'fk_rm_poli')
                ->references('poli_id')
                ->on('poli')
                ->onDelete('cascade');

            $table->index(['rekam_medis_pasien_user_id', 'rekam_medis_tanggal'], 'idx_rm_pasien_tgl');
            $table->index(['rekam_medis_dokter_user_id', 'rekam_medis_tanggal'], 'idx_rm_dokter_tgl');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('rekam_medis');
    }
};
```

#### 10) `2026_11_29_000001_add_nip_cuti_and_catatan_dokter.php`
```php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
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
```

### 2.2 Membuat 8 Eloquent Models (`backend/app/Models/`)

#### 1) `app/Models/User.php`
```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;

class User extends Authenticatable
{
    use HasFactory, Notifiable;

    protected $table = 'user';
    protected $primaryKey = 'user_id';
    public $incrementing = false;
    protected $keyType = 'string';

    const CREATED_AT = 'user_createdat';
    const UPDATED_AT = 'user_updatedat';

    protected $fillable = [
        'user_id',
        'user_role',
        'user_nama',
        'user_nik',
        'user_nowa',
        'user_email',
        'user_password',
        'user_status',
    ];

    protected $hidden = [
        'user_password',
    ];

    public function getAuthPassword()
    {
        return $this->user_password;
    }

    public function pasien()
    {
        return $this->hasOne(Pasien::class, 'pasien_user_id', 'user_id');
    }

    public function dokter()
    {
        return $this->hasOne(Dokter::class, 'dokter_user_id', 'user_id');
    }

    public function staf()
    {
        return $this->hasOne(Staf::class, 'staf_user_id', 'user_id');
    }
}
```

#### 2) `app/Models/Pasien.php`
```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Pasien extends Model
{
    use HasFactory;

    protected $table = 'pasien';
    protected $primaryKey = 'pasien_user_id';
    public $incrementing = false;
    protected $keyType = 'string';
    public $timestamps = false;

    protected $fillable = [
        'pasien_user_id',
        'pasien_role',
        'pasien_norm',
        'pasien_jeniskelamin',
        'pasien_tgllahir',
        'pasien_alamat',
        'pasien_nobpjs',
        'pasien_goldarah',
        'pasien_alergiobat',
        'pasien_poli_id',
    ];

    public function user()
    {
        return $this->belongsTo(User::class, 'pasien_user_id', 'user_id');
    }

    public function poli()
    {
        return $this->belongsTo(Poli::class, 'pasien_poli_id', 'poli_id');
    }
}
```

#### 3) `app/Models/Dokter.php`
```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Dokter extends Model
{
    use HasFactory;

    protected $table = 'dokter';
    protected $primaryKey = 'dokter_user_id';
    public $incrementing = false;
    protected $keyType = 'string';
    public $timestamps = false;

    protected $fillable = [
        'dokter_user_id',
        'dokter_nip',
        'dokter_role',
        'dokter_spesialisasi',
        'dokter_sip',
        'dokter_kuotaharian',
        'dokter_poli_id',
    ];

    public function user()
    {
        return $this->belongsTo(User::class, 'dokter_user_id', 'user_id');
    }

    public function poli()
    {
        return $this->belongsTo(Poli::class, 'dokter_poli_id', 'poli_id');
    }

    public function jadwals()
    {
        return $this->hasMany(Jadwal::class, 'jadwal_dokter_user_id', 'dokter_user_id');
    }
}
```

#### 4) `app/Models/Staf.php`
```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Staf extends Model
{
    use HasFactory;

    protected $table = 'staf';
    protected $primaryKey = 'staf_user_id';
    public $incrementing = false;
    protected $keyType = 'string';
    public $timestamps = false;

    protected $fillable = [
        'staf_user_id',
        'staf_role',
        'staf_jabatan',
        'staf_shiftnama',
        'staf_shiftmulai',
        'staf_shiftselesai',
    ];

    public function user()
    {
        return $this->belongsTo(User::class, 'staf_user_id', 'user_id');
    }
}
```

#### 5) `app/Models/Poli.php`
```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Poli extends Model
{
    use HasFactory;

    protected $table = 'poli';
    protected $primaryKey = 'poli_id';
    public $timestamps = false;

    protected $fillable = [
        'poli_nama',
        'poli_keterangan',
    ];

    public function dokters()
    {
        return $this->hasMany(Dokter::class, 'dokter_poli_id', 'poli_id');
    }

    public function pasiens()
    {
        return $this->hasMany(Pasien::class, 'pasien_poli_id', 'poli_id');
    }
}
```

#### 6) `app/Models/Jadwal.php`
```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Jadwal extends Model
{
    use HasFactory;

    protected $table = 'jadwal';
    protected $primaryKey = 'jadwal_id';
    public $timestamps = false;

    protected $fillable = [
        'jadwal_dokter_user_id',
        'jadwal_hari',
        'jadwal_jammulai',
        'jadwal_jamselesai',
        'jadwal_kuota',
        'jadwal_status',
        'jadwal_keterangan_cuti',
    ];

    protected $casts = [
        'jadwal_kuota' => 'integer',
        'jadwal_hari' => 'integer',
    ];

    public function dokter()
    {
        return $this->belongsTo(Dokter::class, 'jadwal_dokter_user_id', 'dokter_user_id');
    }

    public function antreans()
    {
        return $this->hasMany(Antrean::class, 'antrean_jadwal_id', 'jadwal_id');
    }
}
```

#### 7) `app/Models/Antrean.php`
```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Antrean extends Model
{
    use HasFactory;

    protected $table = 'antrean';
    protected $primaryKey = 'antrean_id';

    protected $fillable = [
        'antrean_nomor',
        'antrean_angka',
        'antrean_pasien_user_id',
        'antrean_dokter_user_id',
        'antrean_poli_id',
        'antrean_jadwal_id',
        'antrean_tanggal',
        'antrean_jenis',
        'antrean_status',
        'antrean_qr_code',
        'antrean_waktu_checkin',
        'antrean_waktu_panggil',
        'antrean_waktu_selesai',
        'antrean_panggilan_ke',
        'antrean_catatan',
    ];

    protected $casts = [
        'antrean_tanggal' => 'date:Y-m-d',
        'antrean_waktu_checkin' => 'datetime',
        'antrean_waktu_panggil' => 'datetime',
        'antrean_waktu_selesai' => 'datetime',
        'antrean_angka' => 'integer',
        'antrean_panggilan_ke' => 'integer',
    ];

    public function pasien()
    {
        return $this->belongsTo(Pasien::class, 'antrean_pasien_user_id', 'pasien_user_id');
    }

    public function dokter()
    {
        return $this->belongsTo(Dokter::class, 'antrean_dokter_user_id', 'dokter_user_id');
    }

    public function poli()
    {
        return $this->belongsTo(Poli::class, 'antrean_poli_id', 'poli_id');
    }

    public function jadwal()
    {
        return $this->belongsTo(Jadwal::class, 'antrean_jadwal_id', 'jadwal_id');
    }

    public function rekamMedis()
    {
        return $this->hasOne(RekamMedis::class, 'rekam_medis_antrean_id', 'antrean_id');
    }
}
```

#### 8) `app/Models/RekamMedis.php`
```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class RekamMedis extends Model
{
    use HasFactory;

    protected $table = 'rekam_medis';
    protected $primaryKey = 'rekam_medis_id';

    protected $fillable = [
        'rekam_medis_antrean_id',
        'rekam_medis_pasien_user_id',
        'rekam_medis_dokter_user_id',
        'rekam_medis_poli_id',
        'rekam_medis_tanggal',
        'rekam_medis_keluhan',
        'rekam_medis_diagnosa',
        'rekam_medis_tanda_vital',
        'rekam_medis_tindakan',
        'rekam_medis_resep_obat',
        'rekam_medis_catatan_dokter',
    ];

    protected $casts = [
        'rekam_medis_tanggal' => 'date:Y-m-d',
        'rekam_medis_keluhan' => 'encrypted',
        'rekam_medis_diagnosa' => 'encrypted',
        'rekam_medis_tanda_vital' => 'encrypted',
        'rekam_medis_tindakan' => 'encrypted',
        'rekam_medis_resep_obat' => 'encrypted',
        'rekam_medis_catatan_dokter' => 'encrypted',
    ];

    public function antrean()
    {
        return $this->belongsTo(Antrean::class, 'rekam_medis_antrean_id', 'antrean_id');
    }

    public function pasien()
    {
        return $this->belongsTo(Pasien::class, 'rekam_medis_pasien_user_id', 'pasien_user_id');
    }

    public function dokter()
    {
        return $this->belongsTo(Dokter::class, 'rekam_medis_dokter_user_id', 'dokter_user_id');
    }

    public function poli()
    {
        return $this->belongsTo(Poli::class, 'rekam_medis_poli_id', 'poli_id');
    }
}
```

---

## Tahap 3: Middleware, Form Requests, Services & Rate Limiting (1:1)

### 3.1 Middleware (`backend/app/Http/Middleware/`)

#### 1) `app/Http/Middleware/JwtAuthenticate.php`
```php
<?php

namespace App\Http\Middleware;

use App\Services\JwtService;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class JwtAuthenticate
{
    protected JwtService $jwtService;

    public function __construct(JwtService $jwtService)
    {
        $this->jwtService = $jwtService;
    }

    public function handle(Request $request, Closure $next): Response
    {
        $token = $request->bearerToken();

        if (!$token) {
            return response()->json([
                'success' => false,
                'message' => 'Token otentikasi (Bearer token) tidak disertakan. Silakan login terlebih dahulu.',
            ], 401);
        }

        $user = $this->jwtService->getUserFromToken($token);

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Token otentikasi tidak valid atau telah kedaluwarsa. Silakan login kembali.',
            ], 401);
        }

        if ($user->user_status !== 'aktif') {
            return response()->json([
                'success' => false,
                'message' => 'Akun Anda berstatus non-aktif. Silakan hubungi pihak administrasi KLINIKU.',
            ], 403);
        }

        auth()->setUser($user);
        $request->setUserResolver(fn () => $user);

        return $next($request);
    }
}
```

#### 2) `app/Http/Middleware/CheckRole.php`
```php
<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class CheckRole
{
    public function handle(Request $request, Closure $next, ...$roles): Response
    {
        $user = $request->user();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Otentikasi diperlukan. Silakan login terlebih dahulu.',
            ], 401);
        }

        if (!in_array($user->user_role, $roles, true)) {
            return response()->json([
                'success' => false,
                'message' => 'Akses ditolak. Peran Anda (' . $user->user_role . ') tidak memiliki wewenang untuk mengakses sumber daya ini.',
            ], 403);
        }

        return $next($request);
    }
}
```

### 3.2 Form Requests (`backend/app/Http/Requests/`)

#### 1) `app/Http/Requests/RegisterPatientRequest.php`
```php
<?php

namespace App\Http\Requests;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;

class RegisterPatientRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'nik' => [
                'required',
                'string',
                'regex:/^[0-9]{16}$/',
                'unique:user,user_nik',
            ],
            'nama' => [
                'required',
                'string',
                'min:2',
                'max:150',
            ],
            'email' => [
                'required',
                'string',
                'email',
                'max:100',
                'unique:user,user_email',
            ],
            'nowa' => [
                'required',
                'string',
                'min:10',
                'max:15',
                'regex:/^(\+62|62|0)[0-9]{8,13}$/',
            ],
            'password' => [
                'required',
                'string',
                'min:6',
                'max:100',
            ],
            'password_confirmation' => [
                'nullable',
                'same:password',
            ],
            'alamat' => [
                'required',
                'string',
                'min:3',
                'max:255',
            ],
            'jeniskelamin' => [
                'nullable',
                'in:Laki-laki,Perempuan',
            ],
            'tgllahir' => [
                'nullable',
                'date_format:Y-m-d',
            ],
            'nobpjs' => [
                'nullable',
                'digits:13',
                'unique:pasien,pasien_nobpjs',
            ],
            'goldarah' => [
                'nullable',
                'in:A,B,AB,O',
            ],
            'alergiobat' => [
                'nullable',
                'string',
                'max:255',
            ],
            'poli_id' => [
                'nullable',
                'integer',
                'exists:poli,poli_id',
            ],
        ];
    }

    public function messages(): array
    {
        return [
            'nik.required' => 'NIK (Nomor Induk Kependudukan) wajib diisi.',
            'nik.regex' => 'NIK harus berupa 16 digit angka sesuai KTP.',
            'nik.unique' => 'NIK sudah terdaftar dalam sistem KLINIKU. Silakan periksa kembali atau gunakan opsi Login.',
            'nama.required' => 'Nama lengkap wajib diisi.',
            'nama.min' => 'Nama lengkap minimal terdiri dari 2 karakter.',
            'nama.max' => 'Nama lengkap maksimal 150 karakter.',
            'email.required' => 'Alamat email wajib diisi untuk verifikasi OTP.',
            'email.email' => 'Format alamat email tidak valid.',
            'email.unique' => 'Alamat email sudah terdaftar dalam sistem KLINIKU.',
            'nowa.required' => 'Nomor WhatsApp wajib diisi.',
            'nowa.regex' => 'Format nomor WhatsApp tidak valid. Gunakan format yang valid seperti 081234567890.',
            'nowa.min' => 'Nomor WhatsApp minimal 10 digit.',
            'nowa.max' => 'Nomor WhatsApp maksimal 15 digit.',
            'password.required' => 'Password wajib diisi.',
            'password.min' => 'Password minimal terdiri dari 6 karakter.',
            'password_confirmation.same' => 'Konfirmasi password tidak cocok dengan password yang dimasukkan.',
            'alamat.required' => 'Alamat domisili wajib diisi.',
            'alamat.min' => 'Alamat domisili minimal 3 karakter.',
            'alamat.max' => 'Alamat domisili maksimal 255 karakter.',
            'jeniskelamin.in' => 'Jenis kelamin harus salah satu dari: Laki-laki atau Perempuan.',
            'tgllahir.date_format' => 'Format tanggal lahir harus YYYY-MM-DD.',
            'nobpjs.digits' => 'Nomor BPJS / KIS harus terdiri dari tepat 13 digit angka.',
            'nobpjs.unique' => 'Nomor BPJS / KIS sudah terdaftar untuk pasien lain.',
            'goldarah.in' => 'Golongan darah harus A, B, AB, atau O.',
            'poli_id.exists' => 'Poliklinik yang dipilih tidak ditemukan dalam sistem.',
        ];
    }

    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Validasi format atau duplikasi data gagal. Silakan periksa kembali formulir pendaftaran.',
            'errors' => $validator->errors(),
        ], 422));
    }
}
```

#### 2) `app/Http/Requests/LoginRequest.php`
```php
<?php

namespace App\Http\Requests;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;

class LoginRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $token = $this->input('recaptcha_token')
            ?? $this->input('g-recaptcha-response')
            ?? $this->input('captcha_token')
            ?? $this->input('recaptcha');

        if ($token !== null) {
            $this->merge(['recaptcha_token' => $token]);
        }

        if ($this->filled('identifier')) {
            $id = trim((string) $this->input('identifier'));
            if (filter_var($id, FILTER_VALIDATE_EMAIL)) {
                $this->merge(['email' => strtolower($id), 'nik' => null]);
            } else {
                $this->merge(['nik' => $id, 'email' => null]);
            }
        } elseif ($this->filled('nik') && !$this->filled('email')) {
            $rawNik = trim((string) $this->input('nik'));
            if (filter_var($rawNik, FILTER_VALIDATE_EMAIL)) {
                $this->merge(['email' => strtolower($rawNik), 'nik' => null]);
            }
        }

        if ($this->filled('email')) {
            $this->merge(['email' => trim(strtolower((string) $this->input('email')))]);
        }
    }

    public function rules(): array
    {
        return [
            'nik' => [
                'nullable',
                'required_without:email',
                'string',
                'regex:/^[0-9]{16}$/',
            ],
            'email' => [
                'nullable',
                'required_without:nik',
                'string',
                'email',
            ],
            'password' => [
                'required',
                'string',
            ],
            'recaptcha_token' => [
                'required',
                'string',
            ],
        ];
    }

    public function messages(): array
    {
        return [
            'nik.required_without' => 'NIK (untuk pasien) atau Email (untuk dokter/admin) wajib diisi.',
            'nik.regex' => 'NIK harus berupa 16 digit angka sesuai KTP.',
            'email.required_without' => 'Email (untuk dokter/admin) atau NIK (untuk pasien) wajib diisi.',
            'email.email' => 'Format alamat email tidak valid.',
            'password.required' => 'Kata sandi (password) wajib diisi.',
            'recaptcha_token.required' => 'Verifikasi reCAPTCHA ("Saya bukan robot") wajib dicentang.',
        ];
    }

    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Format input data login tidak valid. Silakan periksa kembali NIK/email, password, dan centang reCAPTCHA.',
            'errors' => $validator->errors(),
        ], 422));
    }
}
```

### 3.3 Services (`backend/app/Services/`)

#### 1) `app/Services/JwtService.php`
```php
<?php

namespace App\Services;

use App\Models\User;
use Firebase\JWT\JWT;
use Firebase\JWT\Key;
use Illuminate\Support\Facades\Log;

class JwtService
{
    protected string $secret;
    protected int $ttl;
    protected string $algorithm = 'HS256';

    public function __construct()
    {
        $this->secret = (string) (config('services.jwt.secret') ?: config('app.key', 'default-kliniku-jwt-secret-key-32b'));
        $this->ttl = (int) config('services.jwt.ttl', 86400);
    }

    public function generateToken(User $user, ?int $customTtl = null): string
    {
        $ttl = $customTtl ?: $this->ttl;
        $issuedAt = time();
        $expiresAt = $issuedAt + $ttl;

        $payload = [
            'iss' => 'KLINIKU',
            'sub' => $user->user_id,
            'user_id' => $user->user_id,
            'nik' => $user->user_nik,
            'role' => $user->user_role,
            'nama' => $user->user_nama,
            'iat' => $issuedAt,
            'exp' => $expiresAt,
        ];

        return JWT::encode($payload, $this->secret, $this->algorithm);
    }

    public function decodeToken(string $token): ?array
    {
        try {
            $decoded = JWT::decode($token, new Key($this->secret, $this->algorithm));
            return (array) $decoded;
        } catch (\Throwable $e) {
            Log::debug('JWT decode failed: ' . $e->getMessage());
            return null;
        }
    }

    public function getUserFromToken(string $token): ?User
    {
        $payload = $this->decodeToken($token);

        if (!$payload || empty($payload['sub'])) {
            return null;
        }

        return User::with(['pasien.poli', 'dokter.poli', 'staf'])->find($payload['sub']);
    }

    public function getTtl(): int
    {
        return $this->ttl;
    }
}
```

#### 2) `app/Services/RecaptchaService.php`
```php
<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class RecaptchaService
{
    protected string $secretKey;
    protected string $verifyUrl = 'https://www.google.com/recaptcha/api/siteverify';

    public function __construct()
    {
        $this->secretKey = config('services.recaptcha.secret_key', '6LfEiisuAAAAAEPuGqfaxFfGOtUGHNdZq0djWVkd');
    }

    public function verify(?string $token, ?string $ip = null): bool
    {
        if (empty($token)) {
            return false;
        }

        if (app()->environment('testing', 'local') && in_array($token, ['test-valid-token', 'passthrough-token', 'valid-recaptcha-token'], true)) {
            return true;
        }

        try {
            $response = Http::asForm()->timeout(6)->post($this->verifyUrl, [
                'secret' => $this->secretKey,
                'response' => $token,
                'remoteip' => $ip,
            ]);

            if ($response->successful()) {
                $body = $response->json();
                return (bool) ($body['success'] ?? false);
            }

            Log::warning('Google reCAPTCHA verification failed HTTP status', [
                'status' => $response->status(),
                'body' => $response->body(),
            ]);

            return false;
        } catch (\Throwable $e) {
            Log::error('Exception during reCAPTCHA verification: ' . $e->getMessage());
            return false;
        }
    }
}
```

#### 3) `app/Services/QuotaEngineService.php`
```php
<?php

namespace App\Services;

use App\Models\Antrean;
use App\Models\Dokter;
use App\Models\Jadwal;
use App\Models\Poli;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class QuotaEngineService
{
    public function isDateAllowed(string $date): array
    {
        $targetDate = Carbon::parse($date)->startOfDay();
        $today = Carbon::today();
        $maxDate = Carbon::today()->addDays(7);

        if ($targetDate->lt($today)) {
            return [
                'allowed' => false,
                'message' => 'Tanggal periksa tidak boleh di masa lampau.',
            ];
        }

        if ($targetDate->gt($maxDate)) {
            return [
                'allowed' => false,
                'message' => 'Pemesanan online hanya dapat dilakukan maksimal H-7 (7 hari ke depan).',
            ];
        }

        return [
            'allowed' => true,
            'message' => 'Tanggal berada dalam rentang pemesanan yang diizinkan (H-7 s/d Hari H).',
        ];
    }

    public function getDayName(int $dayOfWeekIso): string
    {
        $days = [
            1 => 'Senin',
            2 => 'Selasa',
            3 => 'Rabu',
            4 => 'Kamis',
            5 => 'Jumat',
            6 => 'Sabtu',
            7 => 'Minggu',
        ];

        return $days[$dayOfWeekIso] ?? 'Senin';
    }

    public function getDoctorQuotaStatus(string $dokterUserId, string $tanggal, bool $lockForBooking = false): array
    {
        $targetCarbon = Carbon::parse($tanggal);
        $dayOfWeek = $targetCarbon->dayOfWeekIso;

        $dokter = Dokter::with(['poli', 'user'])->find($dokterUserId);

        if (!$dokter) {
            return [
                'available' => false,
                'message' => 'Data dokter tidak ditemukan dalam sistem.',
            ];
        }

        $jadwalQuery = Jadwal::where('jadwal_dokter_user_id', $dokterUserId)
            ->where('jadwal_hari', $dayOfWeek);

        if ($lockForBooking) {
            // Deterministic row choice + row lock: every booking path for this
            // doctor/date must wait here, so quota checks run one at a time.
            $jadwalQuery->orderBy('jadwal_id')->lockForUpdate();
        }

        $jadwal = $jadwalQuery->first();

        if (!$jadwal) {
            return [
                'available' => false,
                'message' => "Dokter {$dokter->user->user_nama} tidak memiliki jadwal praktik pada hari " . $this->getDayName($dayOfWeek) . ".",
                'dokter' => $dokter,
            ];
        }

        if ($jadwal->jadwal_status !== 'aktif') {
            return [
                'available' => false,
                'message' => "Jadwal praktik dokter sedang berstatus {$jadwal->jadwal_status} pada hari " . $this->getDayName($dayOfWeek) . ".",
                'dokter' => $dokter,
                'jadwal' => $jadwal,
            ];
        }

        $maxQuota = $jadwal->jadwal_kuota ?: ($dokter->dokter_kuotaharian ?: 25);

        $bookedQuery = Antrean::where('antrean_dokter_user_id', $dokterUserId)
            ->where('antrean_tanggal', $tanggal)
            ->where('antrean_status', '!=', 'batal');

        if ($lockForBooking) {
            // Locking read: reads the latest committed rows (bypassing the
            // transaction snapshot) and blocks concurrent inserts into this range.
            $bookedQuery->lockForUpdate();
        }

        $bookedCount = $bookedQuery->count();

        $remaining = max(0, $maxQuota - $bookedCount);
        $isAvailable = $remaining > 0;

        return [
            'available' => $isAvailable,
            'max_quota' => $maxQuota,
            'booked' => $bookedCount,
            'remaining' => $remaining,
            'message' => $isAvailable
                ? "Kuota periksa tersedia ({$remaining} slot tersisa dari kuota {$maxQuota})."
                : "Kuota dokter untuk tanggal ini telah penuh ({$bookedCount}/{$maxQuota}). Silakan pilih hari atau dokter lain.",
            'dokter' => $dokter,
            'jadwal' => $jadwal,
        ];
    }

    public function getPoliPrefix(int $poliId): string
    {
        $prefixes = [
            1 => 'UM',
            2 => 'GER',
            3 => 'KIA',
            4 => 'GIG',
            5 => 'KND',
        ];

        return $prefixes[$poliId] ?? 'A';
    }

    public function allocateQueueNumber(int $poliId, string $tanggal): array
    {
        $prefix = $this->getPoliPrefix($poliId);

        $latest = Antrean::where('antrean_poli_id', $poliId)
            ->where('antrean_tanggal', $tanggal)
            ->lockForUpdate()
            ->max('antrean_angka');

        $nextNumber = ($latest ?? 0) + 1;
        $queueCode = sprintf('%s-%03d', $prefix, $nextNumber);

        return [
            'antrean_nomor' => $queueCode,
            'antrean_angka' => $nextNumber,
        ];
    }

    public function generateQrCodeToken(): string
    {
        return 'KLN-QR-' . strtoupper(bin2hex(random_bytes(16)));
    }
}
```

### 3.4 Rate Limiters (`app/Providers/AppServiceProvider.php`)
```php
<?php

namespace App\Providers;

use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use Illuminate\Support\Str;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        RateLimiter::for('api', function (Request $request) {
            $key = $request->user()?->user_id ?: $request->ip();
            return Limit::perMinute(60)->by($key)->response(function (Request $request, array $headers) {
                return response()->json([
                    'success' => false,
                    'message' => 'Terlalu banyak permintaan (Too Many Requests). Batas kuota request API terlampaui.',
                ], 429, $headers);
            });
        });

        RateLimiter::for('login', function (Request $request) {
            $loginId = trim((string) ($request->input('identifier') ?? $request->input('email') ?? $request->input('nik', '')));
            $key = Str::transliterate(Str::lower($loginId)) . '|' . $request->ip();
            return Limit::perMinute(5)->by($key)->response(function (Request $request, array $headers) {
                return response()->json([
                    'success' => false,
                    'message' => 'Terlalu banyak percobaan login gagal. Demi keamanan, silakan tunggu 1 menit sebelum mencoba kembali.',
                ], 429, $headers);
            });
        });

        RateLimiter::for('otp', function (Request $request) {
            $key = 'otp_verify|' . $request->ip();
            return Limit::perMinute(5)->by($key)->response(function (Request $request, array $headers) {
                return response()->json([
                    'success' => false,
                    'message' => 'Terlalu banyak percobaan verifikasi kode OTP. Silakan tunggu 1 menit sebelum mencoba kembali.',
                ], 429, $headers);
            });
        });

        RateLimiter::for('otp_resend', function (Request $request) {
            $key = 'otp_resend|' . $request->ip();
            return Limit::perMinute(3)->by($key)->response(function (Request $request, array $headers) {
                return response()->json([
                    'success' => false,
                    'message' => 'Terlalu banyak permintaan kirim ulang kode OTP. Silakan tunggu 1 menit sebelum mencoba kembali.',
                ], 429, $headers);
            });
        });
    }
}
```

---

## Tahap 4: Mailables & Template Email Blade (SMTP Gmail)

### 4.1 Mailables (`backend/app/Mail/`)

#### 1) `app/Mail/OtpMail.php`
```php
<?php

namespace App\Mail;

use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

class OtpMail extends Mailable
{
    use Queueable, SerializesModels;

    public string $userName;
    public string $otpCode;
    public int $expiresInMinutes;

    public function __construct(string $userName, string $otpCode, int $expiresInSeconds = 300)
    {
        $this->userName = $userName;
        $this->otpCode = $otpCode;
        $this->expiresInMinutes = (int) ceil($expiresInSeconds / 60);
    }

    public function envelope(): Envelope
    {
        return new Envelope(
            subject: "[KLINIKU] Kode OTP Verifikasi Masuk: {$this->otpCode}",
        );
    }

    public function content(): Content
    {
        return new Content(
            view: 'emails.otp',
        );
    }

    public function attachments(): array
    {
        return [];
    }
}
```

#### 2) `app/Mail/BookingConfirmedMail.php`
```php
<?php

namespace App\Mail;

use App\Models\Antrean;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

class BookingConfirmedMail extends Mailable
{
    use Queueable, SerializesModels;

    public Antrean $antrean;

    public function __construct(Antrean $antrean)
    {
        $this->antrean = $antrean;
    }

    public function envelope(): Envelope
    {
        return new Envelope(
            subject: 'Konfirmasi E-Tiket Janji Temu KLINIKU — ' . $this->antrean->antrean_nomor,
        );
    }

    public function content(): Content
    {
        return new Content(
            view: 'emails.booking_confirmed',
        );
    }

    public function attachments(): array
    {
        return [];
    }
}
```

#### 3) `app/Mail/QueueCalledMail.php`
```php
<?php

namespace App\Mail;

use App\Models\Antrean;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

class QueueCalledMail extends Mailable
{
    use Queueable, SerializesModels;

    public Antrean $antrean;

    public function __construct(Antrean $antrean)
    {
        $this->antrean = $antrean;
    }

    public function envelope(): Envelope
    {
        return new Envelope(
            subject: 'Panggilan Antrean KLINIKU — ' . $this->antrean->antrean_nomor . ' Dipanggil!',
        );
    }

    public function content(): Content
    {
        return new Content(
            view: 'emails.queue_called',
        );
    }

    public function attachments(): array
    {
        return [];
    }
}
```

### 4.2 Template HTML Email (`backend/resources/views/emails/`)

#### 1) `resources/views/emails/otp.blade.php`
```html
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Kode OTP Verifikasi KLINIKU</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; background-color: #f8fafc; margin: 0; padding: 0; color: #1e293b; }
    .container { max-width: 560px; margin: 30px auto; background: #ffffff; border-radius: 12px; overflow: hidden; box-shadow: 0 4px 6px -1px rgba(0,0,0,0.05); border: 1px solid #e2e8f0; }
    .header { background: #059669; color: #ffffff; padding: 24px 30px; text-align: center; }
    .header h1 { margin: 0; font-size: 24px; font-weight: 700; }
    .header p { margin: 4px 0 0; font-size: 13px; color: #d1fae5; }
    .content { padding: 32px 30px; }
    .greeting { font-size: 16px; font-weight: 600; margin-bottom: 12px; color: #0f172a; }
    .message { font-size: 14px; line-height: 1.6; color: #475569; margin-bottom: 24px; }
    .otp-box { background: #ecfdf5; border: 2px dashed #059669; border-radius: 10px; padding: 18px 20px; text-align: center; margin: 24px 0; }
    .otp-code { font-size: 32px; font-weight: 800; letter-spacing: 8px; color: #065f46; font-family: Consolas, monospace; }
    .otp-expiry { font-size: 12px; color: #047857; margin-top: 6px; font-weight: 500; }
    .warning { background: #fffbeb; border-left: 4px solid #f59e0b; padding: 12px 16px; font-size: 12px; color: #92400e; border-radius: 4px; margin-bottom: 24px; line-height: 1.5; }
    .footer { background: #f1f5f9; padding: 20px 30px; text-align: center; font-size: 12px; color: #64748b; border-top: 1px solid #e2e8f0; }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>🏥 KLINIKU</h1>
      <p>Sistem Layanan Kesehatan Terintegrasi</p>
    </div>
    <div class="content">
      <div class="greeting">Halo, {{ $userName }}!</div>
      <p class="message">Kami menerima permintaan masuk (*login*) ke akun KLINIKU Anda. Silakan gunakan kode One-Time Password (OTP) 6 digit di bawah ini:</p>
      <div class="otp-box">
        <div class="otp-code">{{ $otpCode }}</div>
        <div class="otp-expiry">⏳ Berlaku selama {{ $expiresInMinutes }} menit</div>
      </div>
      <div class="warning"><strong>PENTING:</strong> Jangan berikan kode OTP ini kepada siapa pun, termasuk pihak yang mengatasnamakan staf atau dokter KLINIKU.</div>
      <p class="message" style="margin-bottom: 0;">Terima kasih telah mempercayakan layanan kesehatan Anda bersama <strong>KLINIKU</strong>.</p>
    </div>
    <div class="footer">&copy; {{ date('Y') }} KLINIKU Healthcare System. Email otomatis, mohon untuk tidak membalas.</div>
  </div>
</body>
</html>
```

#### 2) `resources/views/emails/booking_confirmed.blade.php`
```html
<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>E-Tiket Janji Temu KLINIKU</title>
    <style>
        body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; background-color: #f1f5f9; margin: 0; padding: 20px; color: #1e293b; }
        .card { max-width: 580px; margin: 0 auto; background: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 6px -1px rgb(0 0 0 / 0.1); border: 1px solid #e2e8f0; }
        .header { background: linear-gradient(135deg, #059669 0%, #10b981 100%); padding: 28px 24px; text-align: center; color: #ffffff; }
        .header h1 { margin: 0; font-size: 22px; font-weight: 800; }
        .header p { margin: 6px 0 0; font-size: 13px; opacity: 0.9; }
        .content { padding: 28px 24px; }
        .ticket-box { background: #f8fafc; border: 2px dashed #cbd5e1; border-radius: 12px; padding: 20px; text-align: center; margin: 20px 0; }
        .ticket-label { font-size: 12px; font-weight: 700; color: #64748b; text-transform: uppercase; letter-spacing: 1px; }
        .ticket-number { font-size: 38px; font-weight: 900; color: #059669; margin: 8px 0; font-family: monospace; letter-spacing: 2px; }
        .qr-box { display: inline-block; background: #0f172a; color: #38bdf8; padding: 6px 14px; border-radius: 6px; font-family: monospace; font-size: 13px; font-weight: bold; margin-top: 6px; }
        .detail-table { width: 100%; border-collapse: collapse; margin: 16px 0; font-size: 13px; }
        .detail-table td { padding: 8px 4px; border-bottom: 1px solid #f1f5f9; }
        .detail-table td.label { color: #64748b; font-weight: 600; width: 38%; }
        .detail-table td.value { color: #0f172a; font-weight: 700; }
        .alert-box { background: #eff6ff; border-left: 4px solid #3b82f6; padding: 12px 16px; border-radius: 6px; font-size: 12px; color: #1e40af; margin-top: 20px; }
        .footer { background: #f8fafc; padding: 16px 24px; text-align: center; font-size: 11px; color: #94a3b8; border-top: 1px solid #e2e8f0; }
    </style>
</head>
<body>
    <div class="card">
        <div class="header">
            <h1>🏥 KLINIKU — E-Tiket Janji Temu</h1>
            <p>Konfirmasi Pemesanan Antrean Rawat Jalan Online</p>
        </div>
        <div class="content">
            <p>Halo, <strong>{{ $antrean->pasien->user->user_nama ?? 'Pasien' }}</strong>,</p>
            <p>Pemesanan janji temu Anda telah berhasil dikonfirmasi oleh sistem KLINIKU. Simpan tiket ini untuk verifikasi saat tiba di klinik.</p>
            <div class="ticket-box">
                <div class="ticket-label">Nomor Antrean Anda</div>
                <div class="ticket-number">{{ $antrean->antrean_nomor }}</div>
                <div>Kode Verifikasi QR Check-in:</div>
                <div class="qr-box">{{ $antrean->antrean_qr_code }}</div>
            </div>
            <table class="detail-table">
                <tr><td class="label">Nomor Rekam Medis:</td><td class="value">{{ $antrean->pasien->pasien_norm ?? '-' }}</td></tr>
                <tr><td class="label">Poliklinik Tujuan:</td><td class="value">{{ $antrean->poli->poli_nama ?? '-' }}</td></tr>
                <tr><td class="label">Dokter Pemeriksa:</td><td class="value">{{ $antrean->dokter->user->user_nama ?? '-' }}</td></tr>
                <tr><td class="label">Tanggal Kunjungan:</td><td class="value">{{ \Carbon\Carbon::parse($antrean->antrean_tanggal)->translatedFormat('l, d F Y') }}</td></tr>
                <tr>
                    <td class="label">Jam Praktik Dokter:</td>
                    <td class="value">
                        @if($antrean->jadwal)
                            {{ substr($antrean->jadwal->jadwal_jammulai, 0, 5) }} - {{ substr($antrean->jadwal->jadwal_jamselesai, 0, 5) }} WIB
                        @else
                            Sesuai Jadwal Poli
                        @endif
                    </td>
                </tr>
                <tr><td class="label">Status Tiket:</td><td class="value" style="color: #0284c7;">{{ strtoupper(str_replace('_', ' ', $antrean->antrean_status)) }}</td></tr>
            </table>
            <div class="alert-box">
                <strong>💡 Petunjuk Kedatangan:</strong>
                <ol style="margin: 6px 0 0; padding-left: 18px; line-height: 1.5;">
                    <li>Datanglah setidaknya 15 menit sebelum jam praktik dimulai.</li>
                    <li>Tunjukkan kode QR di atas kepada staf loket klinik untuk melakukan <strong>Check-in</strong> kedatangan.</li>
                    <li>Pantau giliran antrean Anda secara langsung di menu <em>Live Queue Tracker</em> pada situs web KLINIKU.</li>
                </ol>
            </div>
        </div>
        <div class="footer">Klinik Pratama Medika — Sistem Antrean & Janji Temu Mandiri KLINIKU<br>Surakarta, Jawa Tengah. Email otomatis, mohon tidak membalas email ini.</div>
    </div>
</body>
</html>
```

#### 3) `resources/views/emails/queue_called.blade.php`
```html
<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Panggilan Antrean KLINIKU</title>
    <style>
        body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #f0fdf4; color: #1f2937; margin: 0; padding: 24px; }
        .container { max-width: 580px; margin: 0 auto; background: #ffffff; border-radius: 16px; overflow: hidden; border: 1px solid #bbf7d0; }
        .header { background: linear-gradient(135deg, #16a34a, #15803d); padding: 28px 24px; text-align: center; color: #ffffff; }
        .header h1 { margin: 0; font-size: 26px; }
        .header p { margin: 6px 0 0; font-size: 14px; opacity: 0.95; }
        .callout-box { background-color: #fef2f2; border: 2px dashed #ef4444; border-radius: 12px; text-align: center; padding: 20px; margin: 24px; }
        .queue-number { font-size: 44px; font-weight: 800; color: #dc2626; margin: 8px 0; letter-spacing: 2px; }
        .callout-title { font-size: 15px; font-weight: 600; color: #991b1b; text-transform: uppercase; }
        .content { padding: 0 24px 24px; }
        .detail-card { background: #f8fafc; border-radius: 10px; padding: 16px; margin-bottom: 20px; }
        .detail-row { display: flex; justify-content: space-between; padding: 8px 0; border-bottom: 1px solid #e2e8f0; font-size: 14px; }
        .detail-row:last-child { border-bottom: none; }
        .label { color: #64748b; }
        .value { font-weight: 600; color: #0f172a; }
        .instructions { background: #eff6ff; border-left: 4px solid #3b82f6; padding: 14px; border-radius: 6px; font-size: 13px; color: #1e3a8a; line-height: 1.5; }
        .footer { background: #f8fafc; text-align: center; padding: 16px; font-size: 12px; color: #94a3b8; border-top: 1px solid #e2e8f0; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header"><h1>KLINIKU</h1><p>Sistem Antrean & Layanan Poliklinik Terpadu</p></div>
        <div class="callout-box">
            <div class="callout-title">GILIRAN ANDA SEDANG DIPANGGIL!</div>
            <div class="queue-number">{{ $antrean->antrean_nomor }}</div>
            <p style="margin: 0; font-size: 14px; color: #7f1d1d; font-weight: 500;">Panggilan ke-{{ $antrean->antrean_panggilan_ke }} • Segera masuki ruang periksa</p>
        </div>
        <div class="content">
            <div class="detail-card">
                <div class="detail-row"><span class="label">Nama Pasien</span><span class="value">{{ $antrean->pasien->user->user_nama ?? 'Pasien' }}</span></div>
                <div class="detail-row"><span class="label">Poliklinik Tujuan</span><span class="value">{{ $antrean->poli->poli_nama ?? '-' }}</span></div>
                <div class="detail-row"><span class="label">Dokter Pemeriksa</span><span class="value">{{ $antrean->dokter->user->user_nama ?? '-' }}</span></div>
                <div class="detail-row"><span class="label">Waktu Panggilan</span><span class="value">{{ optional($antrean->antrean_waktu_panggil)->format('H:i:s') ?? date('H:i:s') }} WIB</span></div>
            </div>
            <div class="instructions">
                <strong>Instruksi Penting:</strong>
                <ul style="margin: 6px 0 0; padding-left: 18px;">
                    <li>Silakan langsung menuju ke pintu poliklinik <strong>{{ $antrean->poli->poli_nama ?? 'Poliklinik' }}</strong>.</li>
                    <li>Tunjukkan E-Tiket atau sebutkan nomor antrean Anda kepada dokter/perawat.</li>
                    <li>Jika Anda tidak hadir dalam 3 kali panggilan, nomor antrean Anda akan dilewati oleh sistem.</li>
                </ul>
            </div>
        </div>
        <div class="footer">&copy; 2026 KLINIKU — Pengganti Notifikasi WhatsApp melalui Layanan SMTP Email Resmi.</div>
    </div>
</body>
</html>
```

---

## Tahap 5: Seluruh 10 API Controllers & Routing (1:1)

### 5.1 Controllers (`backend/app/Http/Controllers/Api/`)

#### 1) RegisterController
`backend/app/Http/Controllers/Api/RegisterController.php`
```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\RegisterPatientRequest;
use App\Models\Pasien;
use App\Models\Poli;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;

class RegisterController extends Controller
{
    /**
     * Handle patient registration.
     */
    public function register(RegisterPatientRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $nikDetails = self::parseNikDetails($validated['nik']);

        // Determine gender and birth date (use input if provided, otherwise auto-derive from NIK)
        $gender = $validated['jeniskelamin'] ?? ($nikDetails['gender'] ?? 'Laki-laki');
        $birthDate = $validated['tgllahir'] ?? ($nikDetails['birth_date'] ?? date('Y-m-d'));

        // Normalize WhatsApp phone number
        $nowa = preg_replace('/[^0-9]/', '', $validated['nowa']);
        if (str_starts_with($nowa, '62')) {
            $nowa = '0' . substr($nowa, 2);
        }

        try {
            $result = DB::transaction(function () use ($validated, $gender, $birthDate, $nowa) {
                // Generate next user_id (USR-PAS-XXXX)
                $latestUser = User::where('user_id', 'LIKE', 'USR-PAS-%')
                    ->orderByRaw('CAST(SUBSTRING(user_id, 9) AS UNSIGNED) DESC')
                    ->lockForUpdate()
                    ->first();

                $nextUserSeq = 1;
                if ($latestUser) {
                    $nextUserSeq = ((int) substr($latestUser->user_id, 8)) + 1;
                }
                $userId = sprintf('USR-PAS-%04d', $nextUserSeq);

                // Generate next Medical Record number (RM-YYYY-XXXX)
                $currentYear = date('Y');
                $latestPasien = Pasien::where('pasien_norm', 'LIKE', "RM-{$currentYear}-%")
                    ->orderByRaw('CAST(SUBSTRING(pasien_norm, 9) AS UNSIGNED) DESC')
                    ->lockForUpdate()
                    ->first();

                $nextRmSeq = 1;
                if ($latestPasien) {
                    $nextRmSeq = ((int) substr($latestPasien->pasien_norm, 8)) + 1;
                }
                $norm = sprintf('RM-%s-%04d', $currentYear, $nextRmSeq);

                // Create master user record
                $user = User::create([
                    'user_id' => $userId,
                    'user_role' => 'pasien',
                    'user_nama' => trim($validated['nama']),
                    'user_nik' => $validated['nik'],
                    'user_nowa' => $nowa,
                    'user_email' => strtolower(trim($validated['email'])),
                    'user_password' => Hash::make($validated['password']),
                    'user_status' => 'aktif',
                ]);

                // Create patient profile record
                $pasien = Pasien::create([
                    'pasien_user_id' => $userId,
                    'pasien_role' => 'pasien',
                    'pasien_norm' => $norm,
                    'pasien_jeniskelamin' => $gender,
                    'pasien_tgllahir' => $birthDate,
                    'pasien_alamat' => trim($validated['alamat']),
                    'pasien_nobpjs' => !empty($validated['nobpjs']) ? $validated['nobpjs'] : null,
                    'pasien_goldarah' => !empty($validated['goldarah']) ? $validated['goldarah'] : null,
                    'pasien_alergiobat' => !empty($validated['alergiobat']) ? trim($validated['alergiobat']) : null,
                    'pasien_poli_id' => !empty($validated['poli_id']) ? (int) $validated['poli_id'] : null,
                ]);

                return [$user, $pasien];
            });

            /** @var User $user */
            /** @var Pasien $pasien */
            [$user, $pasien] = $result;
            $pasien->load('poli');

            return response()->json([
                'success' => true,
                'message' => 'Pendaftaran akun pasien berhasil! Nomor Rekam Medis (RM) telah dibuat. Silakan melanjutkan ke halaman login.',
                'data' => [
                    'user_id' => $user->user_id,
                    'user_role' => $user->user_role,
                    'user_nama' => $user->user_nama,
                    'user_nik' => $user->user_nik,
                    'user_nowa' => $user->user_nowa,
                    'user_email' => $user->user_email,
                    'pasien_norm' => $pasien->pasien_norm,
                    'pasien_jeniskelamin' => $pasien->pasien_jeniskelamin,
                    'pasien_tgllahir' => $pasien->pasien_tgllahir,
                    'pasien_alamat' => $pasien->pasien_alamat,
                    'pasien_nobpjs' => $pasien->pasien_nobpjs,
                    'pasien_goldarah' => $pasien->pasien_goldarah,
                    'pasien_alergiobat' => $pasien->pasien_alergiobat,
                    'poli_nama' => $pasien->poli?->poli_nama,
                    'created_at' => $user->user_createdat,
                ],
                'next_step' => [
                    'step' => 4,
                    'action' => 'login',
                    'endpoint' => '/api/v1/login',
                ],
            ], 201);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Terjadi kesalahan sistem saat memproses registrasi. Silakan coba kembali.',
                'error' => config('app.debug') ? $e->getMessage() : null,
            ], 500);
        }
    }

    /**
     * Check if NIK is valid and not already registered (live format & duplicate check).
     */
    public function checkNik(Request $request): JsonResponse
    {
        $nik = $request->input('nik') ?? $request->query('nik');

        $validator = Validator::make(['nik' => $nik], [
            'nik' => ['required', 'string', 'regex:/^[0-9]{16}$/'],
        ], [
            'nik.required' => 'NIK wajib diisi.',
            'nik.regex' => 'NIK harus berupa 16 digit angka.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'available' => false,
                'message' => $validator->errors()->first('nik'),
                'errors' => $validator->errors(),
            ], 422);
        }

        $isDuplicate = User::where('user_nik', $nik)->exists();

        if ($isDuplicate) {
            return response()->json([
                'success' => false,
                'available' => false,
                'message' => 'NIK sudah terdaftar dalam sistem KLINIKU. Silakan langsung login dengan NIK Anda.',
            ], 409);
        }

        $details = self::parseNikDetails($nik);

        return response()->json([
            'success' => true,
            'available' => true,
            'message' => 'NIK valid dan belum terdaftar. Anda dapat melanjutkan pendaftaran.',
            'nik_info' => $details,
        ], 200);
    }

    /**
     * Get polyclinic master list for registration dropdown.
     */
    public function getPoliList(): JsonResponse
    {
        $polis = Poli::select('poli_id', 'poli_nama', 'poli_keterangan')->orderBy('poli_id')->get();

        return response()->json([
            'success' => true,
            'data' => $polis,
        ]);
    }

    /**
     * Helper to decode birth date and gender from Indonesian NIK.
     */
    public static function parseNikDetails(string $nik): array
    {
        if (strlen($nik) !== 16 || !ctype_digit($nik)) {
            return ['valid' => false];
        }

        $rawDay = (int) substr($nik, 6, 2);
        $month = (int) substr($nik, 8, 2);
        $yearShort = (int) substr($nik, 10, 2);

        $gender = ($rawDay > 40) ? 'Perempuan' : 'Laki-laki';
        $day = ($rawDay > 40) ? ($rawDay - 40) : $rawDay;

        $currentYearShort = (int) date('y');
        $fullYear = ($yearShort <= $currentYearShort) ? (2000 + $yearShort) : (1900 + $yearShort);

        $birthDate = null;
        $age = null;
        if (checkdate($month, $day, $fullYear)) {
            $birthDate = sprintf('%04d-%02d-%02d', $fullYear, $month, $day);
            $age = Carbon::parse($birthDate)->age;
        }

        return [
            'valid' => true,
            'gender' => $gender,
            'birth_date' => $birthDate,
            'age' => $age,
        ];
    }
}
```

#### 2) LoginController
`backend/app/Http/Controllers/Api/LoginController.php`
```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\LoginRequest;
use App\Mail\OtpMail;
use App\Models\User;
use App\Services\JwtService;
use App\Services\RecaptchaService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;

class LoginController extends Controller
{
    protected RecaptchaService $recaptchaService;
    protected JwtService $jwtService;

    public function __construct(
        RecaptchaService $recaptchaService,
        JwtService $jwtService
    ) {
        $this->recaptchaService = $recaptchaService;
        $this->jwtService = $jwtService;
    }

    /**
     * Step 1: Submit Credentials & reCAPTCHA, generate and send 6-digit Email OTP.
     */
    public function login(LoginRequest $request): JsonResponse
    {
        $validated = $request->validated();

        // 1. Verify Google reCAPTCHA "I'm not a robot" token
        $isCaptchaValid = $this->recaptchaService->verify($validated['recaptcha_token'], $request->ip());

        if (!$isCaptchaValid) {
            return response()->json([
                'success' => false,
                'message' => 'Verifikasi reCAPTCHA gagal. Pastikan Anda telah mencentang widget "Saya bukan robot" dengan benar.',
                'errors' => [
                    'recaptcha_token' => ['Verifikasi bot reCAPTCHA tidak valid atau telah kedaluwarsa.'],
                ],
            ], 422);
        }

        // 2. Verify User Credentials (Pasien via NIK; Admin/Dokter via Email)
        $loginEmail = !empty($validated['email']) ? trim(strtolower((string) $validated['email'])) : null;
        $loginNik = !empty($validated['nik']) ? trim((string) $validated['nik']) : null;

        if ($loginEmail !== null && $loginNik !== null) {
            return response()->json([
                'success' => false,
                'message' => 'Gunakan salah satu metode login: NIK (untuk pasien) atau email (untuk dokter/admin).',
            ], 422);
        }

        /** @var User|null $user */
        if ($loginEmail !== null) {
            $user = User::with(['pasien.poli', 'dokter.poli', 'staf'])
                ->where('user_email', $loginEmail)
                ->first();

            if (!$user || !Hash::check($validated['password'], $user->user_password)) {
                return response()->json([
                    'success' => false,
                    'message' => 'Login gagal. Email atau kata sandi yang Anda masukkan tidak sesuai.',
                ], 401);
            }

            if ($user->user_role === 'pasien') {
                return response()->json([
                    'success' => false,
                    'message' => 'Akun pasien wajib login menggunakan NIK (16 digit), bukan alamat email.',
                    'errors' => [
                        'email' => ['Akun pasien wajib login menggunakan NIK (16 digit).'],
                    ],
                ], 422);
            }
        } else {
            $user = User::with(['pasien.poli', 'dokter.poli', 'staf'])
                ->where('user_nik', $loginNik)
                ->first();

            if (!$user || !Hash::check($validated['password'], $user->user_password)) {
                return response()->json([
                    'success' => false,
                    'message' => 'Login gagal. NIK atau kata sandi yang Anda masukkan tidak sesuai.',
                ], 401);
            }

            if (in_array($user->user_role, ['dokter', 'staf'], true)) {
                return response()->json([
                    'success' => false,
                    'message' => 'Akun dokter dan admin wajib login menggunakan alamat email, bukan NIK.',
                    'errors' => [
                        'nik' => ['Akun dokter dan admin wajib login menggunakan alamat email.'],
                    ],
                ], 422);
            }
        }

        // 3. Check Account Status
        if ($user->user_status !== 'aktif') {
            return response()->json([
                'success' => false,
                'message' => 'Akun Anda berstatus non-aktif. Silakan hubungi bagian loket atau administrasi KLINIKU.',
            ], 403);
        }

        // 4. Ensure User Has Registered Email
        if (empty($user->user_email)) {
            return response()->json([
                'success' => false,
                'message' => 'Akun Anda belum memiliki alamat email yang terdaftar untuk verifikasi OTP. Silakan hubungi bagian administrasi.',
            ], 422);
        }

        // 5. Generate 6-Digit OTP Code & Session ID
        $otpCode = sprintf('%06d', random_int(100000, 999999));
        $sessionId = 'otp_' . bin2hex(random_bytes(16));
        $expiresIn = 300; // 5 minutes

        // Store session in Cache
        Cache::put('email_otp_session_' . $sessionId, [
            'user_id' => $user->user_id,
            'user_nik' => $user->user_nik,
            'email' => $user->user_email,
            'otp_code' => $otpCode,
            'expires_at' => now()->addSeconds($expiresIn)->timestamp,
        ], now()->addSeconds($expiresIn + 30));

        // 6. Send OTP Email via SMTP
        $isSimulation = false;
        try {
            Mail::to($user->user_email)->send(new OtpMail($user->user_nama, $otpCode, $expiresIn));
        } catch (\Throwable $e) {
            Log::warning('SMTP Mail sending failed: ' . $e->getMessage(), [
                'user_id' => $user->user_id,
                'email' => $user->user_email,
            ]);

            // In local/testing environment, fallback gracefully if outbound SMTP port is blocked
            if (app()->environment('local', 'testing')) {
                $isSimulation = true;
            } else {
                return response()->json([
                    'success' => false,
                    'message' => 'Gagal mengirimkan kode OTP ke email Anda. Silakan coba kembali sesaat lagi.',
                    'error' => config('app.debug') ? $e->getMessage() : null,
                ], 500);
            }
        }

        $maskedEmail = $this->maskEmail($user->user_email);

        $responsePayload = [
            'success' => true,
            'message' => "Kredensial dan reCAPTCHA valid. Kode OTP 6 digit telah dikirimkan ke email {$maskedEmail}.",
            'step' => 'otp_verification',
            'data' => [
                'otp_session_id' => $sessionId,
                'request_id' => $sessionId, // alias for backward compatibility
                'channel' => 'email',
                'masked_email' => $maskedEmail,
                'expires_in' => $expiresIn,
                'action_guide' => "Buka kotak masuk atau folder spam email {$maskedEmail}, salin 6 digit kode OTP, lalu verifikasi pada endpoint /api/v1/verify-otp.",
            ],
        ];

        if ($isSimulation) {
            $responsePayload['is_simulation'] = true;
            $responsePayload['note'] = 'Mode Pengujian Lokal: Koneksi SMTP ke internet dibatasi oleh firewall, kode OTP tersimpan di sesi untuk verifikasi.';
            $responsePayload['data']['preview_otp'] = $otpCode;
        }

        return response()->json($responsePayload, 200);
    }

    /**
     * Step 2: Validate 6-Digit Email OTP Code & Issue JWT Bearer Token.
     */
    public function verifyOtp(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'otp_session_id' => ['nullable', 'string'],
            'request_id' => ['nullable', 'string'],
            'otp_code' => ['nullable', 'string'],
            'code' => ['nullable', 'string'],
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Parameter tidak valid.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $sessionId = $request->input('otp_session_id') ?: $request->input('request_id');
        $inputCode = trim((string) ($request->input('otp_code') ?: $request->input('code')));

        if (empty($sessionId)) {
            return response()->json([
                'success' => false,
                'message' => 'Parameter otp_session_id (atau request_id) wajib disertakan.',
            ], 422);
        }

        if (empty($inputCode)) {
            return response()->json([
                'success' => false,
                'message' => 'Kode OTP 6 digit wajib dimasukkan.',
            ], 422);
        }

        $session = Cache::get('email_otp_session_' . $sessionId);

        if (!$session) {
            return response()->json([
                'success' => false,
                'status' => 'expired',
                'message' => 'Sesi verifikasi OTP tidak ditemukan atau telah kedaluwarsa. Silakan lakukan login ulang.',
            ], 410);
        }

        // Validate OTP code
        if ($inputCode !== (string) $session['otp_code']) {
            $failedAttempts = ($session['failed_attempts'] ?? 0) + 1;
            if ($failedAttempts >= 5) {
                Cache::forget('email_otp_session_' . $sessionId);
                return response()->json([
                    'success' => false,
                    'status' => 'locked',
                    'message' => 'Terlalu banyak percobaan kode OTP yang salah. Sesi telah dibatalkan demi keamanan. Silakan login ulang.',
                ], 422);
            }

            $session['failed_attempts'] = $failedAttempts;
            $remainingSeconds = max(1, ($session['expires_at'] ?? now()->timestamp) - now()->timestamp);
            Cache::put('email_otp_session_' . $sessionId, $session, $remainingSeconds);

            $attemptsLeft = 5 - $failedAttempts;
            return response()->json([
                'success' => false,
                'status' => 'invalid_code',
                'message' => "Kode OTP yang Anda masukkan salah. Sisa kesempatan: {$attemptsLeft} kali.",
                'attempts_left' => $attemptsLeft,
            ], 422);
        }

        /** @var User|null $user */
        $user = User::with(['pasien.poli', 'dokter.poli', 'staf'])->find($session['user_id']);

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Pengguna tidak ditemukan dalam sistem.',
            ], 404);
        }

        // Issue JWT token
        $token = $this->jwtService->generateToken($user);
        Cache::forget('email_otp_session_' . $sessionId);

        return response()->json([
            'success' => true,
            'message' => 'Verifikasi OTP email berhasil! Selamat datang di Portal KLINIKU.',
            'data' => [
                'status' => 'verified',
                'user' => [
                    'user_id' => $user->user_id,
                    'user_role' => $user->user_role,
                    'user_nama' => $user->user_nama,
                    'user_nik' => $user->user_nik,
                    'user_nowa' => $user->user_nowa,
                    'user_email' => $user->user_email,
                    'user_status' => $user->user_status,
                    'profile' => $this->buildProfileData($user),
                ],
                'authorization' => [
                    'token' => $token,
                    'type' => 'Bearer',
                    'expires_in' => $this->jwtService->getTtl(),
                ],
            ],
        ], 200);
    }

    /**
     * Resend verification request (send new OTP code).
     */
    public function resendOtp(Request $request): JsonResponse
    {
        $sessionId = $request->input('otp_session_id') ?: $request->input('request_id');
        $session = $sessionId ? Cache::get('email_otp_session_' . $sessionId) : null;

        if (!$session) {
            return response()->json([
                'success' => false,
                'message' => 'Sesi verifikasi sebelumnya tidak ditemukan atau telah kedaluwarsa. Silakan login kembali.',
            ], 404);
        }

        $user = User::find($session['user_id']);
        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Pengguna tidak ditemukan.',
            ], 404);
        }

        Cache::forget('email_otp_session_' . $sessionId);

        $newOtpCode = sprintf('%06d', random_int(100000, 999999));
        $newSessionId = 'otp_' . bin2hex(random_bytes(16));
        $expiresIn = 300;

        Cache::put('email_otp_session_' . $newSessionId, [
            'user_id' => $user->user_id,
            'user_nik' => $user->user_nik,
            'email' => $user->user_email,
            'otp_code' => $newOtpCode,
            'expires_at' => now()->addSeconds($expiresIn)->timestamp,
        ], now()->addSeconds($expiresIn + 30));

        $isSimulation = false;
        try {
            Mail::to($user->user_email)->send(new OtpMail($user->user_nama, $newOtpCode, $expiresIn));
        } catch (\Throwable $e) {
            Log::warning('Resend SMTP Mail failed: ' . $e->getMessage());
            if (app()->environment('local', 'testing')) {
                $isSimulation = true;
            } else {
                return response()->json([
                    'success' => false,
                    'message' => 'Gagal mengirimkan kode OTP baru ke email Anda.',
                ], 500);
            }
        }

        $maskedEmail = $this->maskEmail($user->user_email);

        $responsePayload = [
            'success' => true,
            'message' => "Kode OTP baru telah berhasil dikirimkan ke email {$maskedEmail}.",
            'data' => [
                'otp_session_id' => $newSessionId,
                'request_id' => $newSessionId,
                'channel' => 'email',
                'masked_email' => $maskedEmail,
                'expires_in' => $expiresIn,
            ],
        ];

        if ($isSimulation) {
            $responsePayload['is_simulation'] = true;
            $responsePayload['data']['preview_otp'] = $newOtpCode;
        }

        return response()->json($responsePayload, 200);
    }

    /**
     * Get Current Authenticated User Profile (Protected).
     */
    public function me(Request $request): JsonResponse
    {
        /** @var User|null $user */
        $user = $request->user();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Pengguna tidak terotentikasi.',
            ], 401);
        }

        $user->loadMissing(['pasien.poli', 'dokter.poli', 'staf']);

        return response()->json([
            'success' => true,
            'data' => [
                'user_id' => $user->user_id,
                'user_role' => $user->user_role,
                'user_nama' => $user->user_nama,
                'user_nik' => $user->user_nik,
                'user_nowa' => $user->user_nowa,
                'user_email' => $user->user_email,
                'user_status' => $user->user_status,
                'profile' => $this->buildProfileData($user),
            ],
        ], 200);
    }

    /**
     * Update Current Authenticated User Profile (Protected - PUT /me).
     */
    public function updateProfile(Request $request): JsonResponse
    {
        /** @var User|null $user */
        $user = $request->user();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Pengguna tidak terotentikasi.',
            ], 401);
        }

        $validator = Validator::make($request->all(), [
            'nama' => ['sometimes', 'required', 'string', 'max:150'],
            'nowa' => ['sometimes', 'required', 'string', 'min:9', 'max:15'],
            'email' => [
                'nullable',
                'email',
                'max:100',
                Rule::unique('user', 'user_email')->ignore($user->user_id, 'user_id'),
            ],
            'alamat' => ['nullable', 'string', 'max:255'],
            'tgllahir' => ['nullable', 'date_format:Y-m-d'],
            'jeniskelamin' => ['nullable', 'in:Laki-laki,Perempuan'],
            'nobpjs' => ['nullable', 'string', 'max:30'],
            'goldarah' => ['nullable', 'in:A,B,AB,O'],
            'alergiobat' => ['nullable', 'string', 'max:255'],
        ], [
            'nama.required' => 'Nama lengkap tidak boleh kosong.',
            'nowa.required' => 'Nomor WhatsApp wajib diisi.',
            'nowa.min' => 'Nomor WhatsApp minimal 9 digit.',
            'email.email' => 'Format alamat email tidak valid.',
            'email.unique' => 'Alamat email sudah digunakan oleh akun lain.',
            'tgllahir.date_format' => 'Format tanggal lahir harus YYYY-MM-DD.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        DB::transaction(function () use ($request, $user) {
            if ($request->filled('nama')) {
                $user->user_nama = trim((string) $request->input('nama'));
            }

            if ($request->filled('nowa')) {
                $nowa = preg_replace('/[^0-9]/', '', (string) $request->input('nowa'));
                if (str_starts_with($nowa, '62')) {
                    $nowa = '0' . substr($nowa, 2);
                }
                $user->user_nowa = $nowa;
            }

            if ($request->exists('email')) {
                $email = trim((string) $request->input('email'));
                $user->user_email = $email !== '' ? $email : null;
            }

            $user->save();

            if ($user->user_role === 'pasien' && $user->pasien) {
                $pasien = $user->pasien;

                if ($request->exists('alamat') && $request->input('alamat') !== null) {
                    $pasien->pasien_alamat = trim((string) $request->input('alamat'));
                }
                if ($request->filled('tgllahir')) {
                    $pasien->pasien_tgllahir = $request->input('tgllahir');
                }
                if ($request->filled('jeniskelamin')) {
                    $pasien->pasien_jeniskelamin = $request->input('jeniskelamin');
                }
                if ($request->exists('nobpjs')) {
                    $pasien->pasien_nobpjs = $request->input('nobpjs');
                }
                if ($request->filled('goldarah')) {
                    $pasien->pasien_goldarah = $request->input('goldarah');
                }
                if ($request->exists('alergiobat')) {
                    $pasien->pasien_alergiobat = $request->input('alergiobat');
                }

                $pasien->save();
            }
        });

        $user->refresh()->load(['pasien.poli', 'dokter.poli', 'staf']);

        return response()->json([
            'success' => true,
            'message' => 'Profil akun Anda berhasil diperbarui.',
            'data' => [
                'user_id' => $user->user_id,
                'user_role' => $user->user_role,
                'user_nama' => $user->user_nama,
                'user_nik' => $user->user_nik,
                'user_nowa' => $user->user_nowa,
                'user_email' => $user->user_email,
                'user_status' => $user->user_status,
                'profile' => $this->buildProfileData($user),
            ],
        ], 200);
    }

    /**
     * Change Password for Current Authenticated User (Protected - PUT /me/password).
     */
    public function changePassword(Request $request): JsonResponse
    {
        /** @var User|null $user */
        $user = $request->user();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Pengguna tidak terotentikasi.',
            ], 401);
        }

        $validator = Validator::make($request->all(), [
            'current_password' => ['required', 'string'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ], [
            'current_password.required' => 'Kata sandi lama wajib diisi.',
            'password.required' => 'Kata sandi baru wajib diisi.',
            'password.min' => 'Kata sandi baru minimal 8 karakter.',
            'password.confirmed' => 'Konfirmasi kata sandi baru tidak cocok.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        if (!Hash::check((string) $request->input('current_password'), $user->user_password)) {
            return response()->json([
                'success' => false,
                'message' => 'Kata sandi lama yang Anda masukkan tidak sesuai.',
                'errors' => [
                    'current_password' => ['Kata sandi lama tidak sesuai.'],
                ],
            ], 422);
        }

        $user->user_password = Hash::make((string) $request->input('password'));
        $user->save();

        return response()->json([
            'success' => true,
            'message' => 'Kata sandi akun Anda berhasil diperbarui.',
        ], 200);
    }

    /**
     * Terminate / Logout Session (Protected).
     */
    public function logout(Request $request): JsonResponse
    {
        return response()->json([
            'success' => true,
            'message' => 'Logout berhasil. Sesi Anda telah diakhiri.',
        ], 200);
    }

    /**
     * Build polymorphic profile data according to user role.
     */
    protected function buildProfileData(User $user): ?array
    {
        if ($user->user_role === 'pasien' && $user->pasien) {
            return [
                'norm' => $user->pasien->pasien_norm,
                'jeniskelamin' => $user->pasien->pasien_jeniskelamin,
                'tgllahir' => $user->pasien->pasien_tgllahir ? (is_string($user->pasien->pasien_tgllahir) ? substr($user->pasien->pasien_tgllahir, 0, 10) : $user->pasien->pasien_tgllahir->format('Y-m-d')) : null,
                'alamat' => $user->pasien->pasien_alamat,
                'nobpjs' => $user->pasien->pasien_nobpjs,
                'goldarah' => $user->pasien->pasien_goldarah,
                'alergiobat' => $user->pasien->pasien_alergiobat,
                'poli' => $user->pasien->poli?->poli_nama,
            ];
        }

        if ($user->user_role === 'dokter' && $user->dokter) {
            return [
                'sip' => $user->dokter->dokter_sip,
                'spesialisasi' => $user->dokter->dokter_spesialisasi,
                'poli' => $user->dokter->poli?->poli_nama,
            ];
        }

        if ($user->user_role === 'staf' && $user->staf) {
            return [
                'jabatan' => $user->staf->staf_jabatan,
                'shift' => $user->staf->staf_shift,
            ];
        }

        return null;
    }

    /**
     * Helper to mask email address for privacy.
     * e.g., lintarkertapati@student.uns.ac.id -> l***i@student.uns.ac.id
     */
    protected function maskEmail(string $email): string
    {
        $parts = explode('@', $email);
        if (count($parts) !== 2) {
            return '****@****';
        }

        $username = $parts[0];
        $domain = $parts[1];

        $len = strlen($username);
        if ($len <= 2) {
            $maskedUsername = substr($username, 0, 1) . '*';
        } else {
            $maskedUsername = substr($username, 0, 1) . str_repeat('*', min(4, $len - 2)) . substr($username, -1);
        }

        return $maskedUsername . '@' . $domain;
    }
}
```

#### 3) BookingController
`backend/app/Http/Controllers/Api/BookingController.php`
```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Mail\BookingConfirmedMail;
use App\Models\Antrean;
use App\Models\Dokter;
use App\Services\QuotaEngineService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Validator;

class BookingController extends Controller
{
    protected QuotaEngineService $quotaEngine;

    public function __construct(QuotaEngineService $quotaEngine)
    {
        $this->quotaEngine = $quotaEngine;
    }

    /**
     * Mengambil daftar dokter beserta jadwal praktiknya (dapat difilter berdasarkan poli_id).
     */
    public function getDokterList(Request $request): JsonResponse
    {
        $query = Dokter::with(['user:user_id,user_nama,user_status', 'poli:poli_id,poli_nama', 'jadwals']);

        if ($request->filled('poli_id')) {
            $query->where('dokter_poli_id', $request->poli_id);
        }

        $dokters = $query->get()->map(function ($dokter) {
            return [
                'dokter_user_id' => $dokter->dokter_user_id,
                'nip' => $dokter->dokter_nip,
                'nama' => $dokter->user->user_nama ?? null,
                'spesialisasi' => $dokter->dokter_spesialisasi,
                'sip' => $dokter->dokter_sip,
                'kuota_harian' => $dokter->dokter_kuotaharian,
                'poli' => [
                    'poli_id' => $dokter->poli->poli_id ?? null,
                    'poli_nama' => $dokter->poli->poli_nama ?? null,
                ],
                'jadwal' => $dokter->jadwals->map(function ($jadwal) {
                    return [
                        'jadwal_id' => $jadwal->jadwal_id,
                        'hari_angka' => $jadwal->jadwal_hari,
                        'hari_nama' => $this->quotaEngine->getDayName($jadwal->jadwal_hari),
                        'jam_mulai' => $jadwal->jadwal_jammulai,
                        'jam_selesai' => $jadwal->jadwal_jamselesai,
                        'kuota' => $jadwal->jadwal_kuota,
                        'status' => $jadwal->jadwal_status,
                    ];
                }),
            ];
        });

        return response()->json([
            'status' => 'success',
            'data' => $dokters,
        ], 200);
    }

    /**
     * Cek ketersediaan kuota dokter pada tanggal tertentu (H-7 s/d Hari H).
     */
    public function cekKuota(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'dokter_user_id' => 'required|string|exists:dokter,dokter_user_id',
            'tanggal' => 'required|date_format:Y-m-d',
        ], [
            'dokter_user_id.required' => 'ID Dokter wajib diisi.',
            'dokter_user_id.exists' => 'Dokter tidak ditemukan.',
            'tanggal.required' => 'Tanggal pemeriksaan wajib diisi.',
            'tanggal.date_format' => 'Format tanggal harus YYYY-MM-DD.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        // Validasi window H-7 s/d Hari H
        $windowCheck = $this->quotaEngine->isDateAllowed($request->tanggal);
        if (!$windowCheck['allowed']) {
            return response()->json([
                'status' => 'error',
                'message' => $windowCheck['message'],
            ], 422);
        }

        // Cek kuota
        $quotaStatus = $this->quotaEngine->getDoctorQuotaStatus($request->dokter_user_id, $request->tanggal);

        return response()->json([
            'status' => 'success',
            'data' => [
                'tanggal' => $request->tanggal,
                'available' => $quotaStatus['available'],
                'max_quota' => $quotaStatus['max_quota'] ?? 0,
                'booked' => $quotaStatus['booked'] ?? 0,
                'remaining' => $quotaStatus['remaining'] ?? 0,
                'message' => $quotaStatus['message'],
                'dokter' => isset($quotaStatus['dokter']) ? [
                    'dokter_user_id' => $quotaStatus['dokter']->dokter_user_id,
                    'nama' => $quotaStatus['dokter']->user->user_nama ?? null,
                    'spesialisasi' => $quotaStatus['dokter']->dokter_spesialisasi,
                    'poli' => $quotaStatus['dokter']->poli->poli_nama ?? null,
                ] : null,
                'jadwal' => isset($quotaStatus['jadwal']) ? [
                    'jadwal_id' => $quotaStatus['jadwal']->jadwal_id,
                    'jam_mulai' => $quotaStatus['jadwal']->jadwal_jammulai,
                    'jam_selesai' => $quotaStatus['jadwal']->jadwal_jamselesai,
                    'status' => $quotaStatus['jadwal']->jadwal_status,
                ] : null,
            ],
        ], 200);
    }

    /**
     * Membuat pemesanan antrean online baru (US-03).
     */
    public function store(Request $request): JsonResponse
    {
        $user = $request->user();

        if (!$user || $user->user_role !== 'pasien') {
            return response()->json([
                'status' => 'error',
                'message' => 'Akses ditolak. Fitur pemesanan online khusus untuk akun pasien.',
            ], 403);
        }

        $validator = Validator::make($request->all(), [
            'dokter_user_id' => 'required|string|exists:dokter,dokter_user_id',
            'tanggal' => 'required|date_format:Y-m-d',
            'keluhan' => 'nullable|string|max:500',
        ], [
            'dokter_user_id.required' => 'Dokter wajib dipilih.',
            'dokter_user_id.exists' => 'Dokter yang dipilih tidak valid.',
            'tanggal.required' => 'Tanggal periksa wajib diisi.',
            'tanggal.date_format' => 'Format tanggal harus YYYY-MM-DD.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $tanggal = $request->tanggal;
        $dokterUserId = $request->dokter_user_id;

        // 1. Validasi rentang tanggal H-7 s/d Hari H
        $windowCheck = $this->quotaEngine->isDateAllowed($tanggal);
        if (!$windowCheck['allowed']) {
            return response()->json([
                'status' => 'error',
                'message' => $windowCheck['message'],
            ], 422);
        }

        // 2. Cegah duplikasi antrean aktif untuk pasien pada tanggal yang sama
        $existing = Antrean::where('antrean_pasien_user_id', $user->user_id)
            ->where('antrean_tanggal', $tanggal)
            ->whereIn('antrean_status', ['menunggu_checkin', 'menunggu', 'dipanggil', 'sedang_diperiksa'])
            ->first();

        if ($existing) {
            return response()->json([
                'status' => 'error',
                'message' => "Anda sudah memiliki antrean aktif ({$existing->antrean_nomor}) untuk tanggal {$tanggal}.",
                'data' => [
                    'antrean_id' => $existing->antrean_id,
                    'antrean_nomor' => $existing->antrean_nomor,
                ],
            ], 422);
        }

        // 3. Eksekusi Quota Engine & Transaction
        try {
            $antrean = DB::transaction(function () use ($user, $dokterUserId, $tanggal, $request) {
                // Check quota under row lock (serializes concurrent bookings)
                $quotaStatus = $this->quotaEngine->getDoctorQuotaStatus($dokterUserId, $tanggal, true);

                if (!$quotaStatus['available']) {
                    throw new \DomainException($quotaStatus['message']);
                }

                $dokter = Dokter::with('poli')->findOrFail($dokterUserId);
                $jadwal = $quotaStatus['jadwal'];

                // Allocate sequential queue number
                $queueData = $this->quotaEngine->allocateQueueNumber($dokter->dokter_poli_id, $tanggal);
                $qrCode = $this->quotaEngine->generateQrCodeToken();

                $newAntrean = Antrean::create([
                    'antrean_nomor' => $queueData['antrean_nomor'],
                    'antrean_angka' => $queueData['antrean_angka'],
                    'antrean_pasien_user_id' => $user->user_id,
                    'antrean_dokter_user_id' => $dokterUserId,
                    'antrean_poli_id' => $dokter->dokter_poli_id,
                    'antrean_jadwal_id' => $jadwal->jadwal_id,
                    'antrean_tanggal' => $tanggal,
                    'antrean_jenis' => 'online',
                    'antrean_status' => 'menunggu_checkin',
                    'antrean_qr_code' => $qrCode,
                    'antrean_catatan' => $request->keluhan,
                ]);

                return $newAntrean;
            }, 3);

            $antrean->load(['dokter.user', 'poli', 'pasien.user', 'jadwal']);

            // 4. Kirim Konfirmasi Email dengan E-Tiket & QR Code (SMTP Email)
            if (!empty($user->user_email)) {
                try {
                    Mail::to($user->user_email)->send(new BookingConfirmedMail($antrean));
                } catch (\Throwable $mailError) {
                    Log::error("Gagal mengirim email konfirmasi booking antrean #{$antrean->antrean_id}: " . $mailError->getMessage());
                }
            }

            return response()->json([
                'status' => 'success',
                'message' => 'Pemesanan antrean berhasil! E-tiket telah dibuat dan dikirim ke email Anda.',
                'data' => [
                    'antrean_id' => $antrean->antrean_id,
                    'antrean_nomor' => $antrean->antrean_nomor,
                    'antrean_angka' => $antrean->antrean_angka,
                    'antrean_tanggal' => $antrean->antrean_tanggal->format('Y-m-d'),
                    'antrean_status' => $antrean->antrean_status,
                    'antrean_qr_code' => $antrean->antrean_qr_code,
                    'poli' => [
                        'poli_id' => $antrean->poli->poli_id,
                        'poli_nama' => $antrean->poli->poli_nama,
                    ],
                    'dokter' => [
                        'dokter_user_id' => $antrean->dokter->dokter_user_id,
                        'nama' => $antrean->dokter->user->user_nama ?? null,
                        'spesialisasi' => $antrean->dokter->dokter_spesialisasi,
                    ],
                    'jadwal' => [
                        'jam_mulai' => $antrean->jadwal->jadwal_jammulai ?? null,
                        'jam_selesai' => $antrean->jadwal->jadwal_jamselesai ?? null,
                    ],
                    'catatan' => $antrean->antrean_catatan,
                ],
            ], 201);
        } catch (\DomainException $domainException) {
            return response()->json([
                'status' => 'error',
                'message' => $domainException->getMessage(),
            ], 422);
        } catch (\Throwable $e) {
            Log::error("Error saat booking antrean: " . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'Terjadi kesalahan sistem saat memproses pemesanan antrean: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Mengambil detail E-Tiket antrean berdasarkan ID.
     */
    public function getTiket(string $id, Request $request): JsonResponse
    {
        $user = $request->user();

        $antrean = Antrean::with(['dokter.user', 'poli', 'pasien.user', 'jadwal'])->find($id);

        if (!$antrean) {
            return response()->json([
                'status' => 'error',
                'message' => 'Data antrean / tiket tidak ditemukan.',
            ], 404);
        }

        // Pasien hanya boleh melihat tiket miliknya sendiri
        if ($user->user_role === 'pasien' && $antrean->antrean_pasien_user_id !== $user->user_id) {
            return response()->json([
                'status' => 'error',
                'message' => 'Anda tidak memiliki otorisasi untuk mengakses e-tiket ini.',
            ], 403);
        }

        return response()->json([
            'status' => 'success',
            'data' => [
                'antrean_id' => $antrean->antrean_id,
                'antrean_nomor' => $antrean->antrean_nomor,
                'antrean_angka' => $antrean->antrean_angka,
                'antrean_tanggal' => $antrean->antrean_tanggal->format('Y-m-d'),
                'antrean_status' => $antrean->antrean_status,
                'antrean_qr_code' => $antrean->antrean_qr_code,
                'antrean_jenis' => $antrean->antrean_jenis,
                'waktu_checkin' => $antrean->antrean_waktu_checkin?->format('H:i:s'),
                'waktu_panggil' => $antrean->antrean_waktu_panggil?->format('H:i:s'),
                'waktu_selesai' => $antrean->antrean_waktu_selesai?->format('H:i:s'),
                'poli' => [
                    'poli_id' => $antrean->poli->poli_id,
                    'poli_nama' => $antrean->poli->poli_nama,
                ],
                'dokter' => [
                    'dokter_user_id' => $antrean->dokter->dokter_user_id,
                    'nama' => $antrean->dokter->user->user_nama ?? null,
                    'spesialisasi' => $antrean->dokter->dokter_spesialisasi,
                ],
                'pasien' => [
                    'user_id' => $antrean->pasien->pasien_user_id,
                    'nama' => $antrean->pasien->user->user_nama ?? null,
                    'nik' => $antrean->pasien->user->user_nik ?? null,
                    'norm' => $antrean->pasien->pasien_norm,
                ],
                'jadwal' => [
                    'jam_mulai' => $antrean->jadwal->jadwal_jammulai ?? null,
                    'jam_selesai' => $antrean->jadwal->jadwal_jamselesai ?? null,
                ],
                'catatan' => $antrean->antrean_catatan,
            ],
        ], 200);
    }

    /**
     * Membatalkan pemesanan antrean sebelum check-in.
     */
    public function cancel(string $id, Request $request): JsonResponse
    {
        $user = $request->user();

        $antrean = Antrean::find($id);

        if (!$antrean) {
            return response()->json([
                'status' => 'error',
                'message' => 'Data antrean tidak ditemukan.',
            ], 404);
        }

        if ($user->user_role === 'pasien' && $antrean->antrean_pasien_user_id !== $user->user_id) {
            return response()->json([
                'status' => 'error',
                'message' => 'Anda tidak memiliki hak untuk membatalkan antrean ini.',
            ], 403);
        }

        if ($antrean->antrean_status !== 'menunggu_checkin') {
            return response()->json([
                'status' => 'error',
                'message' => "Antrean dengan status '{$antrean->antrean_status}' tidak dapat dibatalkan.",
            ], 422);
        }

        $antrean->antrean_status = 'batal';
        $antrean->save();

        return response()->json([
            'status' => 'success',
            'message' => "Pemesanan antrean {$antrean->antrean_nomor} berhasil dibatalkan.",
            'data' => [
                'antrean_id' => $antrean->antrean_id,
                'antrean_status' => $antrean->antrean_status,
            ],
        ], 200);
    }

    /**
     * Mengubah jadwal kunjungan (reschedule) tanpa mengganti kode QR e-tiket pasien.
     */
    public function ubahJadwal(string $id, Request $request): JsonResponse
    {
        $user = $request->user();

        $antrean = Antrean::find($id);
        if (!$antrean) {
            return response()->json([
                'status' => 'error',
                'message' => 'Data antrean tidak ditemukan.',
            ], 404);
        }

        if ($user->user_role === 'pasien' && $antrean->antrean_pasien_user_id !== $user->user_id) {
            return response()->json([
                'status' => 'error',
                'message' => 'Anda tidak memiliki hak untuk mengubah jadwal antrean ini.',
            ], 403);
        }

        if ($antrean->antrean_status !== 'menunggu_checkin') {
            return response()->json([
                'status' => 'error',
                'message' => "Jadwal antrean dengan status '{$antrean->antrean_status}' tidak dapat diubah.",
            ], 422);
        }

        $validator = Validator::make($request->all(), [
            'tanggal' => 'required|date_format:Y-m-d',
            'dokter_user_id' => 'nullable|string|exists:dokter,dokter_user_id',
            'keluhan' => 'nullable|string|max:500',
        ], [
            'tanggal.required' => 'Tanggal kunjungan baru wajib diisi.',
            'tanggal.date_format' => 'Format tanggal harus YYYY-MM-DD.',
            'dokter_user_id.exists' => 'Dokter yang dipilih tidak valid.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $newTanggal = $request->tanggal;
        $newDokterUserId = $request->dokter_user_id ?: $antrean->antrean_dokter_user_id;

        // 1. Validasi rentang tanggal H-7 s/d Hari H
        $windowCheck = $this->quotaEngine->isDateAllowed($newTanggal);
        if (!$windowCheck['allowed']) {
            return response()->json([
                'status' => 'error',
                'message' => $windowCheck['message'],
            ], 422);
        }

        // 2. Cek bentrok dengan antrean aktif lainnya milik pasien di tanggal tujuan (kecuali antrean ini)
        $conflict = Antrean::where('antrean_pasien_user_id', $user->user_id)
            ->where('antrean_tanggal', $newTanggal)
            ->where('antrean_id', '!=', $antrean->antrean_id)
            ->whereIn('antrean_status', ['menunggu_checkin', 'menunggu', 'dipanggil', 'sedang_diperiksa'])
            ->first();

        if ($conflict) {
            return response()->json([
                'status' => 'error',
                'message' => "Anda sudah memiliki antrean aktif lain ({$conflict->antrean_nomor}) pada tanggal {$newTanggal}.",
            ], 422);
        }

        try {
            $updated = DB::transaction(function () use ($antrean, $newDokterUserId, $newTanggal, $request) {
                $lockedAntrean = Antrean::where('antrean_id', $antrean->antrean_id)->lockForUpdate()->firstOrFail();
                $oldTanggal = $lockedAntrean->antrean_tanggal->format('Y-m-d');
                $oldPoliId = $lockedAntrean->antrean_poli_id;
                $isSameSlot = ($newDokterUserId === $lockedAntrean->antrean_dokter_user_id && $newTanggal === $oldTanggal);

                $quotaStatus = $this->quotaEngine->getDoctorQuotaStatus($newDokterUserId, $newTanggal, true);

                if (!isset($quotaStatus['jadwal'])) {
                    throw new \DomainException($quotaStatus['message']);
                }

                // Jika pindah dokter/tanggal, pastikan slot baru tersedia
                if (!$isSameSlot && !$quotaStatus['available']) {
                    throw new \DomainException($quotaStatus['message']);
                }

                $targetDokter = Dokter::with('poli')->findOrFail($newDokterUserId);

                // Jika tanggal atau poliklinik berubah, terbitkan nomor antrean berurutan untuk tanggal/poli baru
                if ($newTanggal !== $oldTanggal || $targetDokter->dokter_poli_id !== $oldPoliId) {
                    $queueData = $this->quotaEngine->allocateQueueNumber($targetDokter->dokter_poli_id, $newTanggal);
                    $lockedAntrean->antrean_nomor = $queueData['antrean_nomor'];
                    $lockedAntrean->antrean_angka = $queueData['antrean_angka'];
                }

                // Kode QR e-tiket tetap dipertahankan agar tidak berubah
                $lockedAntrean->antrean_dokter_user_id = $newDokterUserId;
                $lockedAntrean->antrean_poli_id = $targetDokter->dokter_poli_id;
                $lockedAntrean->antrean_jadwal_id = $quotaStatus['jadwal']->jadwal_id;
                $lockedAntrean->antrean_tanggal = $newTanggal;
                if ($request->filled('keluhan')) {
                    $lockedAntrean->antrean_catatan = $request->keluhan;
                }
                $lockedAntrean->save();

                return $lockedAntrean;
            }, 3);

            $updated->load(['dokter.user', 'poli', 'pasien.user', 'jadwal']);

            if (!empty($user->user_email)) {
                try {
                    Mail::to($user->user_email)->send(new BookingConfirmedMail($updated));
                } catch (\Throwable $mailError) {
                    Log::error("Gagal mengirim email pembaruan jadwal antrean #{$updated->antrean_id}: " . $mailError->getMessage());
                }
            }

            return response()->json([
                'status' => 'success',
                'message' => 'Jadwal kunjungan berhasil diubah tanpa mengubah kode QR e-tiket Anda.',
                'data' => [
                    'antrean_id' => $updated->antrean_id,
                    'antrean_nomor' => $updated->antrean_nomor,
                    'antrean_angka' => $updated->antrean_angka,
                    'antrean_tanggal' => $updated->antrean_tanggal->format('Y-m-d'),
                    'antrean_status' => $updated->antrean_status,
                    'antrean_qr_code' => $updated->antrean_qr_code,
                    'poli' => [
                        'poli_id' => $updated->poli->poli_id,
                        'poli_nama' => $updated->poli->poli_nama,
                    ],
                    'dokter' => [
                        'dokter_user_id' => $updated->dokter->dokter_user_id,
                        'nama' => $updated->dokter->user->user_nama ?? null,
                        'spesialisasi' => $updated->dokter->dokter_spesialisasi,
                    ],
                    'jadwal' => [
                        'jam_mulai' => $updated->jadwal->jadwal_jammulai ?? null,
                        'jam_selesai' => $updated->jadwal->jadwal_jamselesai ?? null,
                    ],
                    'catatan' => $updated->antrean_catatan,
                ],
            ], 200);
        } catch (\DomainException $de) {
            return response()->json([
                'status' => 'error',
                'message' => $de->getMessage(),
            ], 422);
        } catch (\Throwable $e) {
            Log::error('Error ubah jadwal antrean: ' . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'Terjadi kesalahan sistem saat mengubah jadwal kunjungan: ' . $e->getMessage(),
            ], 500);
        }
    }
}
```

#### 4) QueueTrackerController
`backend/app/Http/Controllers/Api/QueueTrackerController.php`
```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Antrean;
use App\Models\Poli;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class QueueTrackerController extends Controller
{
    /**
     * Jadwal Saya: Mengambil daftar antrean milik pasien yang sedang login (US-02).
     */
    public function antreanSaya(Request $request): JsonResponse
    {
        $user = $request->user();

        if (!$user || $user->user_role !== 'pasien') {
            return response()->json([
                'status' => 'error',
                'message' => 'Akses ditolak. Fitur ini hanya untuk pasien terdaftar.',
            ], 403);
        }

        $query = Antrean::with(['dokter.user', 'poli', 'jadwal'])
            ->where('antrean_pasien_user_id', $user->user_id);

        // Filter tipe: 'aktif' atau 'riwayat'
        $tipe = $request->query('tipe', 'semua');
        if ($tipe === 'aktif') {
            $query->whereIn('antrean_status', ['menunggu_checkin', 'menunggu', 'dipanggil', 'sedang_diperiksa'])
                ->where('antrean_tanggal', '>=', Carbon::today()->toDateString());
        } elseif ($tipe === 'riwayat') {
            $query->where(function ($q) {
                $q->whereIn('antrean_status', ['selesai', 'batal', 'dilewati'])
                    ->orWhere('antrean_tanggal', '<', Carbon::today()->toDateString());
            });
        }

        $antreans = $query->orderBy('antrean_tanggal', 'desc')
            ->orderBy('antrean_angka', 'asc')
            ->get();

        $data = $antreans->map(function ($antrean) {
            return [
                'antrean_id' => $antrean->antrean_id,
                'antrean_nomor' => $antrean->antrean_nomor,
                'antrean_angka' => $antrean->antrean_angka,
                'antrean_tanggal' => $antrean->antrean_tanggal->format('Y-m-d'),
                'antrean_status' => $antrean->antrean_status,
                'antrean_jenis' => $antrean->antrean_jenis,
                'antrean_qr_code' => $antrean->antrean_qr_code,
                'poli' => [
                    'poli_id' => $antrean->poli->poli_id ?? null,
                    'poli_nama' => $antrean->poli->poli_nama ?? null,
                ],
                'dokter' => [
                    'dokter_user_id' => $antrean->dokter->dokter_user_id ?? null,
                    'nama' => $antrean->dokter->user->user_nama ?? null,
                    'spesialisasi' => $antrean->dokter->dokter_spesialisasi ?? null,
                ],
                'jadwal' => [
                    'jam_mulai' => $antrean->jadwal->jadwal_jammulai ?? null,
                    'jam_selesai' => $antrean->jadwal->jadwal_jamselesai ?? null,
                ],
                'waktu_checkin' => $antrean->antrean_waktu_checkin?->format('H:i:s'),
                'waktu_panggil' => $antrean->antrean_waktu_panggil?->format('H:i:s'),
                'waktu_selesai' => $antrean->antrean_waktu_selesai?->format('H:i:s'),
            ];
        });

        return response()->json([
            'status' => 'success',
            'data' => $data,
        ], 200);
    }

    /**
     * Live Queue Tracker: Memantau status real-time antrean pasien tertentu (US-02).
     */
    public function liveTracking(string $id, Request $request): JsonResponse
    {
        $antrean = Antrean::with(['dokter.user', 'poli', 'jadwal'])->find($id);

        if (!$antrean) {
            return response()->json([
                'status' => 'error',
                'message' => 'Data antrean tidak ditemukan.',
            ], 404);
        }

        $tanggal = $antrean->antrean_tanggal->format('Y-m-d');
        $poliId = $antrean->antrean_poli_id;

        // Antrean yang sedang aktif dilayani / dipanggil di poli tersebut hari ini
        $currentlyServing = Antrean::where('antrean_poli_id', $poliId)
            ->where('antrean_tanggal', $tanggal)
            ->whereIn('antrean_status', ['sedang_diperiksa', 'dipanggil'])
            ->orderBy('antrean_waktu_panggil', 'desc')
            ->first();

        // Hitung sisa antrean yang berada di depan pasien ini (yang berstatus 'menunggu' atau 'dipanggil')
        $sisaAntreanDiDepan = 0;
        if (in_array($antrean->antrean_status, ['menunggu_checkin', 'menunggu'])) {
            $sisaAntreanDiDepan = Antrean::where('antrean_poli_id', $poliId)
                ->where('antrean_tanggal', $tanggal)
                ->where('antrean_angka', '<', $antrean->antrean_angka)
                ->whereIn('antrean_status', ['menunggu', 'dipanggil'])
                ->count();
        }

        // Total pasien dalam antrean menunggu di poli ini hari ini
        $totalMenunggu = Antrean::where('antrean_poli_id', $poliId)
            ->where('antrean_tanggal', $tanggal)
            ->where('antrean_status', 'menunggu')
            ->count();

        // Total pasien yang sudah selesai diperiksa
        $totalSelesai = Antrean::where('antrean_poli_id', $poliId)
            ->where('antrean_tanggal', $tanggal)
            ->where('antrean_status', 'selesai')
            ->count();

        // Estimasi waktu tunggu (asumsi rata-rata periksa 10 menit per pasien)
        $estimasiMenit = $sisaAntreanDiDepan * 10;

        return response()->json([
            'status' => 'success',
            'data' => [
                'tiket' => [
                    'antrean_id' => $antrean->antrean_id,
                    'antrean_nomor' => $antrean->antrean_nomor,
                    'antrean_angka' => $antrean->antrean_angka,
                    'antrean_tanggal' => $tanggal,
                    'antrean_status' => $antrean->antrean_status,
                    'antrean_jenis' => $antrean->antrean_jenis,
                    'antrean_qr_code' => $antrean->antrean_qr_code,
                    'poli' => [
                        'poli_id' => $antrean->poli->poli_id,
                        'poli_nama' => $antrean->poli->poli_nama,
                    ],
                    'dokter' => [
                        'dokter_user_id' => $antrean->dokter->dokter_user_id,
                        'nama' => $antrean->dokter->user->user_nama ?? null,
                    ],
                ],
                'live_status' => [
                    'sedang_dilayani' => $currentlyServing ? [
                        'antrean_id' => $currentlyServing->antrean_id,
                        'antrean_nomor' => $currentlyServing->antrean_nomor,
                        'antrean_angka' => $currentlyServing->antrean_angka,
                        'antrean_status' => $currentlyServing->antrean_status,
                        'waktu_panggil' => $currentlyServing->antrean_waktu_panggil?->format('H:i:s'),
                    ] : null,
                    'sisa_antrean_di_depan' => $sisaAntreanDiDepan,
                    'total_menunggu_poli' => $totalMenunggu,
                    'total_selesai_poli' => $totalSelesai,
                    'estimasi_waktu_tunggu_menit' => $estimasiMenit,
                    'pesan' => $this->generateTrackerMessage($antrean->antrean_status, $sisaAntreanDiDepan),
                ],
            ],
        ], 200);
    }

    /**
     * Mengambil daftar seluruh antrean poli untuk hari ini.
     */
    public function poliHariIni(int $poliId, Request $request): JsonResponse
    {
        $tanggal = $request->query('tanggal', Carbon::today()->toDateString());

        $poli = Poli::find($poliId);
        if (!$poli) {
            return response()->json([
                'status' => 'error',
                'message' => 'Poli tidak ditemukan.',
            ], 404);
        }

        $antreans = Antrean::with(['dokter.user', 'pasien.user'])
            ->where('antrean_poli_id', $poliId)
            ->where('antrean_tanggal', $tanggal)
            ->orderBy('antrean_angka', 'asc')
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => [
                'poli' => [
                    'poli_id' => $poli->poli_id,
                    'poli_nama' => $poli->poli_nama,
                ],
                'tanggal' => $tanggal,
                'total_antrean' => $antreans->count(),
                'antrean' => $antreans->map(function ($a) {
                    return [
                        'antrean_id' => $a->antrean_id,
                        'antrean_nomor' => $a->antrean_nomor,
                        'antrean_angka' => $a->antrean_angka,
                        'antrean_status' => $a->antrean_status,
                        'antrean_jenis' => $a->antrean_jenis,
                        'pasien_nama' => $a->pasien->user->user_nama ?? 'Pasien Walk-in',
                        'dokter_nama' => $a->dokter->user->user_nama ?? null,
                    ];
                }),
            ],
        ], 200);
    }

    /**
     * Endpoint Monitor TV Ruang Tunggu (TTS Audio Payload & Display TV).
     */
    public function tvDisplay(Request $request): JsonResponse
    {
        $today = Carbon::today()->toDateString();
        $polis = Poli::orderBy('poli_id')->get();

        $displayData = $polis->map(function ($poli) use ($today) {
            // Antrean yang sedang dipanggil / diperiksa saat ini di poli ini
            $active = Antrean::where('antrean_poli_id', $poli->poli_id)
                ->where('antrean_tanggal', $today)
                ->whereIn('antrean_status', ['dipanggil', 'sedang_diperiksa'])
                ->orderBy('antrean_waktu_panggil', 'desc')
                ->first();

            // Total antrean hari ini
            $totalHariIni = Antrean::where('antrean_poli_id', $poli->poli_id)
                ->where('antrean_tanggal', $today)
                ->count();

            // Total menunggu
            $menungguCount = Antrean::where('antrean_poli_id', $poli->poli_id)
                ->where('antrean_tanggal', $today)
                ->where('antrean_status', 'menunggu')
                ->count();

            $namaLoket = 'Loket ' . $poli->poli_id;
            $ttsText = null;
            if ($active) {
                $ttsText = sprintf(
                    'Nomor antrean %s, silakan menuju %s, %s.',
                    $active->antrean_nomor,
                    $namaLoket,
                    $poli->poli_nama
                );
            }

            return [
                'poli_id' => $poli->poli_id,
                'poli_nama' => $poli->poli_nama,
                'nama_loket' => $namaLoket,
                'nomor_dipanggil' => $active?->antrean_nomor ?? '-',
                'antrean_id' => $active?->antrean_id ?? null,
                'status' => $active?->antrean_status ?? 'standby',
                'panggilan_ke' => $active?->antrean_panggilan_ke ?? 0,
                'waktu_panggil' => $active?->antrean_waktu_panggil?->format('H:i:s'),
                'teks_tts' => $ttsText,
                'sisa_antrean' => $menungguCount,
                'total_antrean' => $totalHariIni,
            ];
        });

        // Antrean terakhir yang baru saja dipanggil secara global untuk trigger sound chime / TTS
        $latestCalled = Antrean::with('poli')
            ->where('antrean_tanggal', $today)
            ->where('antrean_status', 'dipanggil')
            ->orderBy('antrean_waktu_panggil', 'desc')
            ->first();

        $globalTts = null;
        if ($latestCalled) {
            $latestLoket = $latestCalled->antrean_poli_id ? ('Loket ' . $latestCalled->antrean_poli_id) : 'Loket';
            $globalTts = [
                'antrean_id' => $latestCalled->antrean_id,
                'antrean_nomor' => $latestCalled->antrean_nomor,
                'poli_nama' => $latestCalled->poli->poli_nama ?? '',
                'nama_loket' => $latestLoket,
                'teks_panggilan' => sprintf(
                    'Nomor antrean %s, silakan menuju %s, %s.',
                    $latestCalled->antrean_nomor,
                    $latestLoket,
                    $latestCalled->poli->poli_nama ?? 'Poliklinik'
                ),
                'waktu_panggil' => $latestCalled->antrean_waktu_panggil?->format('Y-m-d H:i:s'),
            ];
        }

        // Daftar antrean berikutnya yang berstatus menunggu hari ini
        $daftarBerikutnya = Antrean::with(['poli', 'dokter.user'])
            ->where('antrean_tanggal', $today)
            ->where('antrean_status', 'menunggu')
            ->orderBy('antrean_angka', 'asc')
            ->orderBy('antrean_id', 'asc')
            ->limit(10)
            ->get()
            ->map(function ($a) {
                return [
                    'antrean_id' => $a->antrean_id,
                    'antrean_nomor' => $a->antrean_nomor,
                    'antrean_angka' => $a->antrean_angka,
                    'poli_id' => $a->antrean_poli_id,
                    'poli_nama' => $a->poli->poli_nama ?? null,
                    'nama_loket' => $a->antrean_poli_id ? ('Loket ' . $a->antrean_poli_id) : 'Loket',
                    'dokter_nama' => $a->dokter->user->user_nama ?? null,
                    'status' => $a->antrean_status,
                ];
            });

        return response()->json([
            'status' => 'success',
            'data' => [
                'tanggal' => $today,
                'timestamp' => Carbon::now()->toIso8601String(),
                'display_poli' => $displayData,
                'panggilan_terbaru' => $globalTts,
                'daftar_antrean_berikutnya' => $daftarBerikutnya,
            ],
        ], 200);
    }

    private function generateTrackerMessage(string $status, int $sisa): string
    {
        return match ($status) {
            'menunggu_checkin' => 'Silakan lakukan check-in di loket pendaftaran setibanya di klinik.',
            'menunggu' => $sisa === 0
                ? 'Giliran Anda sebentar lagi! Harap bersiap di dekat ruang periksa.'
                : "Masih terdapat {$sisa} pasien di depan Anda. Harap menunggu panggilan.",
            'dipanggil' => 'Nomor Anda sedang dipanggil! Segera masuki ruang periksa.',
            'sedang_diperiksa' => 'Pemeriksaan dokter sedang berlangsung.',
            'selesai' => 'Pemeriksaan telah selesai. Terima kasih telah menggunakan layanan KLINIKU.',
            'dilewati' => 'Nomor antrean Anda telah dilewati karena tidak hadir saat dipanggil. Silakan hubungi petugas loket.',
            'batal' => 'Antrean ini telah dibatalkan.',
            default => 'Status antrean tidak diketahui.',
        };
    }
}
```

#### 5) LoketController
`backend/app/Http/Controllers/Api/LoketController.php`
```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Mail\QueueCalledMail;
use App\Models\Antrean;
use App\Models\Dokter;
use App\Models\Pasien;
use App\Models\User;
use App\Services\QuotaEngineService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Validator;

class LoketController extends Controller
{
    protected QuotaEngineService $quotaEngine;

    public function __construct(QuotaEngineService $quotaEngine)
    {
        $this->quotaEngine = $quotaEngine;
    }

    /**
     * QR Check-in di Loket Fisik (US-08).
     * Mengubah status antrean online dari 'menunggu_checkin' menjadi 'menunggu'.
     */
    public function checkInQr(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'qr_code' => 'required|string',
        ], [
            'qr_code.required' => 'Kode QR e-tiket wajib diisi.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $qrCode = trim($request->qr_code);

        $antrean = Antrean::with(['pasien.user', 'poli', 'dokter.user'])
            ->where('antrean_qr_code', $qrCode)
            ->first();

        if (!$antrean) {
            return response()->json([
                'status' => 'error',
                'message' => 'Kode QR e-tiket tidak valid atau tidak terdaftar di sistem.',
            ], 404);
        }

        $today = Carbon::today()->toDateString();
        $antreanDate = $antrean->antrean_tanggal->format('Y-m-d');

        if ($antreanDate !== $today) {
            return response()->json([
                'status' => 'error',
                'message' => "Check-in gagal. Jadwal kunjungan Anda adalah tanggal {$antreanDate}, sedangkan hari ini adalah {$today}.",
            ], 422);
        }

        if ($antrean->antrean_status === 'batal') {
            return response()->json([
                'status' => 'error',
                'message' => 'Antrean ini telah dibatalkan sebelumnya.',
            ], 422);
        }

        if ($antrean->antrean_status !== 'menunggu_checkin') {
            return response()->json([
                'status' => 'error',
                'message' => "Antrean {$antrean->antrean_nomor} sudah melakukan check-in sebelumnya (Status: {$antrean->antrean_status}).",
                'data' => [
                    'antrean_id' => $antrean->antrean_id,
                    'antrean_nomor' => $antrean->antrean_nomor,
                    'antrean_status' => $antrean->antrean_status,
                    'waktu_checkin' => $antrean->antrean_waktu_checkin?->format('H:i:s'),
                ],
            ], 422);
        }

        $antrean->antrean_status = 'menunggu';
        $antrean->antrean_waktu_checkin = Carbon::now();
        $antrean->save();

        return response()->json([
            'status' => 'success',
            'message' => "Check-in berhasil untuk antrean {$antrean->antrean_nomor}. Pasien telah masuk dalam daftar tunggu pemeriksaan.",
            'data' => [
                'antrean_id' => $antrean->antrean_id,
                'antrean_nomor' => $antrean->antrean_nomor,
                'antrean_angka' => $antrean->antrean_angka,
                'antrean_status' => $antrean->antrean_status,
                'waktu_checkin' => $antrean->antrean_waktu_checkin->format('H:i:s'),
                'pasien' => [
                    'nama' => $antrean->pasien->user->user_nama ?? 'Pasien',
                    'norm' => $antrean->pasien->pasien_norm ?? null,
                    'nik' => $antrean->pasien->user->user_nik ?? null,
                ],
                'poli' => [
                    'poli_id' => $antrean->poli->poli_id,
                    'poli_nama' => $antrean->poli->poli_nama,
                ],
                'dokter' => [
                    'nama' => $antrean->dokter->user->user_nama ?? null,
                ],
            ],
        ], 200);
    }

    /**
     * Pendaftaran Walk-in di Loket (US-08).
     * Mendaftarkan pasien langsung dan mencetak tiket antrean fisik hari ini.
     */
    public function pendaftaranWalkin(Request $request): JsonResponse
    {
        $today = Carbon::today()->toDateString();

        $rules = [
            'dokter_user_id' => 'required|string|exists:dokter,dokter_user_id',
            'keluhan' => 'nullable|string|max:500',
        ];

        // Jika sudah ada pasien_user_id (pasien lama)
        if ($request->filled('pasien_user_id')) {
            $rules['pasien_user_id'] = 'required|string|exists:pasien,pasien_user_id';
        } else {
            // Pasien baru mendaftar di loket
            $rules['nik'] = 'required|digits:16|unique:user,user_nik';
            $rules['nama'] = 'required|string|max:100';
            $rules['nowa'] = 'required|string|min:9|max:15';
            $rules['email'] = 'nullable|email|max:100';
            $rules['jeniskelamin'] = 'nullable|in:Laki-laki,Perempuan';
            $rules['tgllahir'] = 'nullable|date_format:Y-m-d';
            $rules['alamat'] = 'nullable|string|max:255';
            $rules['nobpjs'] = 'nullable|string|max:30';
            $rules['goldarah'] = 'nullable|in:A,B,AB,O';
        }

        $validator = Validator::make($request->all(), $rules);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        try {
            $antrean = DB::transaction(function () use ($request, $today) {
                // 1. Cek kuota dokter hari ini (dengan row lock agar tidak oversell)
                $quotaStatus = $this->quotaEngine->getDoctorQuotaStatus($request->dokter_user_id, $today, true);
                if (!$quotaStatus['available']) {
                    throw new \DomainException($quotaStatus['message']);
                }

                $dokter = Dokter::with('poli')->findOrFail($request->dokter_user_id);
                $jadwal = $quotaStatus['jadwal'];

                // 2. Resolve Pasien ID
                $pasienUserId = null;
                if ($request->filled('pasien_user_id')) {
                    $pasienUserId = $request->pasien_user_id;
                } else {
                    // Create new user & pasien record
                    $latestUser = User::where('user_id', 'LIKE', 'USR-PAS-%')
                        ->orderByRaw('CAST(SUBSTRING(user_id, 9) AS UNSIGNED) DESC')
                        ->lockForUpdate()
                        ->first();
                    $nextUserSeq = $latestUser ? (((int) substr($latestUser->user_id, 8)) + 1) : 1;
                    $pasienUserId = sprintf('USR-PAS-%04d', $nextUserSeq);

                    $currentYear = date('Y');
                    $latestPasien = Pasien::where('pasien_norm', 'LIKE', "RM-{$currentYear}-%")
                        ->orderByRaw('CAST(SUBSTRING(pasien_norm, 9) AS UNSIGNED) DESC')
                        ->lockForUpdate()
                        ->first();
                    $nextRmSeq = $latestPasien ? (((int) substr($latestPasien->pasien_norm, 8)) + 1) : 1;
                    $norm = sprintf('RM-%s-%04d', $currentYear, $nextRmSeq);

                    // Parse NIK if gender / birthdate missing
                    $nikDetails = RegisterController::parseNikDetails($request->nik);
                    $gender = $request->jeniskelamin ?? ($nikDetails['gender'] ?? 'Laki-laki');
                    $birthDate = $request->tgllahir ?? ($nikDetails['birth_date'] ?? date('Y-m-d'));

                    $user = User::create([
                        'user_id' => $pasienUserId,
                        'user_role' => 'pasien',
                        'user_nama' => $request->nama,
                        'user_nik' => $request->nik,
                        'user_nowa' => $request->nowa,
                        'user_email' => $request->email,
                        'user_password' => Hash::make('Pasien' . date('Y') . '!'),
                        'user_status' => 'aktif',
                    ]);

                    Pasien::create([
                        'pasien_user_id' => $pasienUserId,
                        'pasien_role' => 'pasien',
                        'pasien_norm' => $norm,
                        'pasien_jeniskelamin' => $gender,
                        'pasien_tgllahir' => $birthDate,
                        'pasien_alamat' => $request->alamat ?? '-',
                        'pasien_nobpjs' => $request->nobpjs,
                        'pasien_goldarah' => $request->goldarah,
                        'pasien_poli_id' => $dokter->dokter_poli_id,
                    ]);
                }

                // 3. Allocate sequential queue number
                $queueData = $this->quotaEngine->allocateQueueNumber($dokter->dokter_poli_id, $today);
                $qrCode = $this->quotaEngine->generateQrCodeToken();

                return Antrean::create([
                    'antrean_nomor' => $queueData['antrean_nomor'],
                    'antrean_angka' => $queueData['antrean_angka'],
                    'antrean_pasien_user_id' => $pasienUserId,
                    'antrean_dokter_user_id' => $request->dokter_user_id,
                    'antrean_poli_id' => $dokter->dokter_poli_id,
                    'antrean_jadwal_id' => $jadwal->jadwal_id,
                    'antrean_tanggal' => $today,
                    'antrean_jenis' => 'walkin',
                    'antrean_status' => 'menunggu', // Walk-in is immediately checked-in
                    'antrean_qr_code' => $qrCode,
                    'antrean_waktu_checkin' => Carbon::now(),
                    'antrean_catatan' => $request->keluhan,
                ]);
            }, 3);

            $antrean->load(['pasien.user', 'poli', 'dokter.user', 'jadwal']);

            return response()->json([
                'status' => 'success',
                'message' => "Pendaftaran walk-in berhasil. Nomor antrean {$antrean->antrean_nomor} siap dicetak pada printer termal.",
                'data' => [
                    'antrean_id' => $antrean->antrean_id,
                    'antrean_nomor' => $antrean->antrean_nomor,
                    'antrean_angka' => $antrean->antrean_angka,
                    'antrean_tanggal' => $antrean->antrean_tanggal->format('Y-m-d'),
                    'antrean_status' => $antrean->antrean_status,
                    'antrean_jenis' => $antrean->antrean_jenis,
                    'antrean_qr_code' => $antrean->antrean_qr_code,
                    'waktu_cetak' => Carbon::now()->format('Y-m-d H:i:s'),
                    'pasien' => [
                        'user_id' => $antrean->pasien->pasien_user_id,
                        'nama' => $antrean->pasien->user->user_nama ?? null,
                        'norm' => $antrean->pasien->pasien_norm ?? null,
                    ],
                    'poli' => [
                        'poli_id' => $antrean->poli->poli_id,
                        'poli_nama' => $antrean->poli->poli_nama,
                    ],
                    'dokter' => [
                        'nama' => $antrean->dokter->user->user_nama ?? null,
                    ],
                ],
            ], 201);
        } catch (\DomainException $de) {
            return response()->json([
                'status' => 'error',
                'message' => $de->getMessage(),
            ], 422);
        } catch (\Throwable $e) {
            Log::error("Error pendaftaran walk-in: " . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'Terjadi kesalahan sistem saat mendaftarkan pasien walk-in: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Memanggil antrean pasien (Multi-Channel Call: TV TTS + SMTP Email) (US-04).
     */
    public function panggil(string $id, Request $request): JsonResponse
    {
        $antrean = Antrean::with(['pasien.user', 'poli', 'dokter.user'])->find($id);

        if (!$antrean) {
            return response()->json([
                'status' => 'error',
                'message' => 'Data antrean tidak ditemukan.',
            ], 404);
        }

        if (in_array($antrean->antrean_status, ['selesai', 'batal'])) {
            return response()->json([
                'status' => 'error',
                'message' => "Antrean sudah berstatus {$antrean->antrean_status} dan tidak dapat dipanggil.",
            ], 422);
        }

        $antrean->antrean_status = 'dipanggil';
        $antrean->antrean_waktu_panggil = Carbon::now();
        $antrean->antrean_panggilan_ke = ($antrean->antrean_panggilan_ke ?? 0) + 1;
        $antrean->save();

        // Notifikasi Multi-Channel: Kirim Email Panggilan via SMTP (Menggantikan WhatsApp)
        $emailRecipient = $antrean->pasien->user->user_email ?? null;
        if (!empty($emailRecipient)) {
            try {
                Mail::to($emailRecipient)->send(new QueueCalledMail($antrean));
            } catch (\Throwable $mailErr) {
                Log::error("Gagal mengirim email panggilan antrean #{$antrean->antrean_id}: " . $mailErr->getMessage());
            }
        }

        $ttsText = sprintf(
            'Nomor antrean %s, silakan menuju %s.',
            $antrean->antrean_nomor,
            $antrean->poli->poli_nama ?? 'Poliklinik'
        );

        return response()->json([
            'status' => 'success',
            'message' => "Antrean {$antrean->antrean_nomor} berhasil dipanggil (panggilan ke-{$antrean->antrean_panggilan_ke}).",
            'data' => [
                'antrean_id' => $antrean->antrean_id,
                'antrean_nomor' => $antrean->antrean_nomor,
                'antrean_status' => $antrean->antrean_status,
                'antrean_panggilan_ke' => $antrean->antrean_panggilan_ke,
                'waktu_panggil' => $antrean->antrean_waktu_panggil->format('H:i:s'),
                'teks_tts' => $ttsText,
                'email_terkirim' => !empty($emailRecipient),
            ],
        ], 200);
    }

    /**
     * Memanggil ulang antrean pasien (Recall) (US-04).
     */
    public function panggilUlang(string $id, Request $request): JsonResponse
    {
        return $this->panggil($id, $request);
    }

    /**
     * Melewati nomor antrean karena pasien tidak hadir (Skip) (US-04).
     */
    public function lewati(string $id, Request $request): JsonResponse
    {
        $antrean = Antrean::find($id);

        if (!$antrean) {
            return response()->json([
                'status' => 'error',
                'message' => 'Data antrean tidak ditemukan.',
            ], 404);
        }

        $antrean->antrean_status = 'dilewati';
        $antrean->save();

        return response()->json([
            'status' => 'success',
            'message' => "Antrean {$antrean->antrean_nomor} telah dilewati.",
            'data' => [
                'antrean_id' => $antrean->antrean_id,
                'antrean_nomor' => $antrean->antrean_nomor,
                'antrean_status' => $antrean->antrean_status,
            ],
        ], 200);
    }

    /**
     * Memperbarui status antrean menjadi 'sedang_diperiksa'.
     * Dapat diakses oleh role 'staf' (Admin Loket) maupun 'dokter' (Dokter Poli yang bersangkutan).
     */
    public function layani(string $id, Request $request): JsonResponse
    {
        $user = $request->user();
        $antrean = Antrean::find($id);

        if (!$antrean) {
            return response()->json([
                'status' => 'error',
                'message' => 'Data antrean tidak ditemukan.',
            ], 404);
        }

        if ($user && $user->user_role === 'dokter' && $antrean->antrean_dokter_user_id !== $user->user_id) {
            return response()->json([
                'status' => 'error',
                'message' => 'Anda tidak memiliki wewenang untuk memeriksa antrean dokter lain.',
            ], 403);
        }

        if (in_array($antrean->antrean_status, ['selesai', 'batal'], true)) {
            return response()->json([
                'status' => 'error',
                'message' => "Antrean berstatus '{$antrean->antrean_status}' tidak dapat diubah ke sedang diperiksa.",
            ], 422);
        }

        $antrean->antrean_status = 'sedang_diperiksa';
        $antrean->save();

        return response()->json([
            'status' => 'success',
            'message' => "Antrean {$antrean->antrean_nomor} sedang dalam pemeriksaan dokter.",
            'data' => [
                'antrean_id' => $antrean->antrean_id,
                'antrean_nomor' => $antrean->antrean_nomor,
                'antrean_status' => $antrean->antrean_status,
            ],
        ], 200);
    }

    /**
     * Menandai antrean selesai langsung dari loket admin (US-04 / US-08).
     */
    public function selesai(string $id, Request $request): JsonResponse
    {
        $antrean = Antrean::find($id);

        if (!$antrean) {
            return response()->json([
                'status' => 'error',
                'message' => 'Data antrean tidak ditemukan.',
            ], 404);
        }

        if ($antrean->antrean_status === 'batal') {
            return response()->json([
                'status' => 'error',
                'message' => 'Antrean yang telah dibatalkan tidak dapat ditandai selesai.',
            ], 422);
        }

        $antrean->antrean_status = 'selesai';
        if (!$antrean->antrean_waktu_selesai) {
            $antrean->antrean_waktu_selesai = Carbon::now();
        }
        $antrean->save();

        return response()->json([
            'status' => 'success',
            'message' => "Antrean {$antrean->antrean_nomor} telah ditandai selesai.",
            'data' => [
                'antrean_id' => $antrean->antrean_id,
                'antrean_nomor' => $antrean->antrean_nomor,
                'antrean_status' => $antrean->antrean_status,
                'waktu_selesai' => $antrean->antrean_waktu_selesai?->format('H:i:s'),
            ],
        ], 200);
    }

    /**
     * Mencari data pasien lama berdasarkan NIK, Nama, atau No. RM untuk pendaftaran walk-in (US-08).
     */
    public function cariPasien(Request $request): JsonResponse
    {
        $nik = trim((string) ($request->input('nik') ?? ''));
        $keyword = trim((string) ($request->input('q') ?? ''));

        if ($nik === '' && $keyword === '') {
            return response()->json([
                'status' => 'error',
                'message' => 'Parameter pencarian nik atau q wajib diisi.',
            ], 422);
        }

        $formatPatient = function (Pasien $p): array {
            $tglLahir = $p->pasien_tgllahir
                ? (is_string($p->pasien_tgllahir) ? substr($p->pasien_tgllahir, 0, 10) : $p->pasien_tgllahir->format('Y-m-d'))
                : null;

            return [
                'pasien_user_id' => $p->pasien_user_id,
                'user_id' => $p->pasien_user_id,
                'nama' => $p->user->user_nama ?? null,
                'nik' => $p->user->user_nik ?? null,
                'nowa' => $p->user->user_nowa ?? null,
                'email' => $p->user->user_email ?? null,
                'norm' => $p->pasien_norm,
                'jeniskelamin' => $p->pasien_jeniskelamin,
                'tgllahir' => $tglLahir,
                'alamat' => $p->pasien_alamat,
                'nobpjs' => $p->pasien_nobpjs,
                'goldarah' => $p->pasien_goldarah,
                'alergiobat' => $p->pasien_alergiobat,
            ];
        };

        // Pencarian persis menggunakan NIK (16 digit atau input nik)
        if ($nik !== '') {
            $pasien = Pasien::with('user')
                ->whereHas('user', function ($q) use ($nik) {
                    $q->where('user_nik', $nik);
                })
                ->first();

            if (!$pasien) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Pasien dengan NIK tersebut tidak ditemukan.',
                ], 404);
            }

            $formatted = $formatPatient($pasien);
            $formatted['matches'] = [$formatted];

            return response()->json([
                'status' => 'success',
                'message' => 'Data pasien ditemukan.',
                'data' => $formatted,
            ], 200);
        }

        // Pencarian bebas menggunakan keyword (NIK, nama, atau No. RM)
        $matches = Pasien::with('user')
            ->where(function ($query) use ($keyword) {
                $query->where('pasien_norm', 'LIKE', "%{$keyword}%")
                    ->orWhereHas('user', function ($uq) use ($keyword) {
                        $uq->where('user_nik', 'LIKE', "%{$keyword}%")
                            ->orWhere('user_nama', 'LIKE', "%{$keyword}%");
                    });
            })
            ->limit(20)
            ->get()
            ->map($formatPatient)
            ->values();

        return response()->json([
            'status' => 'success',
            'message' => $matches->isEmpty() ? 'Data pasien tidak ditemukan.' : 'Data pasien ditemukan.',
            'data' => $matches,
        ], 200);
    }

    /**
     * Mengambil daftar antrean hari ini untuk dikelola petugas loket.
     */
    public function antreanHariIni(Request $request): JsonResponse
    {
        $today = Carbon::today()->toDateString();

        $query = Antrean::with(['pasien.user', 'poli', 'dokter.user', 'jadwal'])
            ->where('antrean_tanggal', $today);

        if ($request->filled('poli_id')) {
            $query->where('antrean_poli_id', $request->poli_id);
        }

        if ($request->filled('status')) {
            $query->where('antrean_status', $request->status);
        }

        $antreans = $query->orderBy('antrean_angka', 'asc')->get();

        return response()->json([
            'status' => 'success',
            'data' => [
                'tanggal' => $today,
                'total' => $antreans->count(),
                'antrean' => $antreans->map(function ($a) {
                    return [
                        'antrean_id' => $a->antrean_id,
                        'antrean_nomor' => $a->antrean_nomor,
                        'antrean_angka' => $a->antrean_angka,
                        'antrean_status' => $a->antrean_status,
                        'antrean_jenis' => $a->antrean_jenis,
                        'antrean_panggilan_ke' => $a->antrean_panggilan_ke,
                        'antrean_qr_code' => $a->antrean_qr_code,
                        'waktu_checkin' => $a->antrean_waktu_checkin?->format('H:i:s'),
                        'waktu_panggil' => $a->antrean_waktu_panggil?->format('H:i:s'),
                        'pasien' => [
                            'user_id' => $a->pasien->pasien_user_id ?? null,
                            'nama' => $a->pasien->user->user_nama ?? 'Pasien Walk-in',
                            'norm' => $a->pasien->pasien_norm ?? null,
                            'nik' => $a->pasien->user->user_nik ?? null,
                        ],
                        'poli' => [
                            'poli_id' => $a->poli->poli_id,
                            'poli_nama' => $a->poli->poli_nama,
                        ],
                        'dokter' => [
                            'nama' => $a->dokter->user->user_nama ?? null,
                        ],
                    ];
                }),
            ],
        ], 200);
    }
}
```

#### 6) DokterPoliController
`backend/app/Http/Controllers/Api/DokterPoliController.php`
```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Antrean;
use App\Models\Dokter;
use App\Models\Pasien;
use App\Models\RekamMedis;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Validator;

class DokterPoliController extends Controller
{
    /**
     * Mengambil daftar antrean pasien hari ini untuk dokter yang sedang login (US-05).
     */
    public function antreanHariIni(Request $request): JsonResponse
    {
        $user = $request->user();
        $today = Carbon::today()->toDateString();

        $dokter = Dokter::with('poli')->find($user->user_id);

        if (!$dokter) {
            return response()->json([
                'status' => 'error',
                'message' => 'Profil dokter tidak ditemukan untuk pengguna ini.',
            ], 404);
        }

        $query = Antrean::with(['pasien.user'])
            ->where('antrean_dokter_user_id', $dokter->dokter_user_id)
            ->where('antrean_tanggal', $today);

        if ($request->filled('status')) {
            $query->where('antrean_status', $request->status);
        }

        $antreans = $query->orderBy('antrean_angka', 'asc')->get();

        return response()->json([
            'status' => 'success',
            'data' => [
                'dokter' => [
                    'dokter_user_id' => $dokter->dokter_user_id,
                    'nama' => $user->user_nama,
                    'spesialisasi' => $dokter->dokter_spesialisasi,
                    'poli' => $dokter->poli->poli_nama ?? null,
                ],
                'tanggal' => $today,
                'total' => $antreans->count(),
                'antrean' => $antreans->map(function ($a) {
                    return [
                        'antrean_id' => $a->antrean_id,
                        'antrean_nomor' => $a->antrean_nomor,
                        'antrean_angka' => $a->antrean_angka,
                        'antrean_status' => $a->antrean_status,
                        'antrean_jenis' => $a->antrean_jenis,
                        'antrean_panggilan_ke' => $a->antrean_panggilan_ke,
                        'catatan_keluhan_awal' => $a->antrean_catatan,
                        'waktu_checkin' => $a->antrean_waktu_checkin?->format('H:i:s'),
                        'waktu_panggil' => $a->antrean_waktu_panggil?->format('H:i:s'),
                        'waktu_selesai' => $a->antrean_waktu_selesai?->format('H:i:s'),
                        'pasien' => [
                            'user_id' => $a->antrean_pasien_user_id,
                            'nama' => $a->pasien->user->user_nama ?? 'Pasien Walk-in',
                            'norm' => $a->pasien->pasien_norm ?? null,
                            'nik' => $a->pasien->user->user_nik ?? null,
                            'jenis_kelamin' => $a->pasien->pasien_jeniskelamin ?? null,
                            'tgl_lahir' => $a->pasien->pasien_tgllahir ?? null,
                            'gol_darah' => $a->pasien->pasien_goldarah ?? null,
                            'alergi_obat' => $a->pasien->pasien_alergiobat ?? null,
                        ],
                    ];
                }),
            ],
        ], 200);
    }

    /**
     * Melihat riwayat rekam medis pasien sebelumnya (US-05).
     * Nilai keluhan, diagnosa, vital signs, dsb didekripsi otomatis dari enkripsi AES-256.
     */
    public function riwayatPasien(string $pasienUserId, Request $request): JsonResponse
    {
        $pasien = Pasien::with('user')->find($pasienUserId);

        if (!$pasien) {
            return response()->json([
                'status' => 'error',
                'message' => 'Data pasien tidak ditemukan.',
            ], 404);
        }

        $records = RekamMedis::with(['dokter.user', 'poli'])
            ->where('rekam_medis_pasien_user_id', $pasienUserId)
            ->orderBy('rekam_medis_tanggal', 'desc')
            ->orderBy('rekam_medis_id', 'desc')
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => [
                'pasien' => [
                    'user_id' => $pasien->pasien_user_id,
                    'nama' => $pasien->user->user_nama ?? null,
                    'norm' => $pasien->pasien_norm,
                    'nik' => $pasien->user->user_nik ?? null,
                    'jenis_kelamin' => $pasien->pasien_jeniskelamin,
                    'tgl_lahir' => $pasien->pasien_tgllahir,
                    'gol_darah' => $pasien->pasien_goldarah,
                    'alergi_obat' => $pasien->pasien_alergiobat,
                ],
                'total_riwayat' => $records->count(),
                'riwayat' => $records->map(function ($r) {
                    return [
                        'rekam_medis_id' => $r->rekam_medis_id,
                        'tanggal' => $r->rekam_medis_tanggal->format('Y-m-d'),
                        'dokter_nama' => $r->dokter->user->user_nama ?? null,
                        'poli_nama' => $r->poli->poli_nama ?? null,
                        'keluhan' => $r->rekam_medis_keluhan,
                        'diagnosa' => $r->rekam_medis_diagnosa,
                        'tanda_vital' => $r->rekam_medis_tanda_vital,
                        'tindakan' => $r->rekam_medis_tindakan,
                        'resep_obat' => $r->rekam_medis_resep_obat,
                        'catatan_dokter' => $r->rekam_medis_catatan_dokter,
                        'waktu_pencatatan' => $r->created_at?->format('Y-m-d H:i:s'),
                    ];
                }),
            ],
        ], 200);
    }

    /**
     * Menyimpan hasil pemeriksaan dokter (Rekam Medis) dan menyelesaikan antrean (US-05).
     * Enkripsi AES-256 diterapkan otomatis ke keluhan, diagnosa, tanda vital, tindakan, resep.
     */
    public function simpanPemeriksaan(Request $request): JsonResponse
    {
        $user = $request->user();
        $dokter = Dokter::findOrFail($user->user_id);

        $validator = Validator::make($request->all(), [
            'antrean_id' => 'required|integer|exists:antrean,antrean_id',
            'keluhan' => 'required|string',
            'diagnosa' => 'required|string',
            'tanda_vital' => 'nullable|string',
            'tindakan' => 'nullable|string',
            'resep_obat' => 'nullable|string',
            'catatan_dokter' => 'nullable|string',
        ], [
            'antrean_id.required' => 'ID Antrean wajib diisi.',
            'antrean_id.exists' => 'Data antrean tidak ditemukan.',
            'keluhan.required' => 'Keluhan pasien wajib diisi.',
            'diagnosa.required' => 'Diagnosa dokter (ICD-10) wajib diisi.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $antrean = Antrean::with('pasien')->findOrFail($request->antrean_id);

        if ($antrean->antrean_status === 'selesai') {
            return response()->json([
                'status' => 'error',
                'message' => 'Pemeriksaan untuk nomor antrean ini telah selesai dan rekam medis sudah tercatat.',
            ], 422);
        }

        try {
            $rekamMedis = DB::transaction(function () use ($antrean, $dokter, $request) {
                // Simpan Rekam Medis dengan Enkripsi Simetris AES-256
                $rm = RekamMedis::create([
                    'rekam_medis_antrean_id' => $antrean->antrean_id,
                    'rekam_medis_pasien_user_id' => $antrean->antrean_pasien_user_id,
                    'rekam_medis_dokter_user_id' => $dokter->dokter_user_id,
                    'rekam_medis_poli_id' => $dokter->dokter_poli_id,
                    'rekam_medis_tanggal' => Carbon::today()->toDateString(),
                    'rekam_medis_keluhan' => $request->keluhan,
                    'rekam_medis_diagnosa' => $request->diagnosa,
                    'rekam_medis_tanda_vital' => $request->tanda_vital ?? '-',
                    'rekam_medis_tindakan' => $request->tindakan ?? '-',
                    'rekam_medis_resep_obat' => $request->resep_obat ?? '-',
                    'rekam_medis_catatan_dokter' => $request->catatan_dokter,
                ]);

                // Update status antrean menjadi selesai
                $antrean->antrean_status = 'selesai';
                $antrean->antrean_waktu_selesai = Carbon::now();
                $antrean->save();

                return $rm;
            });

            $rekamMedis->load(['pasien.user', 'dokter.user', 'poli']);

            return response()->json([
                'status' => 'success',
                'message' => "Pemeriksaan pasien {$rekamMedis->pasien->user->user_nama} selesai. Rekam medis berhasil dienkripsi dan disimpan.",
                'data' => [
                    'rekam_medis_id' => $rekamMedis->rekam_medis_id,
                    'antrean_nomor' => $antrean->antrean_nomor,
                    'antrean_status' => $antrean->antrean_status,
                    'tanggal' => $rekamMedis->rekam_medis_tanggal->format('Y-m-d'),
                    'pasien_nama' => $rekamMedis->pasien->user->user_nama ?? null,
                    'dokter_nama' => $rekamMedis->dokter->user->user_nama ?? null,
                    'poli_nama' => $rekamMedis->poli->poli_nama ?? null,
                    'keluhan' => $rekamMedis->rekam_medis_keluhan,
                    'diagnosa' => $rekamMedis->rekam_medis_diagnosa,
                    'tanda_vital' => $rekamMedis->rekam_medis_tanda_vital,
                    'tindakan' => $rekamMedis->rekam_medis_tindakan,
                    'resep_obat' => $rekamMedis->rekam_medis_resep_obat,
                    'catatan_dokter' => $rekamMedis->rekam_medis_catatan_dokter,
                    'waktu_selesai' => $antrean->antrean_waktu_selesai->format('H:i:s'),
                ],
            ], 201);
        } catch (\Throwable $e) {
            Log::error("Error simpan rekam medis: " . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'Terjadi kesalahan sistem saat menyimpan rekam medis: ' . $e->getMessage(),
            ], 500);
        }
    }
}
```

#### 7) PatientMedicalRecordController
`backend/app/Http/Controllers/Api/PatientMedicalRecordController.php`
```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\RekamMedis;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PatientMedicalRecordController extends Controller
{
    /**
     * Melihat riwayat rekam medis pribadi pasien (US-07).
     * Enkripsi AES-256 didekripsi secara transparan dan aman.
     */
    public function riwayatMedis(Request $request): JsonResponse
    {
        $user = $request->user();

        if (!$user || $user->user_role !== 'pasien') {
            return response()->json([
                'status' => 'error',
                'message' => 'Akses ditolak. Fitur ini khusus untuk akun pasien.',
            ], 403);
        }

        $records = RekamMedis::with(['dokter.user', 'poli', 'pasien.user'])
            ->where('rekam_medis_pasien_user_id', $user->user_id)
            ->orderBy('rekam_medis_tanggal', 'desc')
            ->orderBy('rekam_medis_id', 'desc')
            ->get();

        $data = $records->map(function ($r) {
            return [
                'rekam_medis_id' => $r->rekam_medis_id,
                'tanggal' => $r->rekam_medis_tanggal->format('Y-m-d'),
                'pasien' => [
                    'user_id' => $r->pasien->pasien_user_id ?? null,
                    'norm' => $r->pasien->pasien_norm ?? null,
                    'nama' => $r->pasien->user->user_nama ?? null,
                ],
                'poli' => [
                    'poli_id' => $r->poli->poli_id ?? null,
                    'poli_nama' => $r->poli->poli_nama ?? null,
                ],
                'dokter' => [
                    'dokter_user_id' => $r->dokter->dokter_user_id ?? null,
                    'nama' => $r->dokter->user->user_nama ?? null,
                    'spesialisasi' => $r->dokter->dokter_spesialisasi ?? null,
                ],
                'keluhan' => $r->rekam_medis_keluhan,
                'diagnosa' => $r->rekam_medis_diagnosa,
                'tanda_vital' => $r->rekam_medis_tanda_vital,
                'tindakan' => $r->rekam_medis_tindakan,
                'resep_obat' => $r->rekam_medis_resep_obat,
                'catatan_dokter' => $r->rekam_medis_catatan_dokter,
                'waktu_pemeriksaan' => $r->created_at?->format('Y-m-d H:i:s'),
            ];
        });

        return response()->json([
            'status' => 'success',
            'data' => [
                'total' => $records->count(),
                'riwayat' => $data,
            ],
        ], 200);
    }

    /**
     * Mengambil detail satu berkas rekam medis pribadi (US-07).
     */
    public function detailMedis(string $id, Request $request): JsonResponse
    {
        $user = $request->user();

        $record = RekamMedis::with(['dokter.user', 'poli', 'pasien.user'])->find($id);

        if (!$record) {
            return response()->json([
                'status' => 'error',
                'message' => 'Berkas rekam medis tidak ditemukan.',
            ], 404);
        }

        // Pasien hanya boleh mengakses rekam medis miliknya sendiri
        if ($user->user_role === 'pasien' && $record->rekam_medis_pasien_user_id !== $user->user_id) {
            return response()->json([
                'status' => 'error',
                'message' => 'Anda tidak memiliki hak otorisasi untuk mengakses rekam medis ini.',
            ], 403);
        }

        return response()->json([
            'status' => 'success',
            'data' => [
                'rekam_medis_id' => $record->rekam_medis_id,
                'tanggal' => $record->rekam_medis_tanggal->format('Y-m-d'),
                'pasien' => [
                    'user_id' => $record->pasien->pasien_user_id ?? null,
                    'norm' => $record->pasien->pasien_norm ?? null,
                    'nama' => $record->pasien->user->user_nama ?? null,
                ],
                'poli' => [
                    'poli_id' => $record->poli->poli_id ?? null,
                    'poli_nama' => $record->poli->poli_nama ?? null,
                ],
                'dokter' => [
                    'dokter_user_id' => $record->dokter->dokter_user_id ?? null,
                    'nama' => $record->dokter->user->user_nama ?? null,
                    'spesialisasi' => $record->dokter->dokter_spesialisasi ?? null,
                ],
                'keluhan' => $record->rekam_medis_keluhan,
                'diagnosa' => $record->rekam_medis_diagnosa,
                'tanda_vital' => $record->rekam_medis_tanda_vital,
                'tindakan' => $record->rekam_medis_tindakan,
                'resep_obat' => $record->rekam_medis_resep_obat,
                'catatan_dokter' => $record->rekam_medis_catatan_dokter,
                'waktu_pemeriksaan' => $record->created_at?->format('Y-m-d H:i:s'),
            ],
        ], 200);
    }
}
```

#### 8) AdminDokterController
`backend/app/Http/Controllers/Api/AdminDokterController.php`
```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Dokter;
use App\Models\Poli;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Validator;

class AdminDokterController extends Controller
{
    /**
     * Menampilkan daftar dokter yang terdaftar (US-06).
     */
    public function index(Request $request): JsonResponse
    {
        $query = Dokter::with(['user', 'poli']);

        if ($request->filled('poli_id')) {
            $query->where('dokter_poli_id', $request->poli_id);
        }

        $dokters = $query->orderBy('dokter_user_id', 'asc')->get()->map(function ($d) {
            return [
                'dokter_user_id' => $d->dokter_user_id,
                'nip' => $d->dokter_nip,
                'nama' => $d->user->user_nama ?? null,
                'nik' => $d->user->user_nik ?? null,
                'nowa' => $d->user->user_nowa ?? null,
                'email' => $d->user->user_email ?? null,
                'sip' => $d->dokter_sip,
                'spesialisasi' => $d->dokter_spesialisasi,
                'kuota_harian' => $d->dokter_kuotaharian,
                'status' => $d->user->user_status ?? 'aktif',
                'poli' => [
                    'poli_id' => $d->poli->poli_id ?? null,
                    'poli_nama' => $d->poli->poli_nama ?? null,
                ],
            ];
        });

        return response()->json([
            'status' => 'success',
            'data' => $dokters,
        ], 200);
    }

    /**
     * Mendaftarkan akun dokter baru oleh Admin Loket (US-06).
     */
    public function store(Request $request): JsonResponse
    {
        $input = $request->all();

        // Normalisasi alias poli: poli_id / dokter_poli_id / poli (nama atau id)
        if (empty($input['poli_id'])) {
            if (!empty($input['dokter_poli_id'])) {
                $input['poli_id'] = $input['dokter_poli_id'];
            } elseif (!empty($input['poli'])) {
                if (is_numeric($input['poli'])) {
                    $input['poli_id'] = (int) $input['poli'];
                } else {
                    $matchedPoli = Poli::where('poli_nama', 'LIKE', '%' . trim((string) $input['poli']) . '%')->first();
                    if ($matchedPoli) {
                        $input['poli_id'] = $matchedPoli->poli_id;
                    }
                }
            }
        }

        $validator = Validator::make($input, [
            'nama' => 'required|string|max:150',
            'poli_id' => 'required|integer|exists:poli,poli_id',
            'sip' => 'required|string|max:50|unique:dokter,dokter_sip',
            'nip' => 'nullable|string|max:30|unique:dokter,dokter_nip',
            'nik' => 'nullable|digits:16|unique:user,user_nik',
            'nowa' => 'nullable|string|min:9|max:15',
            'email' => 'nullable|email|max:100|unique:user,user_email',
            'spesialisasi' => 'nullable|string|max:100',
            'kuota_harian' => 'nullable|integer|min:1|max:200',
            'password' => 'nullable|string|min:8',
        ], [
            'nama.required' => 'Nama lengkap dokter wajib diisi.',
            'poli_id.required' => 'Poliklinik tujuan wajib dipilih.',
            'poli_id.exists' => 'Poliklinik yang dipilih tidak valid.',
            'sip.required' => 'Nomor SIP dokter wajib diisi.',
            'sip.unique' => 'Nomor SIP dokter sudah terdaftar.',
            'nip.unique' => 'NIP dokter sudah terdaftar.',
            'nik.digits' => 'NIK dokter harus terdiri dari tepat 16 digit angka.',
            'nik.unique' => 'NIK dokter sudah terdaftar di sistem.',
            'email.unique' => 'Alamat email sudah digunakan oleh akun lain.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        try {
            $dokter = DB::transaction(function () use ($input) {
                // Generate atomic sequential USR-DOC-XXX
                $latestUser = User::where('user_id', 'LIKE', 'USR-DOC-%')
                    ->orderByRaw('CAST(SUBSTRING(user_id, 9) AS UNSIGNED) DESC')
                    ->lockForUpdate()
                    ->first();

                $nextSeq = $latestUser ? (((int) substr($latestUser->user_id, 8)) + 1) : 1;
                $dokterUserId = sprintf('USR-DOC-%03d', $nextSeq);

                // Resolve unique 16-digit NIK if omitted
                $nik = $input['nik'] ?? null;
                if (empty($nik) && !empty($input['nip'])) {
                    $nipDigits = preg_replace('/[^0-9]/', '', (string) $input['nip']);
                    if (strlen($nipDigits) >= 16) {
                        $candidate = substr($nipDigits, 0, 16);
                        if (!User::where('user_nik', $candidate)->exists()) {
                            $nik = $candidate;
                        }
                    }
                }
                if (empty($nik)) {
                    do {
                        $nik = '99' . sprintf('%04d', $nextSeq) . str_pad((string) random_int(1000000000, 9999999999), 10, '0', STR_PAD_LEFT);
                    } while (User::where('user_nik', $nik)->exists());
                }

                // Normalize WhatsApp phone
                $nowa = '080000000000';
                if (!empty($input['nowa'])) {
                    $nowa = preg_replace('/[^0-9]/', '', (string) $input['nowa']);
                    if (str_starts_with($nowa, '62')) {
                        $nowa = '0' . substr($nowa, 2);
                    }
                }

                $poli = Poli::findOrFail($input['poli_id']);

                User::create([
                    'user_id' => $dokterUserId,
                    'user_role' => 'dokter',
                    'user_nama' => trim((string) $input['nama']),
                    'user_nik' => $nik,
                    'user_nowa' => $nowa,
                    'user_email' => !empty($input['email']) ? trim((string) $input['email']) : null,
                    'user_password' => Hash::make($input['password'] ?? 'Dokter123!'),
                    'user_status' => 'aktif',
                ]);

                return Dokter::create([
                    'dokter_user_id' => $dokterUserId,
                    'dokter_nip' => !empty($input['nip']) ? trim((string) $input['nip']) : null,
                    'dokter_role' => 'dokter',
                    'dokter_spesialisasi' => !empty($input['spesialisasi'])
                        ? trim((string) $input['spesialisasi'])
                        : $poli->poli_nama,
                    'dokter_sip' => trim((string) $input['sip']),
                    'dokter_kuotaharian' => $input['kuota_harian'] ?? 25,
                    'dokter_poli_id' => $poli->poli_id,
                ]);
            });

            $dokter->load(['user', 'poli']);

            return response()->json([
                'status' => 'success',
                'message' => "Akun dokter {$dokter->user->user_nama} berhasil ditambahkan.",
                'data' => [
                    'dokter_user_id' => $dokter->dokter_user_id,
                    'nip' => $dokter->dokter_nip,
                    'nik' => $dokter->user->user_nik,
                    'nama' => $dokter->user->user_nama,
                    'nowa' => $dokter->user->user_nowa,
                    'email' => $dokter->user->user_email,
                    'sip' => $dokter->dokter_sip,
                    'spesialisasi' => $dokter->dokter_spesialisasi,
                    'kuota_harian' => $dokter->dokter_kuotaharian,
                    'poli' => [
                        'poli_id' => $dokter->poli->poli_id,
                        'poli_nama' => $dokter->poli->poli_nama,
                    ],
                ],
            ], 201);
        } catch (\Throwable $e) {
            Log::error('Error membuat akun dokter baru: ' . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'Terjadi kesalahan sistem saat menambahkan akun dokter: ' . $e->getMessage(),
            ], 500);
        }
    }
}
```

#### 9) AdminJadwalController
`backend/app/Http/Controllers/Api/AdminJadwalController.php`
```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Antrean;
use App\Models\Dokter;
use App\Models\Jadwal;
use App\Services\QuotaEngineService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class AdminJadwalController extends Controller
{
    protected QuotaEngineService $quotaEngine;

    public function __construct(QuotaEngineService $quotaEngine)
    {
        $this->quotaEngine = $quotaEngine;
    }

    /**
     * Menampilkan daftar jadwal praktik dan kuota dokter (US-06).
     */
    public function index(Request $request): JsonResponse
    {
        $query = Jadwal::with(['dokter.user', 'dokter.poli']);

        if ($request->filled('dokter_user_id')) {
            $query->where('jadwal_dokter_user_id', $request->dokter_user_id);
        }

        if ($request->filled('poli_id')) {
            $query->whereHas('dokter', function ($q) use ($request) {
                $q->where('dokter_poli_id', $request->poli_id);
            });
        }

        if ($request->filled('hari')) {
            $query->where('jadwal_hari', $request->hari);
        }

        if ($request->filled('status')) {
            $query->where('jadwal_status', $request->status);
        }

        $jadwals = $query->orderBy('jadwal_hari', 'asc')
            ->orderBy('jadwal_jammulai', 'asc')
            ->get();

        $today = Carbon::today();
        $refDateParam = $request->query('tanggal');

        $data = $jadwals->map(function ($j) use ($today, $refDateParam) {
            // Tentukan tanggal referensi untuk menghitung kuota terpakai:
            // Jika parameter tanggal diberikan gunakan tanggal tsb, else hari ini jika hari_angka cocok, atau hari terdekat berikutnya
            if (!empty($refDateParam)) {
                $targetDate = Carbon::parse($refDateParam)->toDateString();
            } elseif ((int) $j->jadwal_hari === (int) $today->dayOfWeekIso) {
                $targetDate = $today->toDateString();
            } else {
                $diffDays = ($j->jadwal_hari - $today->dayOfWeekIso + 7) % 7;
                $targetDate = $today->copy()->addDays($diffDays)->toDateString();
            }

            $kuotaTerpakai = Antrean::where('antrean_dokter_user_id', $j->jadwal_dokter_user_id)
                ->where('antrean_tanggal', $targetDate)
                ->where('antrean_status', '!=', 'batal')
                ->count();

            $kuotaMaks = (int) $j->jadwal_kuota;

            return [
                'jadwal_id' => $j->jadwal_id,
                'dokter' => [
                    'dokter_user_id' => $j->jadwal_dokter_user_id,
                    'nip' => $j->dokter->dokter_nip ?? null,
                    'sip' => $j->dokter->dokter_sip ?? null,
                    'nama' => $j->dokter->user->user_nama ?? null,
                    'spesialisasi' => $j->dokter->dokter_spesialisasi ?? null,
                    'poli' => $j->dokter->poli->poli_nama ?? null,
                ],
                'hari_angka' => $j->jadwal_hari,
                'hari_nama' => $this->quotaEngine->getDayName($j->jadwal_hari),
                'jam_mulai' => $j->jadwal_jammulai,
                'jam_selesai' => $j->jadwal_jamselesai,
                'kuota' => $kuotaMaks,
                'kuota_terpakai' => $kuotaTerpakai,
                'sisa_kuota' => max(0, $kuotaMaks - $kuotaTerpakai),
                'tanggal_referensi' => $targetDate,
                'status' => $j->jadwal_status,
                'keterangan_cuti' => $j->jadwal_keterangan_cuti,
            ];
        });

        return response()->json([
            'status' => 'success',
            'data' => [
                'total' => $jadwals->count(),
                'jadwal' => $data,
            ],
        ], 200);
    }

    /**
     * Membuat jadwal praktik baru untuk dokter (US-06).
     */
    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'dokter_user_id' => 'required|string|exists:dokter,dokter_user_id',
            'hari' => 'required|integer|between:1,7',
            'jam_mulai' => 'required|date_format:H:i',
            'jam_selesai' => 'required|date_format:H:i|after:jam_mulai',
            'kuota' => 'nullable|integer|min:1|max:200',
            'status' => 'nullable|in:aktif,cuti,tutup',
            'keterangan_cuti' => 'nullable|string|max:255',
        ], [
            'dokter_user_id.required' => 'Dokter wajib dipilih.',
            'dokter_user_id.exists' => 'Dokter tidak ditemukan.',
            'hari.required' => 'Hari praktik wajib diisi (1=Senin s/d 7=Minggu).',
            'jam_mulai.required' => 'Jam mulai wajib diisi (HH:MM).',
            'jam_selesai.required' => 'Jam selesai wajib diisi (HH:MM).',
            'jam_selesai.after' => 'Jam selesai harus setelah jam mulai.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        // Cek bentrok jadwal dokter pada hari yang sama
        $conflict = Jadwal::where('jadwal_dokter_user_id', $request->dokter_user_id)
            ->where('jadwal_hari', $request->hari)
            ->first();

        if ($conflict) {
            return response()->json([
                'status' => 'error',
                'message' => "Dokter sudah memiliki jadwal pada hari " . $this->quotaEngine->getDayName($request->hari) . " (ID Jadwal: {$conflict->jadwal_id}). Silakan perbarui jadwal yang sudah ada.",
            ], 422);
        }

        $jadwal = Jadwal::create([
            'jadwal_dokter_user_id' => $request->dokter_user_id,
            'jadwal_hari' => $request->hari,
            'jadwal_jammulai' => $request->jam_mulai,
            'jadwal_jamselesai' => $request->jam_selesai,
            'jadwal_kuota' => $request->kuota ?? 25,
            'jadwal_status' => $request->status ?? 'aktif',
            'jadwal_keterangan_cuti' => $request->keterangan_cuti,
        ]);

        $jadwal->load(['dokter.user', 'dokter.poli']);

        return response()->json([
            'status' => 'success',
            'message' => 'Jadwal praktik dokter berhasil ditambahkan.',
            'data' => [
                'jadwal_id' => $jadwal->jadwal_id,
                'dokter_nama' => $jadwal->dokter->user->user_nama ?? null,
                'hari' => $this->quotaEngine->getDayName($jadwal->jadwal_hari),
                'jam_mulai' => $jadwal->jadwal_jammulai,
                'jam_selesai' => $jadwal->jadwal_jamselesai,
                'kuota' => $jadwal->jadwal_kuota,
                'status' => $jadwal->jadwal_status,
                'keterangan_cuti' => $jadwal->jadwal_keterangan_cuti,
            ],
        ], 201);
    }

    /**
     * Memperbarui jadwal praktik dokter atau mengubah kuota / status cuti (US-06).
     */
    public function update(string $id, Request $request): JsonResponse
    {
        $jadwal = Jadwal::with(['dokter.user'])->find($id);

        if (!$jadwal) {
            return response()->json([
                'status' => 'error',
                'message' => 'Jadwal praktik tidak ditemukan.',
            ], 404);
        }

        $validator = Validator::make($request->all(), [
            'hari' => 'nullable|integer|between:1,7',
            'jam_mulai' => 'nullable|date_format:H:i',
            'jam_selesai' => 'nullable|date_format:H:i',
            'kuota' => 'nullable|integer|min:1|max:200',
            'status' => 'nullable|in:aktif,cuti,tutup',
            'keterangan_cuti' => 'nullable|string|max:255',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        if ($request->filled('hari')) {
            $jadwal->jadwal_hari = $request->hari;
        }
        if ($request->filled('jam_mulai')) {
            $jadwal->jadwal_jammulai = $request->jam_mulai;
        }
        if ($request->filled('jam_selesai')) {
            $jadwal->jadwal_jamselesai = $request->jam_selesai;
        }
        if ($request->filled('kuota')) {
            $jadwal->jadwal_kuota = $request->kuota;
        }
        if ($request->filled('status')) {
            $jadwal->jadwal_status = $request->status;
            // Jika status dikembalikan ke aktif dan keterangan_cuti tidak dikirim, bersihkan alasan cuti
            if ($request->status === 'aktif' && !$request->exists('keterangan_cuti')) {
                $jadwal->jadwal_keterangan_cuti = null;
            }
        }
        if ($request->exists('keterangan_cuti')) {
            $note = trim((string) ($request->keterangan_cuti ?? ''));
            $jadwal->jadwal_keterangan_cuti = $note !== '' ? $note : null;
        }

        $jadwal->save();

        return response()->json([
            'status' => 'success',
            'message' => 'Jadwal praktik dan kuota dokter berhasil diperbarui.',
            'data' => [
                'jadwal_id' => $jadwal->jadwal_id,
                'dokter_nama' => $jadwal->dokter->user->user_nama ?? null,
                'hari' => $this->quotaEngine->getDayName($jadwal->jadwal_hari),
                'jam_mulai' => $jadwal->jadwal_jammulai,
                'jam_selesai' => $jadwal->jadwal_jamselesai,
                'kuota' => $jadwal->jadwal_kuota,
                'status' => $jadwal->jadwal_status,
                'keterangan_cuti' => $jadwal->jadwal_keterangan_cuti,
            ],
        ], 200);
    }

    /**
     * Menghapus jadwal praktik dokter.
     */
    public function destroy(string $id): JsonResponse
    {
        $jadwal = Jadwal::find($id);

        if (!$jadwal) {
            return response()->json([
                'status' => 'error',
                'message' => 'Jadwal tidak ditemukan.',
            ], 404);
        }

        // Cek jika terdapat antrean aktif terkait jadwal ini
        $activeBookings = Antrean::where('antrean_jadwal_id', $jadwal->jadwal_id)
            ->whereIn('antrean_status', ['menunggu_checkin', 'menunggu', 'dipanggil', 'sedang_diperiksa'])
            ->where('antrean_tanggal', '>=', Carbon::today()->toDateString())
            ->count();

        if ($activeBookings > 0) {
            return response()->json([
                'status' => 'error',
                'message' => "Tidak dapat menghapus jadwal. Terdapat {$activeBookings} antrean aktif yang masih terdaftar pada jadwal ini. Anda dapat mengubah status jadwal menjadi 'tutup' atau 'cuti'.",
            ], 422);
        }

        $jadwal->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Jadwal praktik berhasil dihapus.',
        ], 200);
    }
}
```

#### 10) LaporanController
`backend/app/Http/Controllers/Api/LaporanController.php`
```php
<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Antrean;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\StreamedResponse;

class LaporanController extends Controller
{
    /**
     * Rekapitulasi Laporan Kunjungan Pasien (US-09).
     * Menyediakan agregasi metrik dan daftar riwayat kunjungan klinik.
     */
    public function laporanKunjungan(Request $request): JsonResponse
    {
        $startDate = $request->query('tanggal_mulai', Carbon::today()->startOfMonth()->toDateString());
        $endDate = $request->query('tanggal_selesai', Carbon::today()->toDateString());

        $query = Antrean::with(['pasien.user', 'poli', 'dokter.user'])
            ->whereBetween('antrean_tanggal', [$startDate, $endDate]);

        if ($request->filled('poli_id')) {
            $query->where('antrean_poli_id', $request->poli_id);
        }

        if ($request->filled('dokter_user_id')) {
            $query->where('antrean_dokter_user_id', $request->dokter_user_id);
        }

        if ($request->filled('jenis')) {
            $query->where('antrean_jenis', $request->jenis);
        }

        if ($request->filled('status')) {
            $query->where('antrean_status', $request->status);
        }

        $allRecords = $query->orderBy('antrean_tanggal', 'desc')
            ->orderBy('antrean_angka', 'asc')
            ->get();

        $totalKunjungan = $allRecords->count();

        // Breakdown per status
        $statusBreakdown = $allRecords->groupBy('antrean_status')->map->count();

        // Breakdown per jenis pendaftaran (online vs walkin)
        $jenisBreakdown = $allRecords->groupBy('antrean_jenis')->map->count();

        // Breakdown per poli
        $poliBreakdown = $allRecords->groupBy(fn ($item) => $item->poli->poli_nama ?? 'Lainnya')->map->count();

        // Breakdown per tanggal
        $dailyBreakdown = $allRecords->groupBy(fn ($item) => $item->antrean_tanggal->format('Y-m-d'))->map->count();

        $rows = $allRecords->map(function ($a) {
            $tglLahir = $a->pasien?->pasien_tgllahir;
            $usia = null;
            if (!empty($tglLahir)) {
                try {
                    $usia = Carbon::parse($tglLahir)->age;
                } catch (\Throwable $e) {
                    $usia = null;
                }
            }
            $nik = $a->pasien->user->user_nik ?? null;

            return [
                'antrean_id' => $a->antrean_id,
                'tanggal' => $a->antrean_tanggal->format('Y-m-d'),
                'nomor_antrean' => $a->antrean_nomor,
                'angka_antrean' => $a->antrean_angka,
                'jenis' => $a->antrean_jenis,
                'status' => $a->antrean_status,
                'norm' => $a->pasien->pasien_norm ?? null,
                'user_nik' => $nik,
                'nik' => $nik,
                'nama_pasien' => $a->pasien->user->user_nama ?? 'Pasien Walk-in',
                'usia' => $usia,
                'jenis_kelamin' => $a->pasien->pasien_jeniskelamin ?? null,
                'poli' => $a->poli->poli_nama ?? null,
                'dokter' => $a->dokter->user->user_nama ?? null,
                'waktu_checkin' => $a->antrean_waktu_checkin?->format('H:i:s'),
                'waktu_panggil' => $a->antrean_waktu_panggil?->format('H:i:s'),
                'waktu_selesai' => $a->antrean_waktu_selesai?->format('H:i:s'),
            ];
        });

        return response()->json([
            'status' => 'success',
            'data' => [
                'periode' => [
                    'tanggal_mulai' => $startDate,
                    'tanggal_selesai' => $endDate,
                ],
                'ringkasan' => [
                    'total_kunjungan' => $totalKunjungan,
                    'kunjungan_selesai' => $statusBreakdown['selesai'] ?? 0,
                    'kunjungan_dilewati' => $statusBreakdown['dilewati'] ?? 0,
                    'kunjungan_batal' => $statusBreakdown['batal'] ?? 0,
                    'rata_rata_per_hari' => $dailyBreakdown->count() > 0 ? round($totalKunjungan / $dailyBreakdown->count(), 1) : 0,
                ],
                'statistik' => [
                    'per_status' => $statusBreakdown,
                    'per_jenis' => $jenisBreakdown,
                    'per_poli' => $poliBreakdown,
                    'per_tanggal' => $dailyBreakdown,
                ],
                'daftar_kunjungan' => $rows,
            ],
        ], 200);
    }

    /**
     * Export Rekapitulasi Kunjungan dalam Format CSV (US-09).
     */
    public function exportCsv(Request $request): StreamedResponse
    {
        $startDate = $request->query('tanggal_mulai', Carbon::today()->startOfMonth()->toDateString());
        $endDate = $request->query('tanggal_selesai', Carbon::today()->toDateString());

        $query = Antrean::with(['pasien.user', 'poli', 'dokter.user'])
            ->whereBetween('antrean_tanggal', [$startDate, $endDate]);

        if ($request->filled('poli_id')) {
            $query->where('antrean_poli_id', $request->poli_id);
        }

        if ($request->filled('dokter_user_id')) {
            $query->where('antrean_dokter_user_id', $request->dokter_user_id);
        }

        if ($request->filled('status')) {
            $query->where('antrean_status', $request->status);
        }

        $records = $query->orderBy('antrean_tanggal', 'asc')
            ->orderBy('antrean_angka', 'asc')
            ->get();

        $filename = "rekap-kunjungan-kliniku-{$startDate}-sd-{$endDate}.csv";

        $headers = [
            'Content-Type' => 'text/csv; charset=UTF-8',
            'Content-Disposition' => "attachment; filename=\"{$filename}\"",
            'Pragma' => 'no-cache',
            'Cache-Control' => 'must-revalidate, post-check=0, pre-check=0',
            'Expires' => '0',
        ];

        return response()->stream(function () use ($records) {
            $handle = fopen('php://output', 'w');

            // UTF-8 BOM for Excel compatibility
            fprintf($handle, chr(0xEF) . chr(0xBB) . chr(0xBF));

            // CSV Header Row
            fputcsv($handle, [
                'ID Antrean',
                'Tanggal',
                'Nomor Antrean',
                'Jenis Pendaftaran',
                'No RM',
                'NIK',
                'Nama Pasien',
                'Poliklinik',
                'Dokter Pemeriksa',
                'Status',
                'Waktu Check-in',
                'Waktu Panggil',
                'Waktu Selesai',
                'Catatan / Keluhan',
            ]);

            foreach ($records as $r) {
                fputcsv($handle, [
                    $r->antrean_id,
                    $r->antrean_tanggal->format('Y-m-d'),
                    $r->antrean_nomor,
                    strtoupper($r->antrean_jenis),
                    $r->pasien->pasien_norm ?? '-',
                    "'" . ($r->pasien->user->user_nik ?? '-'),
                    $r->pasien->user->user_nama ?? 'Pasien Walk-in',
                    $r->poli->poli_nama ?? '-',
                    $r->dokter->user->user_nama ?? '-',
                    strtoupper($r->antrean_status),
                    $r->antrean_waktu_checkin?->format('H:i:s') ?? '-',
                    $r->antrean_waktu_panggil?->format('H:i:s') ?? '-',
                    $r->antrean_waktu_selesai?->format('H:i:s') ?? '-',
                    $r->antrean_catatan ?? '-',
                ]);
            }

            fclose($handle);
        }, 200, $headers);
    }
}
```

### 5.2 Routing API (`backend/routes/api.php`)

#### API Routes (52 Endpoints: /api/v1 dan alias /api)
`backend/routes/api.php`
```php
<?php

use App\Http\Controllers\Api\AdminDokterController;
use App\Http\Controllers\Api\AdminJadwalController;
use App\Http\Controllers\Api\BookingController;
use App\Http\Controllers\Api\DokterPoliController;
use App\Http\Controllers\Api\LaporanController;
use App\Http\Controllers\Api\LoginController;
use App\Http\Controllers\Api\LoketController;
use App\Http\Controllers\Api\PatientMedicalRecordController;
use App\Http\Controllers\Api\QueueTrackerController;
use App\Http\Controllers\Api\RegisterController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| API Routes for KLINIKU
|--------------------------------------------------------------------------
| Seluruh endpoint tersedia baik dengan prefix /api/v1/... maupun alias /api/...
*/

$registerApiRoutes = function (): void {
    // Patient Registration & Master Data Endpoints (US-01)
    Route::post('/register', [RegisterController::class, 'register']);
    Route::post('/auth/register', [RegisterController::class, 'register']);
    Route::match(['get', 'post'], '/check-nik', [RegisterController::class, 'checkNik']);
    Route::get('/polis', [RegisterController::class, 'getPoliList']);

    // Login (Protected by throttle:login & Google reCAPTCHA)
    Route::middleware('throttle:login')->group(function () {
        Route::post('/login', [LoginController::class, 'login']);
        Route::post('/auth/login', [LoginController::class, 'login']);
    });

    // OTP Verification & Resend
    Route::middleware('throttle:otp')->group(function () {
        Route::match(['get', 'post'], '/verify-otp', [LoginController::class, 'verifyOtp']);
        Route::match(['get', 'post'], '/auth/verify-otp', [LoginController::class, 'verifyOtp']);
    });

    Route::middleware('throttle:otp_resend')->group(function () {
        Route::post('/resend-otp', [LoginController::class, 'resendOtp']);
        Route::post('/auth/resend-otp', [LoginController::class, 'resendOtp']);
    });

    // Booking & Quota Engine Public Endpoints (US-03)
    Route::get('/booking/dokter', [BookingController::class, 'getDokterList']);
    Route::post('/booking/cek-kuota', [BookingController::class, 'cekKuota']);

    // Live Queue Tracker & TV Display Public Endpoints (US-02)
    Route::get('/display/tv', [QueueTrackerController::class, 'tvDisplay']);
    Route::get('/antrean/live/{id}', [QueueTrackerController::class, 'liveTracking']);
    Route::get('/antrean/poli/{poli_id}/hari-ini', [QueueTrackerController::class, 'poliHariIni']);

    // Protected Endpoints (Requires Bearer JWT token)
    Route::middleware('jwt.auth')->group(function () {
        // Profil & Keamanan Akun (All Roles)
        Route::get('/me', [LoginController::class, 'me']);
        Route::get('/auth/me', [LoginController::class, 'me']);
        Route::put('/me', [LoginController::class, 'updateProfile']);
        Route::put('/auth/me', [LoginController::class, 'updateProfile']);
        Route::put('/me/password', [LoginController::class, 'changePassword']);
        Route::put('/auth/me/password', [LoginController::class, 'changePassword']);
        Route::post('/logout', [LoginController::class, 'logout']);
        Route::post('/auth/logout', [LoginController::class, 'logout']);

        // Booking e-Tiket details (Any authenticated role with authorization check)
        Route::get('/booking/{id}/tiket', [BookingController::class, 'getTiket']);

        // Patient-only operations (US-02, US-03, US-07)
        Route::middleware('role:pasien')->group(function () {
            Route::post('/booking', [BookingController::class, 'store']);
            Route::put('/booking/{id}/ubah-jadwal', [BookingController::class, 'ubahJadwal']);
            Route::post('/booking/{id}/batal', [BookingController::class, 'cancel']);
            Route::get('/antrean/saya', [QueueTrackerController::class, 'antreanSaya']);
            Route::get('/pasien/riwayat-medis', [PatientMedicalRecordController::class, 'riwayatMedis']);
            Route::get('/pasien/riwayat-medis/{id}', [PatientMedicalRecordController::class, 'detailMedis']);
        });

        // Doctor Poli operations (US-05)
        Route::middleware('role:dokter')->group(function () {
            Route::get('/dokter/antrean-hari-ini', [DokterPoliController::class, 'antreanHariIni']);
            Route::get('/dokter/pasien/{pasien_user_id}/rekam-medis', [DokterPoliController::class, 'riwayatPasien']);
            Route::post('/dokter/rekam-medis', [DokterPoliController::class, 'simpanPemeriksaan']);
            Route::post('/dokter/antrean/{id}/layani', [LoketController::class, 'layani']);
        });

        // Shared Staf & Dokter queue service start
        Route::middleware('role:staf,dokter')->group(function () {
            Route::post('/loket/antrean/{id}/layani', [LoketController::class, 'layani']);
        });

        // Admin Loket / Staf operations (US-04, US-06, US-08, US-09)
        Route::middleware('role:staf')->group(function () {
            Route::post('/loket/checkin-qr', [LoketController::class, 'checkInQr']);
            Route::post('/loket/pendaftaran-walkin', [LoketController::class, 'pendaftaranWalkin']);
            Route::match(['get', 'post'], '/loket/pasien/cari', [LoketController::class, 'cariPasien']);
            Route::match(['get', 'post'], '/loket/pasien/cari-nik', [LoketController::class, 'cariPasien']);
            Route::get('/loket/antrean-hari-ini', [LoketController::class, 'antreanHariIni']);
            Route::post('/loket/antrean/{id}/panggil', [LoketController::class, 'panggil']);
            Route::post('/loket/antrean/{id}/panggil-ulang', [LoketController::class, 'panggilUlang']);
            Route::post('/loket/antrean/{id}/lewati', [LoketController::class, 'lewati']);
            Route::post('/loket/antrean/{id}/selesai', [LoketController::class, 'selesai']);

            // Doctor Account & Schedule/Quota Management (US-06)
            Route::get('/admin/dokter', [AdminDokterController::class, 'index']);
            Route::post('/admin/dokter', [AdminDokterController::class, 'store']);
            Route::get('/admin/jadwal', [AdminJadwalController::class, 'index']);
            Route::post('/admin/jadwal', [AdminJadwalController::class, 'store']);
            Route::put('/admin/jadwal/{id}', [AdminJadwalController::class, 'update']);
            Route::delete('/admin/jadwal/{id}', [AdminJadwalController::class, 'destroy']);

            // Visit Reporting & CSV Export (US-09)
            Route::get('/admin/laporan-kunjungan', [LaporanController::class, 'laporanKunjungan']);
            Route::get('/admin/laporan-kunjungan/export', [LaporanController::class, 'exportCsv']);
        });
    });
};

Route::prefix('v1')->middleware('throttle:api')->group($registerApiRoutes);

// Root API aliases (/api/...)
Route::middleware('throttle:api')->group($registerApiRoutes);
```


---

## Tahap 6: Database Seeders & Eksekusi Migrasi (1:1)

#### 1) DatabaseSeeder
`backend/database/seeders/DatabaseSeeder.php`
```php
<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        $this->call([
            PoliSeeder::class,
            DokterSeeder::class,
            StafSeeder::class,
            PasienSeeder::class,
        ]);
    }
}
```

#### 2) PoliSeeder
`backend/database/seeders/PoliSeeder.php`
```php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class PoliSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        DB::table('poli')->insertOrIgnore([
            ['poli_nama' => 'Poli Umum', 'poli_keterangan' => null],
            ['poli_nama' => 'Poli Umum & Geriatri (Lansia)', 'poli_keterangan' => null],
            ['poli_nama' => 'Poli KIA / Anak', 'poli_keterangan' => null],
            ['poli_nama' => 'Poli Gigi & Mulut', 'poli_keterangan' => null],
            ['poli_nama' => 'Poli Kandungan & Kebidanan', 'poli_keterangan' => null],
        ]);
    }
}
```

#### 3) DokterSeeder
`backend/database/seeders/DokterSeeder.php`
```php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class DokterSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $now = now();
        $password = Hash::make('Dokter123!');

        $users = [
            [
                'user_id' => 'USR-DOC-001',
                'user_role' => 'dokter',
                'user_nama' => 'dr. Andi Pratama, Sp.PD',
                'user_nik' => '3372011205820001',
                'user_nowa' => '081225678901',
                'user_email' => 'dr.andi@kliniku.id',
                'user_password' => $password,
                'user_status' => 'aktif',
                'user_createdat' => $now,
                'user_updatedat' => $now,
            ],
            [
                'user_id' => 'USR-DOC-002',
                'user_role' => 'dokter',
                'user_nama' => 'drg. Siti Nurhaliza',
                'user_nik' => '3372024809880002',
                'user_nowa' => '081225678902',
                'user_email' => 'sitinurhaliza4523@gmail.com',
                'user_password' => $password,
                'user_status' => 'aktif',
                'user_createdat' => $now,
                'user_updatedat' => $now,
            ],
            [
                'user_id' => 'USR-DOC-003',
                'user_role' => 'dokter',
                'user_nama' => 'dr. Budi Santoso, Sp.A',
                'user_nik' => '3372031503790003',
                'user_nowa' => '081225678903',
                'user_email' => 'dr.budi@kliniku.id',
                'user_password' => $password,
                'user_status' => 'aktif',
                'user_createdat' => $now,
                'user_updatedat' => $now,
            ],
            [
                'user_id' => 'USR-DOC-004',
                'user_role' => 'dokter',
                'user_nama' => 'dr. Ratna Kartika, Sp.OG',
                'user_nik' => '3372046207850004',
                'user_nowa' => '081225678904',
                'user_email' => 'ratnakartika134@gmail.com',
                'user_password' => $password,
                'user_status' => 'aktif',
                'user_createdat' => $now,
                'user_updatedat' => $now,
            ],
            [
                'user_id' => 'USR-DOC-005',
                'user_role' => 'dokter',
                'user_nama' => 'dr. Hendra Gunawan, Sp.PD',
                'user_nik' => '3372051811860005',
                'user_nowa' => '081225678905',
                'user_email' => 'dr.hendra@kliniku.id',
                'user_password' => $password,
                'user_status' => 'aktif',
                'user_createdat' => $now,
                'user_updatedat' => $now,
            ],
        ];

        DB::table('user')->upsert($users, ['user_id'], ['user_role', 'user_nama', 'user_nik', 'user_nowa', 'user_email', 'user_password', 'user_status', 'user_updatedat']);

        $dokters = [
            [
                'dokter_user_id' => 'USR-DOC-001',
                'dokter_role' => 'dokter',
                'dokter_spesialisasi' => 'Penyakit Dalam',
                'dokter_sip' => '503/SIP.01/DKS/2023',
                'dokter_kuotaharian' => 25,
                'dokter_poli_id' => 1,
            ],
            [
                'dokter_user_id' => 'USR-DOC-002',
                'dokter_role' => 'dokter',
                'dokter_spesialisasi' => 'Gigi & Mulut',
                'dokter_sip' => '503/SIP.02/DKS/2024',
                'dokter_kuotaharian' => 25,
                'dokter_poli_id' => 4,
            ],
            [
                'dokter_user_id' => 'USR-DOC-003',
                'dokter_role' => 'dokter',
                'dokter_spesialisasi' => 'Kesehatan Anak',
                'dokter_sip' => '503/SIP.03/DKS/2022',
                'dokter_kuotaharian' => 25,
                'dokter_poli_id' => 3,
            ],
            [
                'dokter_user_id' => 'USR-DOC-004',
                'dokter_role' => 'dokter',
                'dokter_spesialisasi' => 'Kandungan & Kebidanan',
                'dokter_sip' => '503/SIP.04/DKS/2023',
                'dokter_kuotaharian' => 25,
                'dokter_poli_id' => 5,
            ],
            [
                'dokter_user_id' => 'USR-DOC-005',
                'dokter_role' => 'dokter',
                'dokter_spesialisasi' => 'Geriatri (Lansia)',
                'dokter_sip' => '503/SIP.05/DKS/2024',
                'dokter_kuotaharian' => 25,
                'dokter_poli_id' => 2,
            ],
        ];

        DB::table('dokter')->upsert($dokters, ['dokter_user_id'], ['dokter_role', 'dokter_spesialisasi', 'dokter_sip', 'dokter_kuotaharian', 'dokter_poli_id']);

        $jadwals = [
            [
                'jadwal_dokter_user_id' => 'USR-DOC-001',
                'jadwal_hari' => 1,
                'jadwal_jammulai' => '08:00:00',
                'jadwal_jamselesai' => '12:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-001',
                'jadwal_hari' => 2,
                'jadwal_jammulai' => '08:00:00',
                'jadwal_jamselesai' => '12:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-001',
                'jadwal_hari' => 3,
                'jadwal_jammulai' => '08:00:00',
                'jadwal_jamselesai' => '12:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-001',
                'jadwal_hari' => 4,
                'jadwal_jammulai' => '08:00:00',
                'jadwal_jamselesai' => '12:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-001',
                'jadwal_hari' => 5,
                'jadwal_jammulai' => '08:00:00',
                'jadwal_jamselesai' => '12:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-002',
                'jadwal_hari' => 1,
                'jadwal_jammulai' => '13:00:00',
                'jadwal_jamselesai' => '17:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-002',
                'jadwal_hari' => 2,
                'jadwal_jammulai' => '13:00:00',
                'jadwal_jamselesai' => '17:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-002',
                'jadwal_hari' => 3,
                'jadwal_jammulai' => '13:00:00',
                'jadwal_jamselesai' => '17:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-002',
                'jadwal_hari' => 4,
                'jadwal_jammulai' => '13:00:00',
                'jadwal_jamselesai' => '17:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-003',
                'jadwal_hari' => 1,
                'jadwal_jammulai' => '08:00:00',
                'jadwal_jamselesai' => '12:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-003',
                'jadwal_hari' => 3,
                'jadwal_jammulai' => '08:00:00',
                'jadwal_jamselesai' => '12:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-003',
                'jadwal_hari' => 5,
                'jadwal_jammulai' => '08:00:00',
                'jadwal_jamselesai' => '12:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-004',
                'jadwal_hari' => 2,
                'jadwal_jammulai' => '08:00:00',
                'jadwal_jamselesai' => '12:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-004',
                'jadwal_hari' => 4,
                'jadwal_jammulai' => '08:00:00',
                'jadwal_jamselesai' => '12:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-004',
                'jadwal_hari' => 6,
                'jadwal_jammulai' => '08:00:00',
                'jadwal_jamselesai' => '12:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-005',
                'jadwal_hari' => 1,
                'jadwal_jammulai' => '13:00:00',
                'jadwal_jamselesai' => '17:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-005',
                'jadwal_hari' => 2,
                'jadwal_jammulai' => '13:00:00',
                'jadwal_jamselesai' => '17:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-005',
                'jadwal_hari' => 3,
                'jadwal_jammulai' => '13:00:00',
                'jadwal_jamselesai' => '17:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-005',
                'jadwal_hari' => 4,
                'jadwal_jammulai' => '13:00:00',
                'jadwal_jamselesai' => '17:00:00',
            ],
            [
                'jadwal_dokter_user_id' => 'USR-DOC-005',
                'jadwal_hari' => 5,
                'jadwal_jammulai' => '13:00:00',
                'jadwal_jamselesai' => '17:00:00',
            ],
        ];

        DB::table('jadwal')->upsert($jadwals, ['jadwal_dokter_user_id', 'jadwal_hari', 'jadwal_jammulai'], ['jadwal_jamselesai']);
    }
}
```

#### 4) StafSeeder
`backend/database/seeders/StafSeeder.php`
```php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class StafSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $now = now();
        $password = Hash::make('Admin123!');

        $users = [
            [
                'user_id' => 'USR-ADM-001',
                'user_role' => 'staf',
                'user_nama' => 'Rina Wijayanti, A.Md.RMIK',
                'user_nik' => '3372045508950001',
                'user_nowa' => '081334567801',
                'user_email' => 'rinawijayanti771@gmail.com',
                'user_password' => $password,
                'user_status' => 'aktif',
                'user_createdat' => $now,
                'user_updatedat' => $now,
            ],
            [
                'user_id' => 'USR-ADM-002',
                'user_role' => 'staf',
                'user_nama' => 'Dedi Kurniawan, S.Kom',
                'user_nik' => '3372051210920002',
                'user_nowa' => '081334567802',
                'user_email' => 'dedi.admin@kliniku.id',
                'user_password' => $password,
                'user_status' => 'aktif',
                'user_createdat' => $now,
                'user_updatedat' => $now,
            ],
        ];

        DB::table('user')->upsert($users, ['user_id'], ['user_role', 'user_nama', 'user_nik', 'user_nowa', 'user_email', 'user_password', 'user_status', 'user_updatedat']);

        $stafs = [
            [
                'staf_user_id' => 'USR-ADM-001',
                'staf_role' => 'staf',
                'staf_jabatan' => 'Admin Loket (Perekam Medis)',
                'staf_shiftnama' => 'Pagi',
                'staf_shiftmulai' => '07:30:00',
                'staf_shiftselesai' => '14:30:00',
            ],
            [
                'staf_user_id' => 'USR-ADM-002',
                'staf_role' => 'staf',
                'staf_jabatan' => 'Admin Loket (IT & Operasional)',
                'staf_shiftnama' => 'Siang',
                'staf_shiftmulai' => '13:30:00',
                'staf_shiftselesai' => '20:30:00',
            ],
        ];

        DB::table('staf')->upsert($stafs, ['staf_user_id'], ['staf_role', 'staf_jabatan', 'staf_shiftnama', 'staf_shiftmulai', 'staf_shiftselesai']);
    }
}
```

#### 5) PasienSeeder (`backend/database/seeders/PasienSeeder.php`)
> File `backend/database/seeders/PasienSeeder.php` asli berisi 101 data pasien statis (`USR-PAS-0001` s/d `USR-PAS-0101`, termasuk akun pasien uji `USR-PAS-0001` dan `USR-PAS-0101` Jake Sim). Di bawah ini adalah struktur inti beserta akun pasien uji utama (`USR-PAS-0001`):

```php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class PasienSeeder extends Seeder
{
    public function run(): void
    {
        $now = now();
        $password = Hash::make('Pasien123!');

        $users = [
            [
                'user_id' => 'USR-PAS-0001',
                'user_role' => 'pasien',
                'user_nama' => 'Yusuf Hidayat',
                'user_nik' => '3372020912254658',
                'user_nowa' => '081323756669',
                'user_email' => 'lintarkertapati@student.uns.ac.id',
                'user_password' => $password,
                'user_status' => 'aktif',
                'user_createdat' => $now,
                'user_updatedat' => $now,
            ],
            // ... USR-PAS-0002 s/d USR-PAS-0100 dengan pola kolom identik
        ];

        DB::table('user')->upsert($users, ['user_id'], ['user_role', 'user_nama', 'user_nik', 'user_nowa', 'user_email', 'user_password', 'user_status', 'user_updatedat']);

        $pasiens = [
            [
                'pasien_user_id' => 'USR-PAS-0001',
                'pasien_role' => 'pasien',
                'pasien_norm' => 'RM-2026-0001',
                'pasien_jeniskelamin' => 'Laki-laki',
                'pasien_tgllahir' => '2025-12-09',
                'pasien_alamat' => 'Jl. Ir. Sutami No. 36A',
                'pasien_nobpjs' => '0001136505587',
                'pasien_goldarah' => 'O',
                'pasien_alergiobat' => null,
                'pasien_poli_id' => 3,
            ],
            // ... RM-2026-0002 s/d RM-2026-0100
        ];

        DB::table('pasien')->upsert($pasiens, ['pasien_user_id'], ['pasien_role', 'pasien_norm', 'pasien_jeniskelamin', 'pasien_tgllahir', 'pasien_alamat', 'pasien_nobpjs', 'pasien_goldarah', 'pasien_alergiobat', 'pasien_poli_id']);
    }
}
```

### 6.2 Menjalankan Migrasi & Seeder
Jalankan perintah berikut di `backend/`:

```bash
docker compose exec app php artisan migrate:fresh --seed
docker compose exec app php artisan route:list --path=api/v1
```

Server API Laravel kini aktif di `http://localhost:8080/api/v1` dan `http://localhost:8080/api`.


---

## Tahap 7: Konfigurasi PHPUnit & Automated Test Suite

#### PHPUnit Configuration
`backend/phpunit.xml`
```xml
<?xml version="1.0" encoding="UTF-8"?>
<phpunit xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:noNamespaceSchemaLocation="vendor/phpunit/phpunit/phpunit.xsd"
         bootstrap="vendor/autoload.php"
         colors="true"
>
    <testsuites>
        <testsuite name="Unit">
            <directory>tests/Unit</directory>
        </testsuite>
        <testsuite name="Feature">
            <directory>tests/Feature</directory>
        </testsuite>
    </testsuites>
    <source>
        <include>
            <directory>app</directory>
        </include>
    </source>
    <php>
        <env name="APP_ENV" value="testing"/>
        <env name="APP_MAINTENANCE_DRIVER" value="file"/>
        <env name="BCRYPT_ROUNDS" value="4"/>
        <env name="BROADCAST_CONNECTION" value="null"/>
        <env name="CACHE_STORE" value="array"/>
        <env name="DB_CONNECTION" value="sqlite"/>
        <env name="DB_DATABASE" value=":memory:"/>
        <env name="DB_URL" value=""/>
        <env name="MAIL_MAILER" value="array"/>
        <env name="QUEUE_CONNECTION" value="sync"/>
        <env name="SESSION_DRIVER" value="array"/>
        <env name="PULSE_ENABLED" value="false"/>
        <env name="TELESCOPE_ENABLED" value="false"/>
        <env name="NIGHTWATCH_ENABLED" value="false"/>
    </php>
</phpunit>
```

### 7.1 Daftar Feature Tests (`backend/tests/Feature/`)
Seluruh pengujian otomatis berada di `backend/tests/Feature/`:
1. `PatientRegistrationTest.php` — Pengujian `/polis`, `/check-nik`, validasi NIK/email, registrasi & NORM.
2. `AuthLoginTest.php` — Pengujian login pasien via NIK, login dokter/admin via email, penolakan role mismatch, OTP valid/salah/expired, resend, `GET /me`, `PUT /me`, `PUT /me/password`, `POST /logout`.
3. `PasswordResetTest.php` — Pengujian alur lupa kata sandi (`/forgot-password`, `/forgot-password/resend-otp`, `/forgot-password/verify-otp`, `/reset-password`), email OTP SMTP (`ResetPasswordOtpMail`), lockout 5x gagal, serta single-use OTP & `reset_token`.
4. `SecurityFeaturesTest.php` — Verifikasi hashing bcrypt, `$hidden` password, reCAPTCHA, single-use OTP & lock 5x gagal, SQL Injection prevention, dan Rate Limiting (`throttle:login`, `throttle:otp_resend`).
5. `BookingTest.php` — Pengujian daftar dokter, cek kuota, batas H+1 s/d H+7, booking online + email konfirmasi, cegah duplikasi, dan reschedule (`ubah-jadwal` QR code tetap).
6. `QueueTrackerTest.php` — Pengujian `/display/tv`, live tracking, jadwal saya, dan antrean poli hari ini.
7. `LoketTest.php` — Pengujian RBAC loket, scan QR check-in, walk-in, panggil/recall/skip/layani/selesai, dan pencarian pasien via NIK/keyword.
8. `DokterPoliAndRekamMedisTest.php` — Pengujian antrean dokter, tombol `layani` dokter, enkripsi AES-256 langsung pada raw DB (termasuk `catatan_dokter`), serta riwayat medis pasien.
9. `AdminJadwalAndLaporanTest.php` — Pengujian CRUD jadwal dokter, status `cuti` + `keterangan_cuti`, `POST /admin/dokter`, laporan kunjungan (`user_nik`, `usia`, `jenis_kelamin`), dan export CSV.

Jalankan seluruh 73 test cases (751 assertions):
```bash
docker compose exec app php artisan test
```


---

## Tahap 8: Setup Frontend Vue 3 + Vite + Tailwind CSS v4 (1:1 Inti)

### 8.1 Inisialisasi Proyek & Instalasi Paket
Kembali ke direktori root `kliniku/` dan buat proyek Vue 3 + Tailwind CSS v4:

```bash
cd ..
npm create vue@latest frontend
cd frontend
npm install
npm install axios tailwindcss @tailwindcss/vite qrcode html5-qrcode
```

### 8.2 Konfigurasi & Kode Inti Frontend (`frontend/`)

#### 1) package.json
`frontend/package.json`
```json
{
  "name": "fe_kliniku",
  "version": "0.0.0",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "@tailwindcss/vite": "^4.3.5",
    "axios": "^1.21.1",
    "html5-qrcode": "^2.3.9",
    "qrcode": "^1.5.4",
    "tailwindcss": "^4.3.5",
    "vue": "^3.5.42",
    "vue-router": "^5.5.1"
  },
  "devDependencies": {
    "@vitejs/plugin-vue": "^6.0.8",
    "vite": "^8.2.2",
    "vite-plugin-vue-devtools": "^8.2.1"
  },
  "engines": {
    "node": "^22.18.0 || >=24.12.0"
  }
}
```

#### 2) vite.config.js
`frontend/vite.config.js`
```javascript
import { fileURLToPath, URL } from 'node:url'

import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import vueDevTools from 'vite-plugin-vue-devtools'
import tailwindcss from '@tailwindcss/vite'

// https://vite.dev/config/
export default defineConfig({
  plugins: [
    vue(),
    vueDevTools(),
    tailwindcss(),
  ],
  resolve: {
    alias: {
      '@': fileURLToPath(new URL('./src', import.meta.url)),
    },
  },
})
```

#### 3) index.html
`frontend/index.html`
```html
<!DOCTYPE html>
<html lang="id">
  <head>
    <meta charset="UTF-8">
    <link rel="icon" type="image/png" href="/logo-kliniku.png">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>KLINIKU - Layanan Pasien Terpadu</title>
    <!-- Google Fonts: Plus Jakarta Sans -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
  </head>
  <body>
    <div id="app"></div>
    <script type="module" src="/src/main.js"></script>
  </body>
</html>
```

#### 4) src/assets/main.css
`frontend/src/assets/main.css`
```css
@import "tailwindcss";

@layer base {
  body {
    font-family: 'Plus Jakarta Sans', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif;
    background-color: #FFF7FA;
    color: #2D2428;
    -webkit-font-smoothing: antialiased;
    -moz-osx-font-smoothing: grayscale;
    min-height: 100vh;
  }
}
```

#### 5) src/main.js
`frontend/src/main.js`
```javascript
import { createApp } from 'vue'
import App from './App.vue'
import router from './router'
import './assets/main.css'

const app = createApp(App)
app.use(router)
app.mount('#app')
```

#### 6) src/App.vue
`frontend/src/App.vue`
```vue
<script setup>
import { RouterView } from 'vue-router'
</script>

<template>
  <RouterView />
</template>
```

#### 7) src/router/index.js
`frontend/src/router/index.js`
```javascript
export { default } from './router.js'
```

#### 8) src/router/router.js
`frontend/src/router/router.js`
```javascript
import { createRouter, createWebHistory } from 'vue-router'
import LoginView from '../views/auth/LoginView.vue'
import RegisterView from '../views/auth/RegisterView.vue'
import OtpView from '../views/auth/OtpView.vue'
import PatientLayout from '../layouts/PatientLayout.vue'
import BerandaView from '../views/pasien/BerandaView.vue'
import BookingView from '../views/pasien/BookingView.vue'
import RiwayatView from '../views/pasien/RiwayatView.vue'
import ProfilView from '../views/pasien/ProfilView.vue'
import DokterDashboardView from '../views/dokter/DokterDashboardView.vue'
import DashboardView from '../views/admin/DashboardView.vue'
import PendaftaranView from '../views/admin/PendaftaranView.vue'
import JadwalKuotaView from '../views/admin/JadwalKuotaView.vue'
import LaporanView from '../views/admin/LaporanView.vue'
import TvDisplayView from '../views/tv/TvDisplayView.vue'

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    {
      path: '/',
      redirect: '/login' // Biar pas dibuka pertama langsung ke halaman Login
    },
    {
      path: '/login',
      name: 'login',
      component: LoginView
    },
    {
      path: '/register',
      name: 'register',
      component: RegisterView
    },
    {
      path: '/verifikasi-otp',
      name: 'verifikasi-otp',
      component: OtpView
    },
    // Rute Portal Dokter
    {
      path: '/dokter',
      name: 'dokter-dashboard',
      component: DokterDashboardView
    },
    // Rute Portal Admin Loket
    {
      path: '/admin',
      name: 'admin-dashboard',
      component: DashboardView
    },
    {
      path: '/admin/pendaftaran',
      name: 'admin-pendaftaran',
      component: PendaftaranView
    },
    {
      path: '/admin/jadwal',
      name: 'admin-jadwal',
      component: JadwalKuotaView
    },
    {
      path: '/admin/laporan',
      name: 'admin-laporan',
      component: LaporanView
    },
    // Rute Simulasi TV Ruang Tunggu
    {
      path: '/tv',
      name: 'tv-display',
      component: TvDisplayView
    },
    {
      path: '/simulasi-tv',
      redirect: '/tv'
    },
    // Rute Pasien yang dibungkus oleh PatientLayout
    {
      path: '/',
      component: PatientLayout,
      children: [
        {
          path: 'beranda',
          name: 'beranda',
          component: BerandaView
        },
        {
          path: 'booking',
          name: 'booking',
          component: BookingView
        },
        {
          path: 'riwayat',
          name: 'riwayat',
          component: RiwayatView
        },
        {
          path: 'profil',
          name: 'profil',
          component: ProfilView
        }
      ]
    }
  ]
})

export default router
```

#### 9) src/services/api.js
`frontend/src/services/api.js`
```javascript
import axios from 'axios';

const api = axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL || 'http://localhost:8080/api',
  headers: {
    'Content-Type': 'application/json',
    Accept: 'application/json',
  },
});

api.interceptors.request.use(
  (config) => {
    const token = localStorage.getItem('token');

    if (token) {
      config.headers = config.headers || {};
      config.headers.Authorization = `Bearer ${token}`;
    }

    return config;
  },
  (error) => Promise.reject(error)
);

export default api;
```

#### 10) src/layouts/PatientLayout.vue
`frontend/src/layouts/PatientLayout.vue`
```vue
<script setup>
import { RouterView } from 'vue-router'
</script>

<template>
  <div class="min-h-screen w-full bg-[#f3e8ee] flex justify-center max-[480px]:bg-[#fff7fa]">
    <div class="w-full max-w-[430px] min-h-screen bg-[#fff7fa] shadow-[0_0_32px_rgba(109,49,79,0.08)] max-[480px]:shadow-none relative flex flex-col">
      <RouterView />
    </div>
  </div>
</template>
```

#### 11) src/components/PatientHeader.vue
`frontend/src/components/PatientHeader.vue`
```vue
<script setup>
import { ref, onMounted, onUnmounted } from 'vue'
import logoKliniku from '@/assets/logo-kliniku.png'

const logoLoadError = ref(false)
const patientAvatar = ref('')

const loadAvatar = () => {
  try {
    const saved = localStorage.getItem('kliniku_patient_profile')
    if (saved) {
      const parsed = JSON.parse(saved)
      if (parsed.foto) {
        patientAvatar.value = parsed.foto
        return
      }
    }
    const activeUser = localStorage.getItem('kliniku_active_user')
    if (activeUser) {
      const parsed = JSON.parse(activeUser)
      if (parsed.foto) {
        patientAvatar.value = parsed.foto
        return
      }
    }
    patientAvatar.value = ''
  } catch (e) {
    patientAvatar.value = ''
  }
}

onMounted(() => {
  loadAvatar()
  window.addEventListener('kliniku-profile-updated', loadAvatar)
  window.addEventListener('storage', loadAvatar)
})

onUnmounted(() => {
  window.removeEventListener('kliniku-profile-updated', loadAvatar)
  window.removeEventListener('storage', loadAvatar)
})
</script>

<template>
  <header class="sticky top-0 left-0 w-full bg-white border-b border-[#F2CEDD] z-40 flex justify-between items-center p-[12px_18px] box-border">
    <div class="flex items-center gap-2">
      <!-- Logo KLINIKU -->
      <img
        v-if="!logoLoadError"
        :src="logoKliniku"
        alt="Logo KLINIKU"
        class="h-[26px] w-auto object-contain"
        @error="logoLoadError = true"
      />
      <!-- Fallback SVG jika logo terkendala -->
      <svg
        v-else
        class="w-[26px] h-[26px]"
        viewBox="0 0 32 32"
        fill="none"
      >
        <rect width="32" height="32" rx="8" fill="#F8D6E6" />
        <path d="M16 6v20M6 16h20" stroke="#6D314F" stroke-width="4" stroke-linecap="round" />
      </svg>
      <span class="text-[16px] font-extrabold text-[#1F1A1D] tracking-[0.5px]">KLINIKU</span>
    </div>

    <div class="flex items-center gap-[14px]">
      <!-- Lingkaran Avatar Pengguna -->
      <router-link to="/profil" class="block">
        <div class="w-8 h-8 rounded-full bg-[#D9D9D9] shrink-0 overflow-hidden border border-[#F2CEDD] flex items-center justify-center cursor-pointer hover:ring-2 hover:ring-[#6D314F]/30 transition-all" aria-label="Avatar Pasien">
          <img v-if="patientAvatar" :src="patientAvatar" alt="Avatar Pasien" class="w-full h-full object-cover" />
          <svg v-else class="w-5 h-5 text-[#9E9E9E]" viewBox="0 0 24 24" fill="currentColor">
            <path d="M12 12c2.21 0 4-1.79 4-4s-1.79-4-4-4-4 1.79-4 4 1.79 4 4 4zm0 2c-2.67 0-8 1.34-8 4v2h16v-2c0-2.66-5.33-4-8-4z" />
          </svg>
        </div>
      </router-link>
    </div>
  </header>
</template>
```

#### 12) src/components/PatientBottomNav.vue
`frontend/src/components/PatientBottomNav.vue`
```vue
<script setup>
import { RouterLink } from 'vue-router'
</script>

<template>
  <nav class="fixed bottom-0 left-1/2 -translate-x-1/2 w-full max-w-[430px] h-[64px] bg-white border-t border-[#F0D9E5] flex justify-around items-center z-50 box-border">
    <!-- Menu Beranda -->
    <RouterLink
      to="/beranda"
      class="flex flex-col items-center justify-center gap-1 no-underline text-[#7E7379] text-[11px] font-medium transition-colors duration-150 w-1/3 h-full hover:text-[#6D314F] [&.router-link-active]:text-[#6D314F] [&.router-link-active]:font-extrabold [&.router-link-active_svg]:scale-105"
    >
      <svg viewBox="0 0 24 24" class="w-[22px] h-[22px] transition-transform duration-150" fill="currentColor">
        <path d="M10 20v-6h4v6h5v-8h3L12 3 2 12h3v8z" />
      </svg>
      <span>Beranda</span>
    </RouterLink>

    <!-- Menu Riwayat -->
    <RouterLink
      to="/riwayat"
      class="flex flex-col items-center justify-center gap-1 no-underline text-[#7E7379] text-[11px] font-medium transition-colors duration-150 w-1/3 h-full hover:text-[#6D314F] [&.router-link-active]:text-[#6D314F] [&.router-link-active]:font-extrabold [&.router-link-active_svg]:scale-105"
    >
      <svg
        viewBox="0 0 24 24"
        class="w-[22px] h-[22px] transition-transform duration-150"
        fill="none"
        stroke="currentColor"
        stroke-width="2"
        stroke-linecap="round"
        stroke-linejoin="round"
      >
        <path d="M4 20h7M4 4h5l2 3h9a2 2 0 0 1 2 2v2" />
        <path d="M4 4v16" />
        <circle cx="16.5" cy="16.5" r="4.5" />
        <polyline points="16.5 14 16.5 16.5 18 18" />
      </svg>
      <span>Riwayat</span>
    </RouterLink>

    <!-- Menu Profil -->
    <RouterLink
      to="/profil"
      class="flex flex-col items-center justify-center gap-1 no-underline text-[#7E7379] text-[11px] font-medium transition-colors duration-150 w-1/3 h-full hover:text-[#6D314F] [&.router-link-active]:text-[#6D314F] [&.router-link-active]:font-extrabold [&.router-link-active_svg]:scale-105"
    >
      <svg
        viewBox="0 0 24 24"
        class="w-[22px] h-[22px] transition-transform duration-150"
        fill="none"
        stroke="currentColor"
        stroke-width="2"
        stroke-linecap="round"
        stroke-linejoin="round"
      >
        <circle cx="12" cy="12" r="10" />
        <circle cx="12" cy="9" r="3.2" />
        <path d="M6.3 18.7c1.4-2.5 3.5-3.7 5.7-3.7s4.3 1.2 5.7 3.7" />
      </svg>
      <span>Profil</span>
    </RouterLink>
  </nav>
</template>
```

#### 13) src/components/AdminLogoutModal.vue
`frontend/src/components/AdminLogoutModal.vue`
```vue
<script setup>
defineProps({
  isOpen: {
    type: Boolean,
    default: false
  },
  adminName: {
    type: String,
    default: 'Siti Rahmawati'
  }
})

defineEmits(['close', 'confirm'])
</script>

<template>
  <Teleport to="body">
    <Transition
      enter-active-class="transition-all duration-200 ease-out"
      enter-from-class="opacity-0 scale-95"
      enter-to-class="opacity-100 scale-100"
      leave-active-class="transition-all duration-150 ease-in"
      leave-from-class="opacity-100 scale-100"
      leave-to-class="opacity-0 scale-95"
    >
      <div
        v-if="isOpen"
        class="fixed inset-0 z-[9999] bg-black/50 backdrop-blur-[2px] flex items-center justify-center p-4"
        @click.self="$emit('close')"
      >
        <div class="w-full max-w-[400px] bg-white rounded-[22px] border border-[#F2CEDD] p-6 shadow-[0_20px_50px_rgba(109,49,79,0.2)] text-center flex flex-col items-center box-border animate-in fade-in zoom-in-95 duration-200">
          <!-- Icon Keluar Rose / Merah -->
          <div class="w-14 h-14 rounded-full bg-rose-50 text-[#DC2626] border-2 border-rose-100 flex items-center justify-center mb-4 shadow-xs">
            <svg class="w-7 h-7 text-[#DC2626]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4" />
              <polyline points="16 17 21 12 16 7" />
              <line x1="21" y1="12" x2="9" y2="12" />
            </svg>
          </div>

          <h3 class="text-[18px] font-extrabold text-[#1F1A1D] m-0">Keluar dari Portal Admin?</h3>
          <p class="text-[13px] text-[#55464D] mt-2 mb-4 leading-relaxed">
            Apakah Anda yakin ingin keluar dari sesi kerja Loket Pendaftaran? Anda harus masuk kembali untuk mengelola antrean pasien.
          </p>

          <!-- Info Admin Card -->
          <div class="w-full bg-[#FFF7FA] border border-[#F2CEDD] rounded-[14px] p-3.5 mb-5 text-left flex items-center justify-between">
            <div class="flex items-center gap-3 min-w-0">
              <div class="w-9 h-9 rounded-full bg-[#6D314F] text-white flex items-center justify-center font-bold text-sm shrink-0">
                {{ adminName ? adminName.charAt(0) : 'A' }}
              </div>
              <div class="min-w-0">
                <span class="text-[13px] font-black text-[#1F1A1D] block leading-tight truncate">{{ adminName || 'Siti Rahmawati' }}</span>
                <span class="text-[11px] font-semibold text-[#8C4B6A] block mt-0.5">Petugas Admin Loket</span>
              </div>
            </div>
            <span class="px-2.5 py-1 rounded-full text-[10.5px] font-black bg-rose-100 text-[#DC2626] shrink-0">
              Keluar
            </span>
          </div>

          <!-- Tombol Pilihan: Yakin / Tidak -->
          <div class="flex items-center gap-3 w-full">
            <button
              type="button"
              @click="$emit('close')"
              class="flex-1 py-2.5 px-4 rounded-[12px] border border-[#E5BED1] bg-white text-[#55464D] font-bold text-[13px] hover:bg-[#FFF7FA] cursor-pointer transition-colors"
            >
              Batal
            </button>
            <button
              type="button"
              @click="$emit('confirm')"
              class="flex-1 py-2.5 px-4 rounded-[12px] border border-transparent bg-[#DC2626] text-white font-bold text-[13px] hover:bg-[#B91C1C] cursor-pointer transition-colors shadow-sm"
            >
              Keluar
            </button>
          </div>
        </div>
      </div>
    </Transition>
  </Teleport>
</template>
```

### 8.3 Daftar Halaman Vue (`frontend/src/views/`) & Kontrak Pemanggilan API
Buat ke-13 halaman Vue pada jalur yang telah didaftarkan di `src/router/router.js`:
1. `src/views/auth/LoginView.vue`: Form login + widget Google reCAPTCHA v2 -> `POST /login` -> simpan sesi OTP di `sessionStorage` -> arahkan ke `/verifikasi-otp`.
2. `src/views/auth/OtpView.vue`: Input OTP 6 digit -> `POST /verify-otp` (`POST /resend-otp`) -> simpan JWT di `localStorage('token')` & role di `localStorage('role')` -> redirect ke `/beranda`, `/dokter`, atau `/admin`.
3. `src/views/auth/RegisterView.vue`: Form registrasi -> `POST /check-nik`, `GET /polis`, `POST /register`.
4. `src/views/pasien/BerandaView.vue`: Dashboard mobile pasien -> `GET /me`, `GET /antrean/saya`, `GET /antrean/live/{id}`, `GET /booking/{id}/tiket`, `POST /booking/{id}/batal`, `PUT /booking/{id}/ubah-jadwal`.
5. `src/views/pasien/BookingView.vue`: Booking stepper 3 langkah -> `GET /polis`, `GET /booking/dokter`, `POST /booking/cek-kuota`, `POST /booking`.
6. `src/views/pasien/RiwayatView.vue`: Daftar & detail RME terdekripsi -> `GET /pasien/riwayat-medis`, `GET /pasien/riwayat-medis/{id}`.
7. `src/views/pasien/ProfilView.vue`: Profil pasien -> `GET /me`, `PUT /me`, `PUT /me/password`, `POST /logout`.
8. `src/views/dokter/DokterDashboardView.vue`: Portal dokter -> `GET /me`, `GET /dokter/antrean-hari-ini`, `POST /dokter/antrean/{id}/layani`, `GET /dokter/pasien/{id}/rekam-medis`, `POST /dokter/rekam-medis`.
9. `src/views/admin/DashboardView.vue`: Loket admin -> `GET /loket/antrean-hari-ini`, `POST /loket/checkin-qr`, `POST /loket/antrean/{id}/panggil`, `panggil-ulang`, `lewati`, `layani`, `selesai`.
10. `src/views/admin/PendaftaranView.vue`: Walk-in loket -> `GET /loket/pasien/cari?nik=...`, `POST /check-nik`, `POST /loket/pendaftaran-walkin`.
11. `src/views/admin/JadwalKuotaView.vue`: Kelola dokter & jadwal -> `POST /admin/dokter`, `GET/POST /admin/jadwal`, `PUT /admin/jadwal/{id}`, `DELETE /admin/jadwal/{id}`.
12. `src/views/admin/LaporanView.vue`: Rekapitulasi kunjungan & export CSV -> `GET /admin/laporan-kunjungan`, `GET /admin/laporan-kunjungan/export`.
13. `src/views/tv/TvDisplayView.vue`: Monitor TV ruang tunggu + Web Audio API & SpeechSynthesis TTS -> polling `GET /display/tv`.

### 8.4 Menjalankan Aplikasi Frontend Secara Lokal
```bash
cd frontend
echo "VITE_API_BASE_URL=http://localhost:8080/api" > .env
npm run dev
```
