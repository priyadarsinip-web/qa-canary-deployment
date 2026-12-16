#!/usr/bin/env bash
set -euo pipefail

NEW_VERSION="${1:-2.0.0}"
NEW_COLOR="${2:-green}"

echo "============================================"
echo "  Triggering Canary Release → v${NEW_VERSION}"
echo "============================================"
echo ""

# Update the image to trigger canary rollout
kubectl argo rollouts set image canary-demo \
  canary-demo=canary-demo:${NEW_VERSION} \
  -n canary-demo

# Patch the env vars for the new version
kubectl -n canary-demo patch rollout canary-demo --type='json' -p="[
  {\"op\":\"replace\",\"path\":\"/spec/template/spec/containers/0/env/0/value\",\"value\":\"${NEW_VERSION}\"},
  {\"op\":\"replace\",\"path\":\"/spec/template/spec/containers/0/env/1/value\",\"value\":\"${NEW_COLOR}\"}
]"

echo ""
echo "✅ Canary release triggered!"
echo ""
echo "Watch progress:"
echo "  kubectl argo rollouts get rollout canary-demo -n canary-demo --watch"
echo ""
echo "Promote when ready:"
echo "  kubectl argo rollouts promote canary-demo -n canary-demo"
echo ""
echo "Abort if issues found:"
echo "  kubectl argo rollouts abort canary-demo -n canary-demo"
