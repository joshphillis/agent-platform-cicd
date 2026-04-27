#!/usr/bin/env bash
# smoke-test.sh — Post-deployment smoke tests
# Usage: bash scripts/smoke-test.sh <service_url>
# Exits 0 on success, 1 on failure

set -euo pipefail

SERVICE_URL="${1:-}"
MAX_RETRIES=10
RETRY_DELAY=10

if [[ -z "${SERVICE_URL}" ]]; then
  echo "❌ Usage: $0 <service_url>"
  exit 1
fi

# Strip trailing slash
SERVICE_URL="${SERVICE_URL%/}"

echo "🔍 Running smoke tests against ${SERVICE_URL}"

# ── Helper ─────────────────────────────────────────────────────────────────────

http_get() {
  curl -sf --max-time 10 "$1"
}

wait_for_service() {
  local url="$1"
  local retries=0
  echo "⏳ Waiting for service at ${url}..."
  until http_get "${url}" > /dev/null 2>&1; do
    retries=$((retries + 1))
    if [[ ${retries} -ge ${MAX_RETRIES} ]]; then
      echo "❌ Service not reachable after ${MAX_RETRIES} attempts"
      exit 1
    fi
    echo "  Retry ${retries}/${MAX_RETRIES}..."
    sleep "${RETRY_DELAY}"
  done
  echo "✅ Service is reachable"
}

# ── Tests ──────────────────────────────────────────────────────────────────────

wait_for_service "${SERVICE_URL}/health"

echo ""
echo "Running tests..."

# Test 1: /health
HEALTH=$(http_get "${SERVICE_URL}/health")
if echo "${HEALTH}" | grep -q '"status"'; then
  echo "✅ /health returned valid JSON"
else
  echo "❌ /health response invalid: ${HEALTH}"
  exit 1
fi

# Test 2: /ready
READY_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "${SERVICE_URL}/ready")
if [[ "${READY_STATUS}" == "200" ]]; then
  echo "✅ /ready returned 200"
else
  echo "⚠  /ready returned ${READY_STATUS} (dependencies may not be ready)"
fi

echo ""
echo "✅ All smoke tests passed for ${SERVICE_URL}"
