# Building wfc-server.
# Note this file uses a named context (COPY --from=wfc-server). It is specified in the docker build command.

FROM golang:1.27-alpine AS build

WORKDIR /build

# pre-copy/cache go.mod for pre-downloading dependencies and only redownloading them in subsequent builds if they change
COPY --from=wfc-server go.mod go.sum ./
RUN go mod download

# now copy everything else and build.
COPY --from=wfc-server . .
RUN go build

FROM scratch AS final
COPY --from=build /build/wwfc /build/game_list.tsv /build/motd.txt /
ENTRYPOINT ["/wwfc"]
