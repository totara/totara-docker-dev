# The official 8.6 images are ZTS (thread-safe) only, unlike 8.5 and older, and the 8.6 nts variant has no
# php-fpm. Extensions must be built for ZTS: an extension that does not support ZTS will not load.
FROM php:8.6-fpm-bookworm

ARG TIME_ZONE=Pacific/Auckland

# apt does not retry failed downloads, so a single timed out .deb from the Debian CDN fails
# the whole build. Older suites go cold in the CDN more often, but any suite can time out.
RUN echo 'Acquire::Retries "5";' > /etc/apt/apt.conf.d/80-retries

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get upgrade -y \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y \
        apt-transport-https \
        libfreetype6-dev \
        libjpeg62-turbo-dev \
        libwebp-dev \
        libmcrypt-dev \
        libpng-dev \
        libxml2-dev \
        libicu-dev \
        libpq-dev \
        gnupg2 \
        cron \
        nano \
        vim \
        wget \
        openssl \
        locales \
        tzdata \
        git \
        libzip-dev \
        libmemcached-dev \
        zip \
        netcat-traditional \
        bc \
        ghostscript \
        graphviz \
        aspell \
        clamdscan \
        libldap2-dev \
        libltdl-dev \
        libc-client-dev \
        libkrb5-dev \
        libssl-dev \
        libpspell-dev \
        libenchant-2-dev \
        hunspell-en-us \
        hunspell-en-gb \
        xmlstarlet \
        libtool \
        bison \
        libonig-dev

COPY --from=ghcr.io/php/pie:bin /pie /usr/bin/pie

# The 8.6 base images no longer compile mbstring in, so it is built here.
RUN docker-php-ext-install -j$(nproc) \
        mbstring \
        zip \
        intl \
        soap \
        pdo_pgsql \
        pdo_mysql \
        pgsql \
        mysqli \
        exif \
        ldap \
        pcntl \
        enchant \
    && docker-php-ext-configure gd \
            --with-freetype \
            --with-jpeg \
            --with-webp \
    && docker-php-ext-install -j$(nproc) gd

RUN git clone https://github.com/longxinH/xhprof.git ./xhprof \
    && cd xhprof \
    && git checkout v2.3.10 \
    && cd extension/ \
    && phpize \
    && ./configure \
    && make && make install

RUN echo "extension=xhprof.so" >> /usr/local/etc/php/conf.d/xhprof.ini \
    && echo "xhprof.output_dir = /tmp/xhprof" >> /usr/local/etc/php/conf.d/xhprof.ini

# The PHP 8.6 images no longer ship pecl, so extensions are installed with pie. pie enables each extension it installs.
RUN pie install igbinary/igbinary:3.2.17RC1

# 3.5.x refuses to configure on PHP 8.6
RUN pie install xdebug/xdebug:3.6.0alpha1

# 6.4.0RC1 is the first redis release that builds on PHP 8.6
RUN pie install phpredis/phpredis:6.4.0RC3

# 1.2.8 is the first excimer release that builds on PHP 8.6
RUN pie install wikimedia/excimer:1.2.8

# TODO: memcached 3.4.0 and pcov 1.0.12 do not work on PHP 8.6. The fixes are only on their main branches,
# so these are pinned to commits from them. Switch to the first release that includes the fixes.
RUN pie install php-memcached/php-memcached:dev-master#f9c47538335df2040a0c2fc2a838ca65e59084fa
RUN pie install pecl/pcov:dev-develop#3795c08561d69ca7f55f693492de59a65a6a182d

# TODO: imap 1.0.3 does not build on PHP 8.6. The fix is only on master, so this builds a pinned commit
# from it. imap has no official pie package, so switch to the pecl.php.net tarball of the first release
# that includes the fix.
RUN commit=c441c79add125f5a01f88332805221edeebe47b0 \
    && curl --fail --silent --show-error --location --retry 3 --retry-all-errors --retry-delay 10 \
        -o /tmp/imap.tar.gz "https://github.com/php/pecl-mail-imap/archive/$commit.tar.gz" \
    && mkdir /tmp/imap \
    && tar -xzf /tmp/imap.tar.gz -C /tmp/imap --strip-components=1 \
    && cd /tmp/imap \
    && phpize \
    && ./configure --with-kerberos --with-imap-ssl \
    && make -j$(nproc) \
    && make install \
    && cd / \
    && rm -rf /tmp/imap /tmp/imap.tar.gz \
    && docker-php-ext-enable imap

# TODO: pspell does not build on PHP 8.6 and has no fix upstream yet. It has no official pie package
# either, so build it from the pecl.php.net release tarball once a fixed release is out.
# RUN curl --fail --silent --show-error --location --retry 3 --retry-all-errors --retry-delay 10 \
#         -o /tmp/pspell.tgz "https://pecl.php.net/get/pspell-1.0.1.tgz" \
#     && mkdir /tmp/pspell \
#     && tar -xzf /tmp/pspell.tgz -C /tmp/pspell --strip-components=1 \
#     && cd /tmp/pspell \
#     && phpize \
#     && ./configure \
#     && make -j$(nproc) \
#     && make install \
#     && cd / \
#     && rm -rf /tmp/pspell /tmp/pspell.tgz \
#     && docker-php-ext-enable pspell

