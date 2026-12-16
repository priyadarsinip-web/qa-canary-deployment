# QA Canary Deployment

A reference repository for testing **ArgoCD Canary Deployments** using **Argo Rollouts** and **Kustomize**.

This repo is used for validating OPL-36187 — ArgoCD Canary Deployment Pod Status & Automatic Rollback with Inline Rollout Approval.

---

## Repository Structure

```
qa-canary-deployment/
├── base/                        # Base Kubernetes + Argo Rollouts manifests
│   ├── kustomization.yaml
│   ├── namespace.yaml
│   ├── rollout.yaml             # Argo Rollout with 4-step canary (10/25/50/75%)
│   ├── service-stable.yaml      # Stable service (live traffic)
│   └── service-canary.yaml      # Canary service (new version traffic)
├── overlays/
│   ├── dev/                     # Dev environment overlay
│   ├── staging/                 # Staging environment overlay
│   └── prod/                    # Production environment overlay
└── .github/
    └── workflows/
        └── deploy.yml           # CI workflow to validate manifests
```

---

## Canary Strategy

The rollout uses a **4-step manual canary** strategy via Argo Rollouts:

| Step | Traffic Weight | Pause Type |
|------|---------------|------------|
| 1    | 10%           | Manual (inline approval in Opsera) |
| 2    | 25%           | Manual (inline approval in Opsera) |
| 3    | 50%           | Manual (inline approval in Opsera) |
| 4    | 75%           | Manual (inline approval in Opsera) |

After all 4 steps are approved, the rollout promotes to **100%** automatically.

At any step you can:
- **Promote** – advance to the next step
- **Promote Full** – skip all remaining steps and go to 100%
- **Abort** – trigger automatic rollback to the previous stable version

---

## Prerequisites

- Kubernetes cluster with [Argo Rollouts](https://argoproj.github.io/argo-rollouts/) installed
- [kubectl](https://kubernetes.io/docs/tasks/tools/) + [kubectl argo rollouts plugin](https://argoproj.github.io/argo-rollouts/installation/#kubectl-plugin-installation)
- [ArgoCD](https://argo-cd.readthedocs.io/) connected to this repo
- [kustomize](https://kustomize.io/) (bundled with kubectl ≥ 1.14)

---

## How to Use

### 1. Apply a specific overlay

```bash
# Dev
kubectl apply -k overlays/dev

# Staging
kubectl apply -k overlays/staging

# Prod
kubectl apply -k overlays/prod
```

### 2. Watch the rollout live

```bash
kubectl argo rollouts get rollout qa-canary-app -n qa-canary --watch
```

### 3. Promote manually (step by step)

```bash
kubectl argo rollouts promote qa-canary-app -n qa-canary
```

### 4. Promote Full (skip remaining steps)

```bash
kubectl argo rollouts promote qa-canary-app -n qa-canary --full
```

### 5. Abort and rollback

```bash
kubectl argo rollouts abort qa-canary-app -n qa-canary
```

### 6. Verify pod image tags

```bash
kubectl get pods -n qa-canary -o wide
kubectl get pods -n qa-canary -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.containers[0].image}{"\n"}{end}'
```

---

## Opsera Integration

This repo is designed to be connected to Opsera via ArgoCD. The pipeline uses:
- **Auth**: Token-based or Username/Password (configurable in Opsera Tool Registry)
- **Sync**: Kustomize overlay per environment
- **Approval**: Inline rollout approval UI in Opsera pipeline view

---

## Environments

| Environment | Namespace     | Replicas | Image            |
|-------------|--------------|----------|-----------------|
| dev         | qa-canary-dev | 2        | nginx:1.25-dev   |
| staging     | qa-canary-stg | 4        | nginx:1.25-stg   |
| prod        | qa-canary     | 6        | nginx:1.25-stable|
