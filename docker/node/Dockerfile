ARG NODE_VERSION=lts
FROM node:${NODE_VERSION} as runner

LABEL maintainer="Ali Fadaei <itsalifadaei@gmail.com>"

#
#--------------------------------------------------------------------------
# Setup
#--------------------------------------------------------------------------
#
ARG WORKDIR=/var/www
WORKDIR ${WORKDIR}

ENV NODE_ENV production

COPY ./entrypoint.sh /var/entrypoint.sh

#
#--------------------------------------------------------------------------
# Final Touch
#--------------------------------------------------------------------------
#

USER root

# Clean up
RUN apt-get clean && \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* && \
    rm /var/log/lastlog /var/log/faillog

# Configure non-root user.
ARG PUID=1000
ENV PUID ${PUID}
ARG PGID=1000
ENV PGID ${PGID}
ARG PNAME=root
ENV PNAME ${PNAME}

RUN set -xe; \
    apt-get update -yqq && \
    groupadd -g ${PGID} ${PNAME} && \
    useradd -l -u ${PUID} -g ${PNAME} -m ${PNAME} && \
    usermod -p "*" ${PNAME} -s /bin/bash && \
    chown ${PUID}:${PGID} /var/entrypoint.sh && \
    chmod 755 /var/entrypoint.sh

USER ${PNAME}

ENTRYPOINT /var/entrypoint.sh