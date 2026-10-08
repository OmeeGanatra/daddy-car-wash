#!/usr/bin/env bash
# Put the ops console online at https://dcwash-4013f.web.app (D160).
#
#   ./tools/deploy-ops.sh
#
# Builds web/ops on Cloud Build into a container, runs it on Cloud Run as
# dcw-ops, and points Firebase Hosting's default DCWash site at it. That
# domain is already authorized for Firebase sign-in, so phone and email
# sign-in work there with no change to Firebase settings. Safe to run again.

set -euo pipefail
cd "$(dirname "$0")/.."
export CLOUDSDK_ACTIVE_CONFIG_NAME="${CLOUDSDK_ACTIVE_CONFIG_NAME:-dcw}"

PROJECT=dcwash-4013f
REGION=asia-south1
SERVICE=dcw-ops
ACCOUNT="dcw-ops@$PROJECT.iam.gserviceaccount.com"
KEY_SECRET=dcw-ops-actions-key
TAG="$(git rev-parse --short HEAD)"
[[ -z "$(git status --porcelain -- web/ops)" ]] || TAG="$TAG-dirty"
IMAGE="$REGION-docker.pkg.dev/$PROJECT/dcw/ops:$TAG"

step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }
fail() { printf '\n\033[31m%s\033[0m\n' "$1" >&2; exit 1; }

[[ -f web/ops/.env.production.local ]] ||
  fail "No web/ops/.env.production.local — it holds the live API and Firebase web settings."

# Its own account, which can do nothing in Google Cloud but read its one
# secret: everything the console touches goes through the API as the admin.
step "Service account and secret"
gcloud iam service-accounts describe "$ACCOUNT" >/dev/null 2>&1 ||
  gcloud iam service-accounts create dcw-ops --display-name="WASHIT ops console"
if ! gcloud secrets describe "$KEY_SECRET" >/dev/null 2>&1; then
  # Server actions encrypt what they close over with this; every instance needs
  # the same key or an action begun on one fails on another.
  openssl rand -base64 32 | tr -d '\n' |
    gcloud secrets create "$KEY_SECRET" --replication-policy=automatic --data-file=- >/dev/null
fi
gcloud secrets add-iam-policy-binding "$KEY_SECRET" \
  --member="serviceAccount:$ACCOUNT" --role=roles/secretmanager.secretAccessor >/dev/null

# The build context: the console without dependencies or build output, and the
# live settings as .env.production — public values, which the browser bundle
# carries anyway — since the .env*.local the Mac uses are kept out of uploads.
step "Building $IMAGE"
CONTEXT="$(mktemp -d)"
trap 'rm -rf "$CONTEXT"' EXIT
rsync -a --exclude node_modules --exclude .next --exclude 'hosting' \
  --exclude '.env*' --exclude 'tsconfig.tsbuildinfo' web/ops/ "$CONTEXT/"
cp web/ops/.env.production.local "$CONTEXT/.env.production"
printf 'node_modules\n.next\n' > "$CONTEXT/.gcloudignore"
gcloud builds submit "$CONTEXT" --tag="$IMAGE"

step "Deploying $SERVICE"
gcloud run deploy "$SERVICE" \
  --image="$IMAGE" \
  --region="$REGION" \
  --service-account="$ACCOUNT" \
  --set-secrets="NEXT_SERVER_ACTIONS_ENCRYPTION_KEY=$KEY_SECRET:latest" \
  --allow-unauthenticated \
  --min-instances=0 --max-instances=2 \
  --cpu=1 --memory=512Mi --port=8080

step "Pointing https://$PROJECT.web.app at it"
(cd web/ops/hosting && firebase --account dailycarwashcomp@gmail.com deploy \
  --only hosting --project "$PROJECT" --non-interactive)

curl -fsS -o /dev/null --retry 5 --retry-delay 3 --retry-all-errors "https://$PROJECT.web.app/login"
printf '\nThe console is at https://%s.web.app\n' "$PROJECT"
