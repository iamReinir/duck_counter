FROM python:3.9-slim
ARG S6_OVERLAY_VERSION=3.2.1.0
ARG BASE_DIR=/home/reinir/repos/duck_counter

# dependencies installation
RUN apt-get update && apt-get install -y --no-install-recommends cron ffmpeg sqlite3 xz-utils

# s6-overlay
ADD https://github.com/just-containers/s6-overlay/releases/download/v${S6_OVERLAY_VERSION}/s6-overlay-noarch.tar.xz /tmp
RUN tar -C / -Jxpf /tmp/s6-overlay-noarch.tar.xz
ADD https://github.com/just-containers/s6-overlay/releases/download/v${S6_OVERLAY_VERSION}/s6-overlay-x86_64.tar.xz /tmp
RUN tar -C / -Jxpf /tmp/s6-overlay-x86_64.tar.xz

# install python deps
COPY requirements.txt /requirements.txt
RUN pip install --upgrade pip
RUN pip install --no-cache-dir -r /requirements.txt

# Clear cache
RUN apt-get clean
RUN rm -rf /var/lib/apt/lists/*

# web_server
EXPOSE 8000

# init
RUN mkdir -p /etc/cont-init.d
# COPY cont-init.d/ /etc/cont-init.d/
RUN chmod -R 755 /etc/cont-init.d

# services
RUN mkdir -p /etc/services.d
# COPY services.d/ /etc/services.d/
RUN chmod -R 755 /etc/services.d

# code
RUN mkdir -p /public
RUN mkdir -p /code
COPY public /public
# COPY code /code
RUN mkdir -p /etc/crontabs
# COPY crontab /etc/crontabs/root

# Start PID 1
ENTRYPOINT ["/init"]
