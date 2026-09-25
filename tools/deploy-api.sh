#!/usr/bin/env bash
# Build the API image on Cloud Build and deploy it to Cloud Run in DCWash.
#
#   ./tools/deploy-api.sh
#
# Safe to run again: it creates only what is missing — the image repository,
# the service's own account and that account's two permissions — then builds
# and deploys a new revision. See DECISIONS.md D144.

set -euo pipefail
cd "$(dirname "$0")/.."

# This repo's own gcloud configuration, so a deploy can never land in whatever
# project the default configuration happens to point at.
export CLOUDSDK_ACTIVE_CONFIG_NAME="${CLOUDSDK_ACTIVE_CONFIG_NAME:-dcw}"

PROJECT=dcwash-4013f
REGION=asia-south1
INSTANCE="$PROJECT:$REGION:dcw-db"
SERVICE=dcw-api
REPO=dcw
ACCOUNT="dcw-api@$PROJECT.iam.gserviceaccount.com"
# Firebase's default bucket, where job photographs are kept.
PHOTO_BUCKET="$PROJECT.firebasestorage.app"

# The commit, marked dirty when infra/api has anything uncommitted — new files
# included, which `git diff` would not see — so a running revision can always
# be traced back to the code that built it.
TAG="$(git rev-parse --short HEAD)"
[[ -z "$(git status --porcelain -- infra/api)" ]] || TAG="$TAG-dirty"
IMAGE="$REGION-docker.pkg.dev/$PROJECT/$REPO/api:$TAG"

step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }

step "Image repository"
gcloud artifacts repositories describe "$REPO" --location="$REGION" >/dev/null 2>&1 ||
  gcloud artifacts repositories create "$REPO" --repository-format=docker \
    --location="$REGION" --description="Daddy Car Wash container images"

# Its own account rather than the project's default one, which can do nearly
# anything in the project. This one can reach the database, read one secret,
# and create — not read, replace or delete — objects in the photo bucket.
step "Service account"
gcloud iam service-accounts describe "$ACCOUNT" >/dev/null 2>&1 ||
  gcloud iam service-accounts create dcw-api --display-name="Daddy Car Wash API"
gcloud projects add-iam-policy-binding "$PROJECT" --condition=None \
  --member="serviceAccount:$ACCOUNT" --role=roles/cloudsql.client >/dev/null
gcloud secrets add-iam-policy-binding dcw-db-authenticator-password \
  --member="serviceAccount:$ACCOUNT" --role=roles/secretmanager.secretAccessor >/dev/null
gcloud storage buckets add-iam-policy-binding "gs://$PHOTO_BUCKET" \
  --member="serviceAccount:$ACCOUNT" --role=roles/storage.objectCreator >/dev/null
echo "$ACCOUNT: cloudsql.client, dcw-db-authenticator-password, create in gs://$PHOTO_BUCKET"

step "Building $IMAGE"
gcloud builds submit infra/api --tag="$IMAGE"

# Public, like any API an app calls: who may do what is decided per request
# by the gateway and then by row-level security, not by who may reach the URL.
# At most four instances of five connections each, well inside what the
# database allows, so a traffic spike queues here rather than there.
step "Deploying $SERVICE"
gcloud run deploy "$SERVICE" \
  --image="$IMAGE" \
  --region="$REGION" \
  --service-account="$ACCOUNT" \
  --add-cloudsql-instances="$INSTANCE" \
  --set-env-vars="PGRST_DB_URI=postgres://authenticator@/postgres?host=/cloudsql/$INSTANCE,DCW_FIREBASE_PROJECT_ID=$PROJECT,DCW_PHOTO_BUCKET=$PHOTO_BUCKET" \
  --set-secrets="PGPASSWORD=dcw-db-authenticator-password:latest" \
  --allow-unauthenticated \
  --min-instances=0 --max-instances=4 \
  --cpu=1 --memory=512Mi --concurrency=80 --timeout=60 --port=8080

# The stable address, derived from the project number, rather than the older
# hashed one that `status.url` still reports. It is what .env.staging holds.
NUMBER="$(gcloud projects describe "$PROJECT" --format='value(projectNumber)')"
URL="https://$SERVICE-$NUMBER.$REGION.run.app"
step "Checking $URL"
curl -fsS --retry 5 --retry-delay 2 --retry-all-errors "$URL/health"
printf '\nThe apps reach it as DCW_SUPABASE_URL=%s\n' "$URL"
