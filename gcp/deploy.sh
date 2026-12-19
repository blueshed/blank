#!/usr/bin/env bash
# End-to-end Google Cloud Run deployment for blueshed/blank.
# Creates or reuses a GCP project, links billing, enables APIs, builds gcp/Dockerfile remotely via Cloud Build,
# provisions a private GCS bucket + least-privilege service account + Secret Manager tokens via gcp/setup.sh,
# deploys Cloud Run, and opens the signed-in browser page without printing ROOT_TOKEN.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

PROJECT="${GOOGLE_CLOUD_PROJECT:-}"
REGION="${GOOGLE_CLOUD_REGION:-europe-west2}"
SERVICE="${K_SERVICE:-blank}"
REPO="${ARTIFACT_REPO:-cloud-run-source-deploy}"
BILLING_ACCOUNT="${GOOGLE_CLOUD_BILLING_ACCOUNT:-}"
CREATE_PROJECT=0
OPEN_BROWSER=1

usage() {
  cat <<'EOF'
Usage: ./gcp/deploy.sh --project <PROJECT_ID> [options]

Options:
  --project <ID>             GCP project ID (or set GOOGLE_CLOUD_PROJECT)
  --create-project           Create the project and link billing if it does not exist
  --billing-account <ID>     Billing account ID to link (auto-selected if you have one open account)
  --region <REGION>          Cloud Run & GCS region (default: europe-west2)
  --service <NAME>           Cloud Run service name (default: blank)
  --repo <NAME>              Artifact Registry Docker repo (default: cloud-run-source-deploy)
  --no-open                  Do not open the signed-in blank page in your browser afterwards
  -h, --help                 Show this help

Examples:
  ./gcp/deploy.sh --project my-blank-2026 --create-project --region europe-west2
  ./gcp/deploy.sh --project my-blank-2026 --region europe-west2
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --project) PROJECT="${2:?--project requires a value}"; shift 2 ;;
    --region) REGION="${2:?--region requires a value}"; shift 2 ;;
    --service) SERVICE="${2:?--service requires a value}"; shift 2 ;;
    --repo) REPO="${2:?--repo requires a value}"; shift 2 ;;
    --billing-account) BILLING_ACCOUNT="${2:?--billing-account requires a value}"; shift 2 ;;
    --create-project) CREATE_PROJECT=1; shift ;;
    --no-open) OPEN_BROWSER=0; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage >&2; exit 1 ;;
  esac
done

if [ -z "$PROJECT" ]; then
  echo "Error: --project (or GOOGLE_CLOUD_PROJECT) is required." >&2
  usage >&2
  exit 1
fi

if ! command -v gcloud >/dev/null 2>&1; then
  echo "Error: gcloud CLI is not installed. See https://cloud.google.com/sdk/docs/install" >&2
  exit 1
fi

if ! gcloud projects describe "$PROJECT" --quiet >/dev/null 2>&1; then
  if [ "$CREATE_PROJECT" -ne 1 ]; then
    echo "Project '${PROJECT}' does not exist (or is not accessible). Pass --create-project to create it." >&2
    exit 1
  fi

  if [ -z "$BILLING_ACCOUNT" ]; then
    open_accounts="$(gcloud billing accounts list --filter="open=true" --format="value(name)" --quiet)"
    count="$(printf '%s\n' "$open_accounts" | awk 'NF { n++ } END { print n + 0 }')"
    if [ "$count" -eq 0 ]; then
      echo "No open Google Cloud billing account found. Enable billing at https://console.cloud.google.com/billing and retry." >&2
      exit 1
    elif [ "$count" -gt 1 ]; then
      echo "Multiple open billing accounts found; re-run with --billing-account <ID>:" >&2
      gcloud billing accounts list --filter="open=true" --format="table(name,displayName)" --quiet >&2
      exit 1
    fi
    BILLING_ACCOUNT="${open_accounts#billingAccounts/}"
  else
    BILLING_ACCOUNT="${BILLING_ACCOUNT#billingAccounts/}"
  fi

  echo "Creating project ${PROJECT}..."
  gcloud projects create "$PROJECT" --name="CatBoat ${SERVICE}" --quiet
