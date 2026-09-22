# =============================================================================
# Multi-stage production image (SANITIZED, representative).
#
# One image, one process: the Vite SPA is staged into the app's static
# resources at build time, so the fat JAR serves the UI directly.
#
# Base images are fully qualified because the deploy host runs podman, whose
# default policy refuses short names. Docker reads the long form identically.
# =============================================================================

# ---- toolchain: JDK + Node + git, NO source --------------------------------
# Split from `builder` so CI can reuse it as a toolchain (mounting source)
# without recompiling the app. Cache hit on every build after the first.
FROM docker.io/library/eclipse-temurin:25-jdk AS toolchain
COPY --from=docker.io/library/node:22-bookworm-slim /usr/local/lib/node_modules /usr/local/lib/node_modules
COPY --from=docker.io/library/node:22-bookworm-slim /usr/local/bin/node /usr/local/bin/node
RUN ln -sf /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && apt-get update && apt-get install -y --no-install-recommends git curl ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# ---- builder: toolchain + source -> fat jar --------------------------------
FROM toolchain AS builder
WORKDIR /build

# Wrapper first, on its own layer: downloads the Gradle distribution without
# evaluating the build, so it survives ordinary source commits.
COPY gradlew settings.gradle.kts build.gradle.kts gradle.properties ./
COPY gradle gradle
RUN chmod +x ./gradlew && ./gradlew --version --no-daemon

COPY . .

# BuildKit cache mount lives OUTSIDE the image layers, so it survives the
# COPY invalidation a source commit triggers — unchanged modules come back
# FROM-CACHE instead of recompiling. sharing=locked: two concurrent image
# builds must not write the Gradle cache in parallel.
RUN --mount=type=cache,target=/root/.gradle,sharing=locked \
    ./gradlew :app:bootJar -x test --no-daemon
RUN find app/build/libs -name 'app-*.jar' ! -name '*-plain.jar' -exec cp {} /build/app.jar \;

# ---- runtime: JRE + the jar, non-root --------------------------------------
FROM docker.io/library/eclipse-temurin:25-jre
RUN apt-get update && apt-get install -y --no-install-recommends curl fontconfig tzdata \
 && rm -rf /var/lib/apt/lists/* && useradd -m -u 1001 appuser
WORKDIR /app
COPY --from=builder --chown=1001:1001 /build/app.jar /app/app.jar
USER 1001

# 8080 = application, 9091 = management (Actuator), on its own port.
EXPOSE 8080 9091
ENV JAVA_OPTS="-XX:MaxRAMPercentage=75.0 -Dfile.encoding=UTF-8"

# Liveness on 9091; generous start-period because DB migrations run on first boot.
HEALTHCHECK --interval=30s --timeout=5s --start-period=180s --retries=5 \
    CMD curl -sf http://localhost:9091/actuator/health/liveness || exit 1

# sh -c so JAVA_OPTS word-splits; exec keeps the JVM as PID 1 for clean SIGTERM.
ENTRYPOINT ["sh","-c","exec java $JAVA_OPTS -jar /app/app.jar"]
