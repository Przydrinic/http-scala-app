# HTTP Geolocation Service

A Scala-based HTTP service providing geolocation data for IP addresses. Built with http4s, cats-effect, and circe, the service integrates with external geolocation providers and includes production-ready observability configurations.

## Architecture & Stack

* **Language:** Scala / Java 17
* **Framework:** Cats Effect 3, Http4s (Ember), Circe, Ciris
* **Observability:** OpenTelemetry (Java Agent), Prometheus, Jaeger, Grafana, Logback
* **Testing:** Weaver

## Quick Start

The easiest way to run the service with its full observability stack is via Docker Compose.

    docker-compose up --build -d

This provisions the following services:
* **Application:** http://localhost:8080
* **Prometheus:** http://localhost:9090
* **Jaeger (Tracing):** http://localhost:16686
* **Grafana:** http://localhost:3000 (Credentials: admin / admin)

## API Endpoints

Method: GET
Endpoint: /health
Description: Liveness check used by the load balancer. Returns {"status":"ok"}.

Method: GET 
Endpoint: /api/info
Description: Returns the country code for the caller's IP. Behind a proxy or load balancer, the left-most X-Forwarded-For address is used.

Method: GET
Endpoint: /api/info/{ip}
Description: Returns the country code for the specified IP.

Method: GET
Endpoint: /metrics
Description: Exposes Prometheus-compatible JVM and HTTP metrics.

Example Response:

    {
      "ip": "8.8.8.8",
      "country": "US"
    }

## Configuration

The application is configured via environment variables.

* API_HOST (Default: https://api.external.com) - Upstream geolocation API base URL. Overridden to https://api.country.is/ in docker-compose.
* PORT (Default: 8080) - Port for the HTTP server to bind to.

## Observability

This service is configured for zero-code instrumentation via the OpenTelemetry Java Agent.
* **Tracing:** HTTP requests are automatically traced and exported via OTLP to Jaeger.
* **Logging:** logback.xml is configured to inject the active trace_id into application logs for trace-to-log correlation.
* **Metrics:** JVM and HTTP metrics are collected via the Prometheus Java client and exposed on the /metrics endpoint.

## Deployment (AWS)

The service is deployed to AWS ECS Fargate behind an Application Load Balancer. The infrastructure (Terraform) lives in the separate [`http-scala-app-infra`](https://github.com/Przydrinic/http-scala-app-infra) repository.

The `CI/CD` workflow (`.github/workflows/ci.yml`):
* **Pull requests:** runs `sbt test` and checks that the Docker image builds.
* **Push to `main`:** runs the tests, pushes the image to ECR tagged with the commit SHA, registers a new ECS task-definition revision, waits for the rolling deploy (the circuit breaker rolls back automatically on failure), records the tag in SSM, and smoke-tests `/health`.

The deploy job authenticates through GitHub OIDC and reads its configuration from variables on the `dev` GitHub environment. Their values come from `terraform output github_app_repo_variables` in the infra repo.

On AWS, traces go to X-Ray and metrics to CloudWatch through an AWS Distro for OpenTelemetry sidecar.

## Docker image

The Dockerfile is a two-stage build: `sbt assembly` produces a fat JAR, which runs on `eclipse-temurin:17-jre` as a non-root user. The OpenTelemetry Java agent is pinned (`OTEL_AGENT_VERSION` build arg) and attached through `JAVA_TOOL_OPTIONS`.

    sbt assembly                 # -> target/scala-2.13/app.jar
    docker build -t http-scala-app .

## Development

To run the application locally without Docker:

    sbt run

To execute the test suite:

    sbt test
