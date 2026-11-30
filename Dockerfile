# ---- build stage: compile and package a fat JAR ----
FROM sbtscala/scala-sbt:eclipse-temurin-17_1.x AS build
WORKDIR /build

# Resolve dependencies first so this layer is cached between code changes
COPY build.sbt ./
COPY project/build.properties project/plugins.sbt ./project/
RUN sbt -batch update

COPY src ./src
RUN sbt -batch assembly

# ---- runtime stage: slim JRE + OpenTelemetry agent ----
FROM eclipse-temurin:17-jre
WORKDIR /app

ARG OTEL_AGENT_VERSION=2.34.0
ADD --chmod=644 https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/download/v${OTEL_AGENT_VERSION}/opentelemetry-javaagent.jar /app/opentelemetry-javaagent.jar

COPY --from=build /build/target/scala-2.13/app.jar /app/app.jar

RUN useradd --system --uid 10001 app
USER app

EXPOSE 8080
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75.0 -javaagent:/app/opentelemetry-javaagent.jar"
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
