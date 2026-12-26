ARG APP_DIR=/app

FROM maven:3.9.9-eclipse-temurin-17-alpine AS build
ARG APP_DIR
WORKDIR ${APP_DIR}
COPY pom.xml .
RUN mvn dependency:go-offline -B

COPY src ./src
RUN mvn clean package -DskipTests

# -----------------

FROM eclipse-temurin:17-jre-alpine
ARG APP_DIR
WORKDIR ${APP_DIR}

COPY --from=build ${APP_DIR}/target/*.jar ${APP_DIR}/shelter.jar

EXPOSE 8081
ENTRYPOINT ["java", "-jar", "shelter.jar"]