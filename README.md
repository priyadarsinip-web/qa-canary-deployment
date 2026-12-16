# 🐤 Kubernetes Canary Deployment with Argo Rollouts + Kustomize

A complete canary deployment example on Kubernetes using [Argo Rollouts](https://argoproj.github.io/argo-rollouts/) and [Kustomize](https://kustomize.io/) for environment management.

## Project Structure

```
canary-example/
├── app/
│   ├── Dockerfile                          # Demo app container image
│   └── server.js                           # Node.js HTTP server
├── k8s/
│   ├── base/                               # Shared base resources
│   │   ├── kustomization.yaml
│   │   ├── namespace.yaml
│   │   ├── rollout.yaml                    # Argo Rollout (canary strategy)
│   │   ├── service-stable.yaml
│   │   ├── service-canary.yaml
│   │   └── ingress.yaml
│   └── overlays/                           # Per-environment overrides
│       ├── dev/
│       │   └── kustomization.yaml          # 2 replicas, dev image tag
│       ├── staging/
│       │   └── kustomization.yaml          # 3 replicas, rc image tag
│       └── production/
│           └── kustomization.yaml          # 5 replicas, higher resources
├── scripts/
│   ├── deploy.sh                           # Automated deploy (takes env arg)
│   └── trigger-canary.sh                   # Trigger a canary release
└── README.md
```

## How Kustomize Is Used

```
              ┌─────────────┐
              │    base/     │   Shared Rollout, Services, Ingress
              │              │   (no namespace hardcoded)
              └──────┬───────┘
                     │
        ┌────────────┼────────────┐
        ▼            ▼            ▼
  ┌───────────┐ ┌──────────┐ ┌────────────┐
  │  dev/     │ │ staging/ │ │ production/│
  │           │ │          │ │            │
  │ 2 replica │ │ 3 replica│ │ 5 replicas │
  │ dev tag   │ │ rc tag   │ │ prod tag   │
  │ low res.  │ │ mid res. │ │ high res.  │
  └───────────┘ └──────────┘ └────────────┘
```

| Setting | Dev | Staging | Production |
|---------|-----|---------|------------|
| Namespace | `canary-demo-dev` | `canary-demo-staging` | `canary-demo` |
| Replicas | 2 | 3 | 5 |
| Image tag | `1.0.0-dev` | `1.0.0-rc` | `1.0.0` |
| CPU request | 50m | 50m | 100m |
| Memory request | 64Mi | 64Mi | 128Mi |
| Ingress host | `canary-demo.dev.local` | `canary-demo.staging.local` | `canary-demo.prod.local` |

## Prerequisites

- Kubernetes cluster (minikube, kind, EKS, GKE, etc.)
- `kubectl` (includes kustomize via `kubectl apply -k`)
- `docker`
- Argo Rollouts kubectl plugin:
  ```bash
  # macOS
  brew install argoproj/tap/kubectl-argo-rollouts

  # Linux
  curl -LO https://github.com/argoproj/argo-rollouts/releases/latest/download/kubectl-argo-rollouts-linux-amd64
  chmod +x kubectl-argo-rollouts-linux-amd64
  sudo mv kubectl-argo-rollouts-linux-amd64 /usr/local/bin/kubectl-argo-rollouts
  ```

## Quick Start

### Deploy to an Environment

```bash
# Deploy to dev (default)
./scripts/deploy.sh dev

# Deploy to staging
./scripts/deploy.sh staging

# Deploy to production
./scripts/deploy.sh production
```

### Manual Step-by-Step

```bash
# 1. Install Argo Rollouts
kubectl create namespace argo-rollouts
kubectl apply -n argo-rollouts -f https://github.com/argoproj/argo-rollouts/releases/latest/download/install.yaml

# 2. Build the demo app
docker build -t canary-demo:1.0.0 app/

# 3. Preview what kustomize will generate
kubectl kustomize k8s/overlays/dev

# 4. Apply an overlay
kubectl apply -k k8s/overlays/dev

# 5. Watch the rollout
kubectl argo rollouts get rollout dev-canary-demo -n canary-demo-dev --watch
```

## Triggering a Canary Release

```bash
# Dev
kubectl argo rollouts set image dev-canary-demo canary-demo=canary-demo:2.0.0 -n canary-demo-dev

# Staging
kubectl argo rollouts set image staging-canary-demo canary-demo=canary-demo:2.0.0 -n canary-demo-staging

# Production
kubectl argo rollouts set image prod-canary-demo canary-demo=canary-demo:2.0.0 -n canary-demo
```

## Managing the Canary

```bash
# Watch status (replace NAME and NAMESPACE per environment)
kubectl argo rollouts get rollout <NAME> -n <NAMESPACE> --watch

# Promote canary to stable (at the manual pause step)
kubectl argo rollouts promote <NAME> -n <NAMESPACE>

# Abort and rollback
kubectl argo rollouts abort <NAME> -n <NAMESPACE>

# Open the web dashboard
kubectl argo rollouts dashboard
```

## Canary Steps

| Step | Weight | Action |
|------|--------|--------|
| 1 | 20% | Route 20% traffic to canary, bake 1 minute |
| 2 | 50% | Increase to 50%, bake 1 minute |
| 3 | 80% | Increase to 80%, **wait for manual promotion** |
| 4 | 100% | Full promotion, 10-second bake |

## Useful Kustomize Commands

```bash
# Preview rendered manifests (without applying)
kubectl kustomize k8s/overlays/dev
kubectl kustomize k8s/overlays/staging
kubectl kustomize k8s/overlays/production

# Diff against what's running in the cluster
kubectl diff -k k8s/overlays/dev

# Delete all resources for an environment
kubectl delete -k k8s/overlays/dev
```
