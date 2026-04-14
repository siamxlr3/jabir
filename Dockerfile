# --- Stage 1: Build JS Assets ---
FROM node:20-alpine AS node-builder

WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .
RUN npm run build

# --- Stage 2: Install PHP Dependencies ---
FROM php:8.2-fpm AS composer-builder

# Install composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /app
COPY composer.json composer.lock ./
RUN apt-get update && apt-get install -y git unzip libzip-dev zip && \
    docker-php-ext-install zip && \
    composer install --no-dev --optimize-autoloader --no-scripts

# --- Stage 3: Final Production Image ---
FROM php:8.2-fpm

# Install system dependencies and Nginx
RUN apt-get update && apt-get install -y \
    nginx \
    libpng-dev \
    libjpeg-dev \
    libfreetype6-dev \
    libzip-dev \
    zip \
    unzip \
    git \
    curl \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Install PHP extensions
RUN docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install gd pdo_mysql bcmath zip

# Set working directory
WORKDIR /var/www

# Copy application files
COPY . .
COPY --from=node-builder /app/public/build ./public/build
COPY --from=composer-builder /app/vendor ./vendor

# Copy custom configurations
COPY docker/nginx.conf /etc/nginx/sites-available/default
COPY docker/start.sh /usr/local/bin/start.sh

# Fix line endings and make start.sh executable
RUN sed -i 's/\r$//' /usr/local/bin/start.sh && \
    chmod +x /usr/local/bin/start.sh

# Set permissions
RUN chown -R www-data:www-data /var/www/storage /var/www/bootstrap/cache

# Expose the port (Render uses the PORT env var, but Nginx defaults to 80)
EXPOSE 80

# Run the entrypoint script
ENTRYPOINT ["/usr/local/bin/start.sh"]
