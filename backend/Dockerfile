# Derleme
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /build
# Bağımlılıklar ayrı katmandadır; yalnızca pom.xml değişince yeniden indirilir
COPY pom.xml .
RUN mvn -B -q dependency:go-offline
COPY src ./src
RUN mvn -B -q -Dmaven.test.skip=true package

# Çalışma
FROM eclipse-temurin:17-jre
WORKDIR /app
RUN useradd --system --no-create-home app
COPY --from=build /build/target/backend-*.jar app.jar
USER app
# 512 MB belleğe göre ayarlıdır. Uygulama kapanış sinyalini doğrudan alsın diye kabuk kullanılmaz
ENTRYPOINT ["java", "-Xmx256m", "-XX:MaxMetaspaceSize=160m", "-Xss512k", "-XX:+UseSerialGC", "-XX:TieredStopAtLevel=1", "-Dfile.encoding=UTF-8", "-jar", "app.jar"]
