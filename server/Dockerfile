# Stage 1: Build the Dart server (AOT compiled)
FROM dart:stable AS build

WORKDIR /app
COPY pubspec.* ./
RUN dart pub get

COPY . .
RUN dart compile exe bin/server.dart -o bin/server

# Stage 2: Minimal runtime image
FROM scratch

COPY --from=build /runtime/ /
COPY --from=build /app/bin/server /app/server

EXPOSE 8080
CMD ["/app/server"]
