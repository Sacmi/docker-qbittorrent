# syntax=docker/dockerfile:1

FROM ghcr.io/linuxserver/unrar:latest AS unrar

FROM ghcr.io/linuxserver/baseimage-alpine:3.24

# set version label
ARG BUILD_DATE
ARG VERSION
ARG QBITTORRENT_VERSION
ARG QBT_CLI_VERSION
LABEL build_version="Linuxserver.io version:- ${VERSION} Build-date:- ${BUILD_DATE}"
LABEL maintainer="thespad"

# environment settings
ENV HOME="/config" \
XDG_CONFIG_HOME="/config" \
XDG_DATA_HOME="/config"

# install runtime packages and qbitorrent-cli
RUN \
  echo "**** install packages ****" && \
  apk add --no-cache \
    grep \
    icu-libs \
    p7zip \
    python3 && \
  echo "**** install qbittorrent ****" && \
  if [ -z ${QBITTORRENT_VERSION+x} ]; then \
    RELEASE=latest; \
  else \
    RELEASE="tags/release-${QBITTORRENT_VERSION}"; \
  fi && \
  curl -fsSL "https://api.github.com/repos/c0re100/qBittorrent-Enhanced-Edition/releases/${RELEASE}" -o /tmp/release.json && \
  ASSET="qbittorrent-enhanced-nox_x86_64-linux-musl_static.zip" && \
  jq -e --arg name "${ASSET}" '.assets[] | select(.name == $name)' /tmp/release.json > /tmp/asset.json && \
  SHA256=$(jq -er '.digest | capture("^sha256:(?<hash>[a-f0-9]{64})$").hash' /tmp/asset.json) && \
  curl -fsSL "$(jq -r '.browser_download_url' /tmp/asset.json)" -o /tmp/qbittorrent.zip && \
  echo "${SHA256}  /tmp/qbittorrent.zip" | sha256sum -c - && \
  7z e /tmp/qbittorrent.zip -o/app qbittorrent-nox && \
  chmod +x /app/qbittorrent-nox && \
  echo "***** install qbitorrent-cli ****" && \
  mkdir /qbt && \
  if [ -z ${QBT_CLI_VERSION+x} ]; then \
    QBT_CLI_VERSION=$(curl -sL "https://api.github.com/repos/fedarovich/qbittorrent-cli/releases/latest" \
    | jq -r '. | .tag_name'); \
  fi && \
  curl -o \
    /tmp/qbt.tar.gz -L \
    "https://github.com/fedarovich/qbittorrent-cli/releases/download/${QBT_CLI_VERSION}/qbt-linux-alpine-x64-net6-${QBT_CLI_VERSION#v}.tar.gz" && \
  tar xf \
    /tmp/qbt.tar.gz -C \
    /qbt && \
  printf "Linuxserver.io version: ${VERSION}\nBuild-date: ${BUILD_DATE}" > /build_version && \
  echo "**** cleanup ****" && \
  rm -rf \
    /root/.cache \
    /tmp/*

# add local files
COPY root/ /

# add unrar
COPY --from=unrar /usr/bin/unrar-alpine /usr/bin/unrar

# ports and volumes
EXPOSE 8080 6881 6881/udp

VOLUME /config
