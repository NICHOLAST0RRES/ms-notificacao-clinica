FROM eclipse-temurin:17-jdk AS build
WORKDIR /app

# Dependências primeiro: esta camada só é refeita quando o pom.xml muda.
COPY mvnw pom.xml ./
COPY .mvn .mvn
RUN chmod +x mvnw && ./mvnw -B -q dependency:go-offline

# Código depois. Os testes rodam no CI antes da publicação (precisam de Docker pro Testcontainers).
COPY src src
RUN ./mvnw -B -q package -DskipTests && cp target/*.jar app.jar

# ---------- Etapa 2: rodar ----------
FROM eclipse-temurin:17-jre
WORKDIR /app

# Usuário sem privilégios: uma falha no worker não dá root no container.
RUN groupadd --system app && useradd --system --gid app app
COPY --from=build /app/app.jar app.jar
USER app

# A JVM respeita o limite de memória do container.
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "app.jar"]