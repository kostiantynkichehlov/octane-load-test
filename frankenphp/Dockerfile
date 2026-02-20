FROM dunglas/frankenphp:1-php8.4-bookworm

RUN install-php-extensions pcntl pdo_sqlite

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

RUN apt-get update && apt-get install -y --no-install-recommends unzip git && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY app/composer.json app/composer.lock ./
RUN composer install --no-dev --optimize-autoloader --no-scripts

COPY app/ .
COPY Caddyfile /etc/caddy/Caddyfile
RUN rm -f bootstrap/cache/*.php \
    && cp .env.example .env \
    && php artisan key:generate \
    && chmod -R 775 storage bootstrap/cache database \
    && touch database/database.sqlite

ENV SERVER_NAME=":8000"
EXPOSE 8000

ENTRYPOINT ["php", "artisan", "octane:frankenphp", "--host=0.0.0.0", "--port=8000", "--workers=4", "--caddyfile=/etc/caddy/Caddyfile"]
