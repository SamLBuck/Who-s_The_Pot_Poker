FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /build
COPY pom.xml ./
COPY src ./src
# Tests run as part of packaging; do not ship an untested server image.
RUN mvn --batch-mode --no-transfer-progress verify

FROM eclipse-temurin:21-jre-jammy
WORKDIR /app
RUN groupadd --system poker && useradd --system --gid poker --no-create-home poker
COPY --from=build --chown=poker:poker /build/target/server-0.0.1-SNAPSHOT.jar /app/server.jar
USER poker:poker
ENV SERVER_ADDRESS=0.0.0.0 SERVER_PORT=8081
ENV DEBUG=false TRACE=false LOGGING_LEVEL_ORG_SPRINGFRAMEWORK=INFO
EXPOSE 8081
ENTRYPOINT ["java", "-jar", "/app/server.jar"]
