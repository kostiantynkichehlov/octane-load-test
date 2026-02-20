FROM php:8.4-cli-bookworm

COPY --from=mlocati/php-extension-installer /usr/bin/install-php-extensions /usr/local/bin/
RUN install-php-extensions pcntl sockets swoole pdo_sqlite

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

RUN apt-get update && apt-get install -y --no-install-recommends unzip git && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY app/composer.json app/composer.lock ./
RUN composer install --no-dev --optimize-autoloader --no-scripts

COPY app/ .
RUN rm -f bootstrap/cache/*.php \
    && cp .env.example .env \
    && php artisan key:generate \
    && chmod -R 775 storage bootstrap/cache database \
    && touch database/database.sqlite

EXPOSE 8000
ENTRYPOINT ["php", "artisan", "octane:start", "--server=swoole", "--host=0.0.0.0", "--port=8000", "--workers=16"]
