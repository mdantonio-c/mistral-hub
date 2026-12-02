FROM postgres:14.6-alpine

ARG CURRENT_UID
RUN test -n "$CURRENT_UID"
ARG CURRENT_GID
RUN test -n "$CURRENT_GID"

# install usermod utility to change the user uid
RUN apk update --no-cache && apk upgrade --no-cache && apk add --no-cache shadow

COPY --chmod=555 postgres/pgs_init.sh /docker-entrypoint-initdb.d/setup-my-schema.sh
# permissions to others are required because postgres does not run with CURRENT_UID
# read to all
RUN mkdir -p /etc/postgresql && chmod 755 /etc/postgresql
COPY --chmod=444 postgres/postgresql.conf /etc/postgresql/postgresql.conf
# read&exec to all
COPY --chmod=555 postgres/version_upgrade.sh /usr/local/bin/version_upgrade
COPY --chmod=555 postgres/check_datadir.sh /check_datadir.sh

# Adding my own script as second line of the original entrypoint
RUN sed -i '4ibash /check_datadir.sh' /usr/local/bin/docker-entrypoint.sh

RUN DATADIR=$(dirname "${PGDATA}") && mkdir -p "${DATADIR}"/"${PG_MAJOR}"

WORKDIR /var/lib/postgresql/

COPY --chmod=740 postgres/reload-postgres.sh /usr/local/bin/reload
COPY common/banner.sh /etc/banner.sh
COPY postgres/print_versions.sh /etc/print_versions.sh
# /var/lib/postgresql is the home of the postgres as defined in
# https://github.com/docker-library/postgres/blob/master/13/alpine/Dockerfile

# REMOVED: RUN echo '/bin/ash /etc/banner.sh' >> /var/lib/postgresql/.bashrc
# Banner is already shown in check_datadir.sh at startup, no need to show it on every shell access
