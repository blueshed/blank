#!/usr/bin/env bash
# Provisions a private GCS bucket, least-privilege runtime service account, URL-safe Secret Manager tokens,
# and a single-instance Cloud Run service for blueshed/blank. Called by Cloud Run Button (`app.json` hooks)
# or directly via `GOOGLE_CLOUD_PROJECT=... GOOGLE_CLOUD_REGION=... IMAGE_URL=... ./gcp/setup.sh precreate`.
set -euo pipefail

MODE="${1:-}"
PROJECT="${GOOGLE_CLOUD_PROJECT:-}"
REGION="${GOOGLE_CLOUD_REGION:-}"
SERVICE="${K_SERVICE:-blank}"

if [ -z "$PROJECT" ] || [ -z "$REGION" ]; then
  echo "GOOGLE_CLOUD_PROJECT and GOOGLE_CLOUD_REGION must be set" >&2
  exit 1
fi

raw_bucket="$(printf '%s-%s-data' "$PROJECT" "$SERVICE" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9-]+/-/g; s/^-//; s/-$//')"
BUCKET="${GCS_BUCKET:-${raw_bucket:0:63}}"
BUCKET="${BUCKET%-}"

raw_sa="$(printf '%s-run' "$SERVICE" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9-]+/-/g; s/^-//; s/-$//')"
SA_ID="${raw_sa:0:30}"
SA_ID="${SA_ID%-}"
if [ "${#SA_ID}" -lt 6 ]; then
  SA_ID="catboat-${SA_ID}"
fi
SA_EMAIL="${SA_ID}@${PROJECT}.iam.gserviceaccount.com"

retry() {
  local n=0
  until "$@"; do
    n=$((n + 1))
    if [ "$n" -ge 5 ]; then
      return 1
    fi
    sleep 3
  done
}

ensure_secret() {
  local secret_name="$1"
  if ! gcloud secrets describe "$secret_name" --project="$PROJECT" --quiet >/dev/null 2>&1; then
    openssl rand -hex 24 | tr -d '\n' | gcloud secrets create "$secret_name" \
      --project="$PROJECT" \
      --replication-policy="automatic" \
      --data-file=- \
      --quiet >/dev/null
  fi
  retry gcloud secrets add-iam-policy-binding "$secret_name" \
    --project="$PROJECT" \
    --member="serviceAccount:${SA_EMAIL}" \
    --role="roles/secretmanager.secretAccessor" \
    --quiet >/dev/null
}

case "$MODE" in
  precreate)
    if [ -z "${IMAGE_URL:-}" ]; then
      echo "IMAGE_URL must be set for precreate" >&2
      exit 1
    fi

    echo "Enabling Cloud Storage, Secret Manager, and IAM APIs on ${PROJECT}..."
    gcloud services enable storage.googleapis.com secretmanager.googleapis.com iam.googleapis.com \
      --project="$PROJECT" --quiet

    if ! gcloud storage buckets describe "gs://${BUCKET}" --project="$PROJECT" --format="value(name)" --quiet >/dev/null 2>&1; then
      echo "Creating private GCS bucket gs://${BUCKET} in ${REGION}..."
      gcloud storage buckets create "gs://${BUCKET}" \
        --project="$PROJECT" \
        --location="$REGION" \
        --uniform-bucket-level-access \
        --public-access-prevention \
        --quiet
    fi

    created_sa=0
    if ! gcloud iam service-accounts describe "$SA_EMAIL" --project="$PROJECT" --quiet >/dev/null 2>&1; then
      echo "Creating dedicated service account ${SA_EMAIL}..."
      gcloud iam service-accounts create "$SA_ID" \
        --project="$PROJECT" \
        --display-name="CatBoat ${SERVICE} Cloud Run runtime" \
        --quiet
      created_sa=1
    fi
    if [ "$created_sa" -eq 1 ]; then
      for _ in 1 2 3 4 5 6; do
        gcloud iam service-accounts describe "$SA_EMAIL" --project="$PROJECT" --quiet >/dev/null 2>&1 && break
        sleep 2
      done
    fi

    echo "Granting roles/storage.objectUser on gs://${BUCKET} to ${SA_EMAIL}..."
    retry gcloud storage buckets add-iam-policy-binding "gs://${BUCKET}" \
      --project="$PROJECT" \
      --member="serviceAccount:${SA_EMAIL}" \
      --role="roles/storage.objectUser" \
      --quiet >/dev/null

    echo "Ensuring URL-safe tokens in Secret Manager..."
    ensure_secret "${SERVICE}-root-token"
    ensure_secret "${SERVICE}-writer-token"
    ensure_secret "${SERVICE}-link-key"

    echo "Deploying ${SERVICE} to Cloud Run (${REGION}) with --max-instances=1 and /_ready probes..."
    retry gcloud run deploy "$SERVICE" \
      --project="$PROJECT" \
      --region="$REGION" \
      --image="$IMAGE_URL" \
      --service-account="$SA_EMAIL" \
      --allow-unauthenticated \
      --max-instances=1 \
      --memory=512Mi \
      --cpu=1 \
      --port=8080 \
      --no-use-http2 \
      --set-env-vars="NODE_ENV=production,GCS_BUCKET=${BUCKET}" \
      --set-secrets="ROOT_TOKEN=${SERVICE}-root-token:latest,WRITER_TOKEN=${SERVICE}-writer-token:latest,LINK_KEY=${SERVICE}-link-key:latest" \
      --startup-probe="httpGet.path=/_ready,httpGet.port=8080,initialDelaySeconds=1,periodSeconds=2,timeoutSeconds=5,failureThreshold=30" \
      --liveness-probe="httpGet.path=/_ready,httpGet.port=8080,periodSeconds=15,timeoutSeconds=5,failureThreshold=3" \
      --quiet
    ;;

  postcreate)
    cat <<EOF

Blank is live on Google Cloud Run (data bucket: gs://${BUCKET}).

Production prints no sign-in link. To sign in as the first member:
1. Copy the latest value of "${SERVICE}-root-token" from Secret Manager:
   https://console.cloud.google.com/security/secret-manager/secret/${SERVICE}-root-token/versions?project=${PROJECT}
   (or run: gcloud secrets versions access latest --secret=${SERVICE}-root-token --project=${PROJECT})
2. Open:
   ${SERVICE_URL:-https://<your-service-url>}/in/<ROOT_TOKEN>

The page then shows the command that gives Claude its MCP door.
EOF
    ;;

  *)
    echo "Usage: $0 precreate|postcreate" >&2
    exit 1
    ;;
esac
