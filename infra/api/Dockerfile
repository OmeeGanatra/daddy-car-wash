# The API: PostgREST behind the gateway in main.ts. One container, on Cloud
# Run in production and on this Mac for trying it. See DECISIONS.md D144.

# The gateway, compiled to a single binary so the image needs no Deno runtime
# and fetches nothing when it starts.
FROM denoland/deno:2.9.7 AS gateway
WORKDIR /src
COPY deno.json deno.lock ./
COPY accounts.ts auth.ts google.ts main.ts multipart.ts photos.ts push.ts push_sender.ts ./
# The network it may reach, and nothing else: its own two ports, Google's
# signing keys, the metadata server for the service account's token, Cloud
# Storage for job photographs, and FCM for push.
RUN deno compile --frozen \
      --allow-net=0.0.0.0,127.0.0.1,www.googleapis.com,metadata.google.internal,storage.googleapis.com,fcm.googleapis.com,identitytoolkit.googleapis.com \
      --allow-env \
      --allow-run=/usr/local/bin/postgrest \
      --output /out/api main.ts

# The official PostgREST. On x86 — what Cloud Run runs — it is one static
# binary; on ARM it is linked against Ubuntu 24.04's libraries, which is why
# the final stage is that Ubuntu rather than something smaller.
FROM postgrest/postgrest:v12.2.3 AS postgrest

FROM ubuntu:24.04
RUN apt-get update \
 && apt-get install -y --no-install-recommends libpq5 libgmp10 ca-certificates \
 && rm -rf /var/lib/apt/lists/*
COPY --from=postgrest /bin/postgrest /usr/local/bin/postgrest
COPY --from=gateway /out/api /usr/local/bin/api

# PostgREST's settings that are the same everywhere. The connection string, the
# password and the Firebase project are per deployment, and the JWT secret is
# made fresh by the gateway every time it starts.
ENV PGRST_DB_SCHEMAS=public \
    PGRST_DB_ANON_ROLE=anon \
    PGRST_DB_EXTRA_SEARCH_PATH=public,extensions \
    PGRST_DB_MAX_ROWS=1000 \
    PGRST_DB_POOL=5 \
    PGRST_OPENAPI_MODE=disabled \
    PGRST_LOG_LEVEL=warn

USER ubuntu
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/api"]
