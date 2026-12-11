# KLINIKU Backend - Production Image for Render
# Base image sudah berisi PHP 8.4, Nginx, Composer, dan init system s6.

FROM shinsenter/laravel:php8.4-nginx

WORKDIR /var/www/html

# Salin kode backend. vendor/ dan .env dikecualikan lewat .dockerignore.
COPY . /var/www/html

# Dependensi Composer khusus produksi (tanpa dev/test).
RUN composer install --no-dev --optimize-autoloader --no-interaction --no-scripts \
    && rm -rf tests .phpunit.result.cache

# Folder Laravel yang harus bisa ditulis web server, dan ownership seluruh app
# agar hook fix-ownership tidak menjalankan chown besar-besaran saat container start.
RUN chown -R www-data:www-data /var/www/html \
    && chmod -R 775 storage bootstrap/cache

# Render menyuntikkan port lewat $PORT (nginx default: 80).
# Hook ini menulis ulang listen directive tepat sebelum nginx dijalankan.
RUN printf '%s\n' \
        '#!/usr/bin/env bash' \
        'PORT="${PORT:-80}"' \
        'CONF=/etc/nginx/sites-enabled/00-default.conf' \
        'sed -i "s/listen 80 reuseport default_server;/listen ${PORT} reuseport default_server;/" "$CONF"' \
        'sed -i "s/listen \[::\]:80 reuseport default_server;/listen [::]:${PORT} reuseport default_server;/" "$CONF"' \
        > /etc/hooks/server/05-listen-port \
    && chmod +x /etc/hooks/server/05-listen-port
