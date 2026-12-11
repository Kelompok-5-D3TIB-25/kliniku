# Sertifikat CA Database (TiDB Cloud)

Letakkan file CA certificate TiDB di folder ini, misalnya `tidb-ca.pem`.

File CA diunduh dari panel **Connect** cluster TiDB Cloud Anda (untuk TiDB Cloud
Serverless biasanya `isrgrootx1.pem`, untuk Dedicated `ca.pem`).

Setelah file ada di sini, set environment variable berikut di Render:

```dotenv
MYSQL_ATTR_SSL_CA=/var/www/html/database/certs/tidb-ca.pem
```

Nilai itu dibaca oleh `config/database.php` pada opsi koneksi MySQL
(`Mysql::ATTR_SSL_CA`) dan dipakai PDO untuk koneksi TLS ke TiDB.
