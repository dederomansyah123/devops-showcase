# k8s/ — Kubernetes GitOps

**Sanitized** manifests showing the pull-based delivery plane (Argo CD).

| File | Demonstrates |
|---|---|
| [`backend-deployment.yaml`](backend-deployment.yaml) | `argocd-image-updater` tag policy, env via `envFrom: secretRef` (no plaintext), version stamped through the downward API, readiness probe |
| [`argocd-application.yaml`](argocd-application.yaml) | One `Application` per cluster; automated sync with `selfHeal` + `prune` |
| [`create-env-secret-job.yaml`](create-env-secret-job.yaml) | Secrets kept **out of Git**: an RBAC-scoped ServiceAccount + Job materializes the app's env Secret from an out-of-band source |

## How it fits together

```
CI pushes image ──► private registry
CI bumps tag  ──► GitOps repo (branch per env/tenant)
                        │
                   Argo CD (this Application) reconciles
                        │
                        ▼
                 Kubernetes cluster
   Deployment ──envFrom──► Secret  (created by the Job, never committed)
```

The production setup runs one `Application` per cluster across three clusters, with a branch
per environment and per tenant. Ingress uses **Traefik** with middlewares; earlier revisions
used ingress-nginx.

> **Why the secret Job matters:** the manifest carries a *reference* (`secretRef`), never a
> credential. The Job — limited by RBAC to `secrets` only — creates the actual Secret from a
> source that never enters version control.
