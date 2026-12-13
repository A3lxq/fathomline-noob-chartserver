FROM debian:12-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        vsftpd \
        openssh-server \
        sudo \
        python3 \
        findutils \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /srv/ftp/charts /srv/ftp/archive

COPY docker/ftp-charts/ /srv/ftp/charts/
COPY docker/ftp-archive/ /srv/ftp/archive/
COPY docker/vsftpd.conf /etc/vsftpd.conf
COPY docker/generate_flags.py /opt/generate_flags.py
COPY docker/entrypoint.sh /opt/entrypoint.sh
RUN chmod +x /opt/entrypoint.sh

EXPOSE 21 21100-21110 22

ENTRYPOINT ["/opt/entrypoint.sh"]