fi

billing_enabled="$(gcloud billing projects describe "$PROJECT" --format="value(billingEnabled)" --quiet 2>/dev/null || true)"
if [ "$billing_enabled" != "True" ] && [ "$billing_enabled" != "true" ]; then
  if [ -z "$BILLING_ACCOUNT" ]; then
    open_accounts="$(gcloud billing accounts list --filter="open=true" --format="value(name)" --quiet)"
    count="$(printf '%s\n' "$open_accounts" | awk 'NF { n++ } END { print n + 0 }')"
    if [ "$count" -eq 1 ]; then
      BILLING_ACCOUNT="${open_accounts#billingAccounts/}"
    else
      echo "Billing is not enabled on ${PROJECT}. Re-run with --billing-account <ID>." >&2
      exit 1
    fi
  else
    BILLING_ACCOUNT="${BILLING_ACCOUNT#billingAccounts/}"
  fi
  echo "Linking billing account ${BILLING_ACCOUNT} to ${PROJECT}..."
  gcloud billing projects link "$PROJECT" --billing-account="$BILLING_ACCOUNT" --quiet
fi

echo "Enabling Cloud Run, Cloud Build, Artifact Registry, Storage, Secret Manager, and IAM APIs..."
gcloud services enable \
  run.googleapis.com \
  cloudbuild.googleapis.com \
  artifactregistry.googleapis.com \
  storage.googleapis.com \
  secretmanager.googleapis.com \
  iam.googleapis.com \
  --project="$PROJECT" \
  --quiet

if ! gcloud artifacts repositories describe "$REPO" --project="$PROJECT" --location="$REGION" --quiet >/dev/null 2>&1; then
  echo "Creating Artifact Registry Docker repository ${REPO} in ${REGION}..."
  gcloud artifacts repositories create "$REPO" \
    --project="$PROJECT" \
    --location="$REGION" \
    --repository-format=docker \
    --quiet
fi

tag="$(git -C "$ROOT_DIR" rev-parse --short HEAD 2>/dev/null || date -u +%Y%m%d%H%M%S)"
IMAGE_URL="${REGION}-docker.pkg.dev/${PROJECT}/${REPO}/${SERVICE}:${tag}"

tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/blank-cloudbuild.XXXXXX")"
trap 'rm -rf "$tmp_dir"' EXIT
tmp_cfg="${tmp_dir}/cloudbuild.yaml"
cat >"$tmp_cfg" <<EOF
steps:
  - name: gcr.io/cloud-builders/docker
    args: ["build", "-f", "gcp/Dockerfile", "-t", "${IMAGE_URL}", "."]
images:
  - "${IMAGE_URL}"
EOF

echo "Building ${IMAGE_URL} via Cloud Build..."
gcloud builds submit "$ROOT_DIR" \
  --project="$PROJECT" \
  --region="$REGION" \
  --config="$tmp_cfg" \
  --quiet

GOOGLE_CLOUD_PROJECT="$PROJECT" \
GOOGLE_CLOUD_REGION="$REGION" \
K_SERVICE="$SERVICE" \
IMAGE_URL="$IMAGE_URL" \
  "${SCRIPT_DIR}/setup.sh" precreate

if [ "$OPEN_BROWSER" -eq 1 ]; then
  GOOGLE_CLOUD_PROJECT="$PROJECT" \
  GOOGLE_CLOUD_REGION="$REGION" \
  K_SERVICE="$SERVICE" \
    "${SCRIPT_DIR}/setup.sh" open
else
  url="$(gcloud run services describe "$SERVICE" --project="$PROJECT" --region="$REGION" --format="value(status.url)" --quiet)"
  GOOGLE_CLOUD_PROJECT="$PROJECT" \
  GOOGLE_CLOUD_REGION="$REGION" \
  K_SERVICE="$SERVICE" \
  SERVICE_URL="$url" \
    "${SCRIPT_DIR}/setup.sh" postcreate
fi
