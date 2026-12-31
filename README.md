# DevOps Delivery Platform — Portfolio

Build-and-release platform behind a multi-tenant Indonesian pension-fund (DPLK) SaaS.
**One Jenkins CI → two deploy planes:** Docker Compose over SSH, and Kubernetes GitOps via Argo CD.

> LinkedIn: [linkedin.com/in/dederomansyah123](https://www.linkedin.com/in/dederomansyah123)
> Author: **Dede Romansyah** · DevOps Engineer

![Jenkins](https://img.shields.io/badge/CI-Jenkins-D24939?logo=jenkins&logoColor=white)
![Kubernetes](https://img.shields.io/badge/Deploy-Kubernetes-326CE5?logo=kubernetes&logoColor=white)
![Argo CD](https://img.shields.io/badge/GitOps-Argo%20CD-EF7B4D?logo=argo&logoColor=white)
![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC?logo=terraform&logoColor=white)
![Grafana](https://img.shields.io/badge/Observability-LGTM-F46800?logo=grafana&logoColor=white)

---

## What this repo is

A **sanitized** showcase of real platform-engineering work: CI/CD, Kubernetes GitOps,
infrastructure-as-code, container builds, and observability — the config and decisions,
with hostnames, addresses, credentials and client identifiers replaced by placeholders.

The production system runs **11 services** (each with a Jenkins pipeline), **22 container
images**, on an on-prem Proxmox fleet, delivered through the two planes below.

---

## Architecture

```mermaid
flowchart LR
  dev[Developer]
  reg[(Private registry)]
  A["App servers<br/>Docker Compose"]
  gitops[GitOps repo<br/>branch per env / tenant]
  argo[Argo CD<br/>auto-sync · self-heal · prune]
  k8s[K8s clusters ×3<br/>multi-tenant · Traefik]
  night((nightly cron))

  dev -->|git push| jenkins

  subgraph CI [Jenkins CI]
    jenkins[build] --> test[test · PostgreSQL + Oracle] --> scan[scan · ArchUnit · OWASP]
  end

  scan -->|push image| reg
  reg -->|"ssh + scp · compose up"| A
  reg -->|"bump image tag + git push"| gitops
  gitops --> argo -->|reconcile| k8s
  night -.->|OWASP · GraalVM native-image| jenkins
```

**The fork is the point:** the same image, from the same registry, ships two ways —
push-based Compose for VM-hosted stacks, pull-based GitOps for the rest. Slow,
non-blocking checks (OWASP, native-image) run on a nightly cron so a push still ships
in minutes.

---

## Two delivery planes

| | **Plane A — Compose / SSH** | **Plane B — Kubernetes / GitOps** |
|---|---|---|
| Model | push-based | pull-based (reconciled) |
| Flow | `scp compose.yaml` → `docker compose up` over SSH → Actuator readiness smoke | `sed` image tag → git push → Argo CD reconciles |
| Runs | investment · document-mgmt · exec-wallboard | membership · tenant portals (multi-cluster) |
| Chosen because | single-host stacks, simplest supervision | multi-tenant, self-healing, auditable rollouts |

---

## Capabilities

- **CI/CD** — Jenkins pipelines that gate on what actually ships: integration suite against
  **PostgreSQL and Oracle in one build** (Testcontainers, Docker-out-of-Docker), dependency
  legitimacy, OWASP (fail on CVSS ≥ 7), ArchUnit rule self-tests, GraalVM reachability-metadata
  drift. Mirrored on GitHub Actions.
- **Kubernetes · GitOps** — Argo CD, one `Application` per cluster, automated sync/prune/self-heal,
  `argocd-image-updater` tag policies. Manifests in a dedicated GitOps repo, branch per env/tenant.
  Ingress migrated ingress-nginx → **Traefik** with middlewares, CoreDNS overrides, per-tenant
  external-services.
- **Infra as Code** — Terraform provisions VMs from cloud-init templates on **Proxmox**, then
  bootstraps hosts over SSH (`file` + `remote-exec`). Immutable base, repeatable rebuilds.
- **Containers · Build** — multi-stage images (toolchain / builder / runtime), BuildKit cache
  mounts, podman-compatible, non-root, real `HEALTHCHECK`s.
- **Observability as code** — Grafana LGTM (Prometheus, Loki, Tempo) fed by **Alloy**, all
  provisioned from version control; trace↔log correlation, OTLP export.
- **Security posture** — TLS at nginx (HSTS/CSP), hardened systemd units (non-root,
  `NoNewPrivileges`, `ProtectSystem=strict`), Kubernetes secrets created by an RBAC-scoped Job
  and consumed via `envFrom` — never written into manifests.

---

## Repo contents

| Path | What it demonstrates |
|---|---|
| [`ci/Jenkinsfile`](ci/Jenkinsfile) | Representative flagship pipeline — toolchain image, 2-DB matrix, gates, push, SSH deploy, nightly path |
| [`docker/Dockerfile`](docker/Dockerfile) | Multi-stage build tuned for CI (cache mount, non-root, healthcheck) |
| [`iac/main.tf`](iac/main.tf) | Terraform + Proxmox — clone cloud-init template, bootstrap over SSH |
| [`k8s/`](k8s/) | Deployment (`envFrom` secret, image-updater), Argo CD `Application`, RBAC-scoped secret Job |

---

## Engineering decisions

- **Toolchain ≠ builder** — split the Docker `toolchain` target from `builder` so CI gets a
  JDK+Node image in ~2 s instead of recompiling the whole app (measured 325 s) just to run checks.
- **Cache mount over layer cache** — a BuildKit cache mount (`sharing=locked`) survives the `COPY`
  invalidation a source commit triggers; the Build stage was re-compiling in 4m51s what `check` had
  just built.
- **Nightly ≠ per-push** — native-image and OWASP verify an artifact that is never deployed (the
  shipped image is JVM), so blocking every push on ~45 min bought no guarantee. Moved to a nightly
  cron that still catches newly-published CVEs against unchanged commits.
- **Two DBs, every build** — the integration matrix runs against PostgreSQL *and* Oracle: anything
  that only passes on one engine is a portability bug.
- **Secrets out of manifests** — Kubernetes env moved from inline plaintext to a Secret created by
  an RBAC-scoped Job and consumed via `envFrom`.

---

## Stack

`Jenkins` · `GitHub Actions` · `Argo CD` · `Kubernetes` · `Docker` · `BuildKit` · `podman` ·
`Terraform` · `Proxmox` · `Traefik` · `nginx` · `Caddy` · `Prometheus` · `Grafana` · `Loki` ·
`Tempo` · `Alloy` · `SonarQube` · `Cypress` · `RabbitMQ` · `Valkey` · `PostgreSQL` · `Oracle` ·
`GraalVM` · `systemd` · `Bash` · `Groovy`

---

## Note on sanitization

Every file here is generalized: real hostnames, IP addresses, registry/domain names,
credentials and client identifiers are replaced with placeholders (`registry.example.com`,
`<deploy-server>`, `${VAR}`, Jenkins credential IDs). No secret is committed. See
[`GITHUB-TUTORIAL.md`](GITHUB-TUTORIAL.md) to publish this repo under your personal GitHub account.

_© Dede Romansyah — portfolio use._
