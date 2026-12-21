#!/bin/sh
set -eu

check_php_extension() {
    extension="$1"
    if ! php -r "exit(extension_loaded('$extension') ? 0 : 1);"; then
        echo "Missing PHP extension: ${extension}" >&2
        exit 1
    fi
}

check_locale() {
    locale_name="$1"
    if ! locale -a | grep -qi "^${locale_name}[.].*utf"; then
        echo "Missing locale: ${locale_name}.UTF-8" >&2
        exit 1
    fi
}

php -v >/dev/null
composer --version >/dev/null
php-fpm -t

for extension in \
    gd \
    igbinary \
    intl \
    ldap \
    mbstring \
    memcached \
    mysqli \
    pcov \
    pdo_mysql \
    pdo_pgsql \
    pgsql \
    redis \
    soap \
    xdebug \
    xhprof \
    zip
do
    check_php_extension "$extension"
done

check_php_extension sqlsrv
check_php_extension pdo_sqlsrv

check_locale en_US
check_locale en_AU
