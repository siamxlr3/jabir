#!/bin/sh

# Set the correct port for Nginx (Render sets a PORT env var)
PORT="${PORT:-80}"
sed -i "s/80/${PORT}/g" /etc/nginx/sites-available/default

# Clear caches
php artisan config:clear
php artisan route:clear
php artisan view:clear

# Run migrations (force for production)
php artisan migrate --force

# Optimization
php artisan config:cache
php artisan route:cache
php artisan view:cache

# Set permissions for storage and cache
chown -R www-data:www-data /var/www/storage /var/www/bootstrap/cache
chmod -R 775 /var/www/storage /var/www/bootstrap/cache

# Start PHP-FPM in the background
php-fpm -D

# Start Nginx in the foreground
nginx -g "daemon off;"
