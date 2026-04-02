# Building wfc-patcher-wii payloads and patches.
# Note this file uses a named context (COPY --from=wfc-patcher-wii). It is specified in the docker build command.
# Additionally, this build result should be exported to local filesystem (--output "type=local,dest=$WWFC_DATA_DIR").

FROM devkitpro/devkitppc:latest AS build

WORKDIR /build

RUN apt-get install -y python3-cryptography

COPY --from=wfc-patcher-wii . .

ARG WWFC_DOMAIN

RUN ./make.sh --all --exploit -- -j$(nproc) -DWWFC_DOMAIN=\"${WWFC_DOMAIN:?WWFC_DOMAIN is not set.}\"

FROM scratch AS final

COPY --from=build /build/dist/ /payload/
COPY --from=build /build/exploit/sbcm/ /payload/sbcm/
COPY --from=build /build/patch/build/*.txt /patches/

# wfc-server is currently looking for stage1v1.bin
COPY --from=build /build/dist/stage1.bin /payload/stage1v1.bin
