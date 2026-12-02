FROM redis:7.0.7

ARG CURRENT_UID
RUN test -n "$CURRENT_UID"
ARG CURRENT_GID
RUN test -n "$CURRENT_GID"

# Bullseye security packages are archived; migrate to a supported base image later.
RUN sed -i 's|http://deb.debian.org/debian-security|http://archive.debian.org/debian-security|g' /etc/apt/sources.list \
    && apt-get update -qq \
    && apt-get dist-upgrade --yes -qq \
    && apt-get autoremove --yes && apt-get clean && rm -rf /var/lib/apt/lists/*

COPY --chmod=740 redis/reload-redis.sh /usr/local/bin/reload
COPY --chmod=740 redis/fix_user.sh /fix_user.sh

RUN sed -i '3iif [ `id -u` -eq 0 ] ; then /fix_user.sh; fi' /usr/local/bin/docker-entrypoint.sh
COPY common/banner.sh /etc/banner.sh
COPY redis/print_versions.sh /etc/print_versions.sh
RUN echo '/bin/bash /etc/banner.sh' >> /etc/bash.bashrc
