# ci/ — Continuous Integration

[`Jenkinsfile`](Jenkinsfile) is a **sanitized, representative** version of the production
flagship pipeline. What it demonstrates:

- **Reusable toolchain image** — a `--target toolchain` stage (JDK + Node + git, no source)
  built once and reused, so CI doesn't recompile the app just to get a build environment.
- **Two-database integration matrix** — the `check` gate runs against **PostgreSQL and Oracle**
  under Testcontainers, using Docker-out-of-Docker (the agent's Docker socket mounted into the
  toolchain container). Anything that only passes on one engine is a portability bug.
- **Fail-fast static gates in parallel** — ArchUnit rule self-tests + dependency-legitimacy scan.
- **Nightly path** — OWASP dependency-check + GraalVM native-image run only on the timer, because
  they verify an artifact that is never deployed and would otherwise block every push for ~45 min.
- **Push + SSH/Compose deploy + readiness smoke** — image to a private registry, then
  `docker compose up` over SSH, then poll the Actuator readiness endpoint before going green.
- **Credentials via the Jenkins credential store** — never inline (`registry-credentials`, etc.).

Hostnames, users and registry names are placeholders.
