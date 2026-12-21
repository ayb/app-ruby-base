# syntax=docker/dockerfile:1
###############################################################################
# Stage 1: ruby-base — Official Debian slim Ruby image + pinned Bundler
###############################################################################
ARG RUBY_VERSION=3.3.14
FROM docker.io/library/ruby:${RUBY_VERSION}-slim AS ruby-base

ARG RUBY_VERSION
ARG BUNDLER_VERSION=4.0.3

LABEL org.opencontainers.image.source="https://github.com/ayb/app-ruby-base"
LABEL org.opencontainers.image.description="Debian slim base image with Ruby ${RUBY_VERSION} and Bundler ${BUNDLER_VERSION} for Rails apps"

ENV LANG=C.UTF-8 \
    BUNDLER_VERSION=${BUNDLER_VERSION}

# Keep downloaded apt packages in BuildKit cache mounts instead of deleting them
RUN rm -f /etc/apt/apt.conf.d/docker-clean && \
    echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' > /etc/apt/apt.conf.d/keep-cache

# Install pinned Bundler version shared by both builder and runtime stages
RUN gem install bundler -v "${BUNDLER_VERSION}" --no-document

###############################################################################
# Stage 2: builder — compilers, -dev headers, and build tools for native gems
###############################################################################
FROM ruby-base AS builder

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update -qq && \
    apt-get install -y --no-install-recommends \
      build-essential \
      ca-certificates \
      curl \
      git \
      libffi-dev \
      libpq-dev \
      libxml2-dev \
      libxslt1-dev \
      libyaml-dev \
      pkg-config \
      shared-mime-info \
      tzdata

###############################################################################
# Stage 3: runtime — lean production runtime (no compilers, no -dev headers)
###############################################################################
FROM ruby-base AS runtime

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update -qq && \
    apt-get install -y --no-install-recommends \
      bash \
      ca-certificates \
      curl \
      file \
      imagemagick \
      libcurl4 \
      libjemalloc2 \
      libpq5 \
      libvips \
      postgresql-client \
      shared-mime-info \
      tzdata && \
    ln -sf /usr/lib/*-linux-gnu/libjemalloc.so.2 /usr/local/lib/libjemalloc.so.2 && \
    ln -sf /usr/lib/*-linux-gnu/libjemalloc.so.2 /usr/local/lib/libjemalloc.so

# Enable YJIT and jemalloc by default for production Ruby processes
# (apps can override RUBY_YJIT_ENABLE, LD_PRELOAD, or MALLOC_CONF as needed)
ENV RUBY_YJIT_ENABLE=1 \
    LD_PRELOAD="/usr/local/lib/libjemalloc.so.2"