# Install composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# we need en_US locales for MSSQL connection to work
# we need en_AU locales for behat to work
# Extra locales allow testing non-English and RTL formatting
RUN for locale in \
        en_US.UTF-8 \
        en_AU.UTF-8 \
        de_DE.UTF-8 \
        fr_FR.UTF-8 \
        es_ES.UTF-8 \
        ar_AE.UTF-8 \
        he_IL.UTF-8; \
    do \
        sed -i -e "s/# ${locale} UTF-8/${locale} UTF-8/" /etc/locale.gen; \
    done && \
    dpkg-reconfigure --frontend=noninteractive locales && \
    update-locale LANG=en_US.UTF-8

ENV LANG=en_US.UTF-8
ENV LANGUAGE=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

# install mssql extension
RUN curl https://packages.microsoft.com/keys/microsoft.asc | apt-key add - \
    && curl https://packages.microsoft.com/config/debian/11/prod.list > /etc/apt/sources.list.d/mssql-release.list \
    && apt-get update && ACCEPT_EULA=Y apt-get install -y \
    msodbcsql18 \
    mssql-tools18 \
    unixodbc-dev

RUN echo 'export PATH="$PATH:/opt/mssql-tools/bin"' >> ~/.bash_profile \
    && echo 'export PATH="$PATH:/opt/mssql-tools/bin"' >> ~/.bashrc

# 5.14.0 is the first sqlsrv release that supports PHP 8.6, and from 5.14.0 it is only published to pie, not pecl.
# pie enables each extension it installs.
RUN pie install microsoft/sqlsrv:5.14.0 \
    && pie install microsoft/pdo_sqlsrv:5.14.0

RUN ln -fs /usr/share/zoneinfo/${TIME_ZONE} /etc/localtime \
    && dpkg-reconfigure --frontend noninteractive tzdata

COPY config/php.ini /usr/local/etc/php/
COPY config/fpm.conf /usr/local/etc/php-fpm.d/zz-totara.conf
COPY config/clamd.conf /etc/clamav/clamd.conf

# Source each .sh file found in the /shell/ folder, always source the default_aliases.sh file first
RUN echo 'if [[ -e "/root/custom_shell/default-aliases.sh" ]]; then source "/root/custom_shell/default-aliases.sh"; fi' >> ~/.bashrc && \
  echo 'for f in /root/custom_shell/*.sh; do [[ "$f" != "/root/custom_shell/default-aliases.sh" && -e "$f" ]] && source "$f"; done;' >> ~/.bashrc

# Have the option of using the oh my zsh shell.
RUN apt-get update && apt-get install -y zsh
RUN sh -c "$(curl https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" --unattended
RUN git clone https://github.com/romkatv/powerlevel10k ~/.oh-my-zsh/custom/themes/powerlevel10k
RUN git clone https://github.com/zsh-users/zsh-autosuggestions ~/.oh-my-zsh/custom/plugins/zsh-autosuggestions
RUN git clone https://github.com/zsh-users/zsh-completions ~/.oh-my-zsh/custom/plugins/zsh-completions
RUN git clone https://github.com/zsh-users/zsh-syntax-highlighting ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting
RUN echo 'setopt +o nomatch' > ~/.zshrc
RUN echo 'source ~/custom_shell/.zshrc' >> ~/.zshrc
RUN cat ~/.bashrc >> ~/.zshrc

# Distrust the eMudhra (emSign) root CAs and Sectigo's AAA Certificate Services root. In October 2026
# the private keys of six eMudhra TLS intermediate CAs were found to be trivially recoverable. They were
# issued by emSign Root TLS CA - G3, which chains to emSign ECC Root CA - G3, and were cross-signed by
# AAA Certificate Services. Older Debian CA bundles still trust both roots, and PHP and curl do not check
# revocation. The other emSign roots are distrusted as a precaution. Where an entry is absent this
# changes nothing. The build fails if any of these roots is still in the trusted bundle afterwards, or if
# the bundle cannot be read.
RUN sed -i -E 's#^(mozilla/emSign_.*|mozilla/Comodo_AAA_Services_root\.crt)$#!\1#' /etc/ca-certificates.conf \
    && update-ca-certificates --fresh \
    && openssl crl2pkcs7 -nocrl -certfile /etc/ssl/certs/ca-certificates.crt \
        | openssl pkcs7 -print_certs -noout > /tmp/ca-subjects \
    && grep -q '^subject=' /tmp/ca-subjects \
    && ! grep -qE '^subject=.*(emSign|AAA Certificate Services)' /tmp/ca-subjects \
    && rm /tmp/ca-subjects

COPY smoke-test.sh /usr/local/bin/totara-php-smoke-test
RUN chmod +x /usr/local/bin/totara-php-smoke-test \
    && /usr/local/bin/totara-php-smoke-test

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
ENTRYPOINT [ "/entrypoint.sh" ]
