#!/usr/bin/env bash
# Provisions a private GCS bucket, least-privilege runtime service account, URL-safe Secret Manager tokens,
# and a single-instance Cloud Run service for blueshed/blank, and opens the signed-in browser page without
# printing ROOT_TOKEN. Called by `./gcp/deploy.sh`, Cloud Run Button (`app.json` hooks), or directly.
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

resolve_url() {
  local urls canonical
  urls="$(gcloud run services describe "$SERVICE" \
    --project="$PROJECT" \
    --region="$REGION" \
    --format="value(metadata.annotations.'run.googleapis.com/urls')" \
    --quiet 2>/dev/null || true)"
  canonical="$(printf '%s' "$urls" | sed -nE 's/.*"([^"]+\.'"$REGION"'\.run\.app)".*/\1/p')"
  if [ -n "$canonical" ]; then
    printf '%s' "$canonical"
    return
  fi
  gcloud run services describe "$SERVICE" \
    --project="$PROJECT" \
    --region="$REGION" \
    --format="value(status.url)" \
    --quiet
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
      --startup-probe="httpGet.path=/_ready,httpGet.port=8080,initialDelaySeconds=1,periodSeconds=5,timeoutSeconds=4,failureThreshold=12" \
      --liveness-probe="httpGet.path=/_ready,httpGet.port=8080,periodSeconds=15,timeoutSeconds=5,failureThreshold=3" \
      --quiet
    ;;

  open)
    url="${SERVICE_URL:-$(resolve_url)}"
    if [ -z "$url" ]; then
      echo "Could not resolve Cloud Run URL for ${SERVICE} in ${PROJECT}/${REGION}" >&2
      exit 1
    fi
    opener=""
    if [ "$(uname -s)" = "Darwin" ] && command -v open >/dev/null 2>&1; then
      opener="open"
    elif { [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; } && command -v xdg-open >/dev/null 2>&1; then
      opener="xdg-open"
    elif command -v wslview >/dev/null 2>&1; then
      opener="wslview"
    fi
    if [ -n "$opener" ]; then
      token="$(gcloud secrets versions access latest --secret="${SERVICE}-root-token" --project="$PROJECT" --quiet)"
      if [ -z "$token" ]; then
        echo "Could not read ${SERVICE}-root-token from Secret Manager in ${PROJECT}" >&2
        exit 1
      fi
      if [ "$opener" = "open" ]; then
        open "${url}/in/${token}"
      else
        "$opener" "${url}/in/${token}" >/dev/null 2>&1 &
      fi
      unset token
      echo "Opened ${url} in your browser (signed in as the first member)."
    else
      cat <<EOF
No local browser opener found (headless or Cloud Shell environment).
To sign in without printing the token into agent logs, run this on your own machine:
  open "${url}/in/\$(gcloud secrets versions access latest --secret=${SERVICE}-root-token --project=${PROJECT} --quiet)"
Or open Secret Manager in the Console:
  https://console.cloud.google.com/security/secret-manager/secret/${SERVICE}-root-token/versions?project=${PROJECT}
EOF
    fi
    ;;

  postcreate)
    url="${SERVICE_URL:-$(resolve_url 2>/dev/null || echo 'https://<your-service-url>')}"
    cat <<EOF

Blank is live on Google Cloud Run (data bucket: gs://${BUCKET}).

Production prints no sign-in link. To sign in as the first member:
- On your own machine, run:
    GOOGLE_CLOUD_PROJECT=${PROJECT} GOOGLE_CLOUD_REGION=${REGION} K_SERVICE=${SERVICE} ./gcp/setup.sh open
- Or open Secret Manager for "${SERVICE}-root-token":
    https://console.cloud.google.com/security/secret-manager/secret/${SERVICE}-root-token/versions?project=${PROJECT}
  and go to:
    ${url}/in/<ROOT_TOKEN>

The page then shows the command that gives Claude its MCP door.
EOF
    ;;

  *)
    echo "Usage: $0 precreate|postcreate|open" >&2
    exit 1
    ;;
esac
