# Using official Elixir image with Phoenix support
FROM elixir:1.15-alpine AS builder

# Install build dependencies
RUN apk add --no-cache build-base nodejs npm git

# Prepare build directory
WORKDIR /app

# Install hex and rebar
RUN mix local.hex --force && \
    mix local.rebar --force

# Set build environment
ENV MIX_ENV=prod

# Install mix dependencies
COPY mix.exs mix.lock ./
RUN mix deps.get --only $MIX_ENV
RUN mkdir config

# Copy compile-time config files
COPY config/config.exs config/${MIX_ENV}.exs config/
RUN mix deps.compile

COPY priv priv
COPY lib lib
COPY assets assets

# Copy the SQLite database
COPY lisan_arab_merged.sqlite ./

# Copy admin users config
COPY config/admin_users.yml config/

# Compile assets
RUN mix assets.deploy

# Compile the release
RUN mix compile

# Changes to config/runtime.exs don't require recompiling the code
COPY config/runtime.exs config/

COPY rel rel
RUN mix release

# Start a new build stage for the runtime
FROM alpine:3.18 AS runtime

RUN apk add --no-cache openssl ncurses-libs libstdc++ libgcc sqlite

WORKDIR /app

# Create user for running the app
RUN addgroup -g 1000 -S elixir && \
    adduser -u 1000 -S elixir -G elixir

# Copy the release from builder
COPY --from=builder --chown=elixir:elixir /app/_build/prod/rel/elixir_phoenix_simple ./

# Create writable directory for database
RUN mkdir -p /app/data && chown -R elixir:elixir /app/data

# Copy the SQLite database to both locations (for initialization)
COPY --from=builder --chown=elixir:elixir /app/lisan_arab_merged.sqlite ./
COPY --from=builder --chown=elixir:elixir /app/lisan_arab_merged.sqlite /app/data/

# Copy admin config
COPY --from=builder --chown=elixir:elixir /app/config/admin_users.yml ./config/

USER elixir

# Set runtime ENV
ENV MIX_ENV=prod
ENV PHX_SERVER=true
ENV DATABASE_PATH=/app/data/lisan_arab_merged.sqlite

EXPOSE 8080

CMD ["/app/bin/startup.sh"]