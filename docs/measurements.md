# Measurements

## Environment

| | |
|---|---|
| Machine | 12-core x86-64 (AMD64), Ubuntu 24.04, Docker 29.1.3 |
| Toolchain | Go 1.27.2 / Node 24.19.0 / JDK 17 in `maven:3.9-eclipse-temurin-17` |
| Date | 2026-10-13 (UTC) |


## 90 tests, 49.8% of lines

```
$ docker run --rm -v "$PWD":/src -w /src maven:3.9-eclipse-temurin-17 ./mvnw -B test
Tests run: 90, Failures: 0, Errors: 0, Skipped: 5
lines 49.8% (652/1309), branches 13.7%
```

**Result.** Exact: 652 of 1309 lines. The 5 skipped tests are the ones that want a real Redis, and
they skip by name rather than passing on a fake. Branch coverage is lower than line coverage because
the plant rules and the permission checks are branchier than the code they sit in.

## The stack runs

```
$ make keys && docker compose up -d --build --wait
$ docker compose ps
quarkus-game-api        Up ...  127.0.0.1:19090->9090/tcp
quarkus-game-postgres   Up ... (healthy)  127.0.0.1:15432->5432/tcp
quarkus-game-redis      Up ... (healthy)  127.0.0.1:16380->6379/tcp

$ docker compose logs game-api | grep started
game.api 1.0.0-SNAPSHOT on JVM (powered by Quarkus 3.13.3) started in 2.487s. Listening on: http://0.0.0.0:8080
```

**Result.** The gRPC port answers on 19090 and the service starts in 2.5 s. Before this file and the
compose file existed in the repository, the container exited in a loop with
`Datasource '<default>' is not configured` - the template had both files in `.gitignore`.
