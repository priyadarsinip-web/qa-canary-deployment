#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
ENVIRONMENT="${1:-dev}"

echo "============================================"
echo "  Argo Rollouts Canary — Kustomize Deploy"
echo "  Environment: ${ENVIRONMENT}"
echo "============================================"
echo ""

OVERLAY_DIR="$PROJECT_ROOT/k8s/overlays/$ENVIRONMENT"
if [ ! -d "$OVERLAY_DIR" ]; then
  echo "❌ Unknown environment: $ENVIRONMENT"
  echo "   Available: dev, staging, production"
  exit 1
fi

# ---- Step 1: Install Argo Rollouts ----
echo "▶ Step 1: Installing Argo Rollouts..."
kubectl create namespace argo-rollouts --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argo-rollouts -f https://github.com/argoproj/argo-rollouts/releases/latest/download/install.yaml
echo "  ✅ Argo Rollouts installed"
echo ""

# ---- Step 2: Wait for controller ----
echo "▶ Step 2: Waiting for Argo Rollouts controller..."
kubectl -n argo-rollouts rollout status deployment/argo-rollouts --timeout=120s
echo "  ✅ Controller is ready"
echo ""

# ---- Step 3: Build demo app image ----
echo "▶ Step 3: Building demo app image..."
if command -v minikube &> /dev/null && minikube status &> /dev/null; then
  echo "  Detected minikube — building inside minikube docker daemon"
  eval $(minikube docker-env)
fi
docker build -t canary-demo:1.0.0 "$PROJECT_ROOT/app"
docker tag canary-demo:1.0.0 canary-demo:1.0.0-dev
docker tag canary-demo:1.0.0 canary-demo:1.0.0-rc
docker tag canary-demo:1.0.0 canary-demo:2.0.0
echo "  ✅ Images built"
echo ""

# ---- Step 4: Preview the kustomize output ----
echo "▶ Step 4: Previewing kustomize build..."
kubectl kustomize "$OVERLAY_DIR" | head -5
echo "  ..."
echo ""

# ---- Step 5: Apply with kustomize ----
echo "▶ Step 5: Applying kustomize overlay ($ENVIRONMENT)..."
kubectl apply -k "$OVERLAY_DIR"
echo "  ✅ Resources deployed"
echo ""

# ---- Step 6: Check rollout ----
NAMESPACE=$(kubectl kustomize "$OVERLAY_DIR" | grep 'namespace:' | head -1 | awk '{print $2}')
ROLLOUT_NAME=$(kubectl kustomize "$OVERLAY_DIR" | grep -A1 'kind: Rollout' | grep 'name:' | awk '{print $2}')

echo "▶ Step 6: Waiting for rollout..."
kubectl argo rollouts status "$ROLLOUT_NAME" -n "$NAMESPACE" --timeout 120s 2>/dev/null || \
  echo "  ⏳ Rollout progressing (check with: kubectl argo rollouts get rollout $ROLLOUT_NAME -n $NAMESPACE)"
echo ""

echo "============================================"
echo "  🎉 Deployed to ${ENVIRONMENT}!"
echo "============================================"
echo ""
echo "Useful commands:"
echo ""
echo "  kubectl argo rollouts get rollout $ROLLOUT_NAME -n $NAMESPACE --watch"
echo "  kubectl argo rollouts set image $ROLLOUT_NAME canary-demo=canary-demo:2.0.0 -n $NAMESPACE"
echo "  kubectl argo rollouts promote $ROLLOUT_NAME -n $NAMESPACE"
echo "  kubectl argo rollouts abort $ROLLOUT_NAME -n $NAMESPACE"
echo ""
