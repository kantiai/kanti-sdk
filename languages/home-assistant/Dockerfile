FROM python:3.13-alpine AS build
RUN apk add --no-cache gcc musl-dev
WORKDIR /src
COPY engine/ ./engine/
COPY c/ ./c/
RUN gcc -O3 -std=c99 -ffp-contract=off -fPIC -fvisibility=hidden -shared \
    -Wl,-soname,libkanti.so.1 \
    -Ic/include -Iengine -DKT_WEIGHTS='"kt_weights.h"' \
    c/src/kanti_lib.c engine/kt.c engine/g2p.c -lm -lpthread -o /libkanti.so.1

FROM python:3.13-alpine
COPY --from=build /libkanti.so.1 /usr/local/lib/libkanti.so.1
COPY home-assistant/kanti_wyoming.py /app/kanti_wyoming.py
COPY LICENSE NOTICE CMUDICT-LICENSE /app/
LABEL io.hass.version="1.0.1" io.hass.type="app" io.hass.arch="aarch64|amd64"
EXPOSE 10200
ENTRYPOINT ["python3", "/app/kanti_wyoming.py", "--host", "0.0.0.0", "--port", "10200", "--lib", "/usr/local/lib/libkanti.so.1"]
