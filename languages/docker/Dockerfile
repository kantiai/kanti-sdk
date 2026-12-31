FROM alpine:3.21 AS build
RUN apk add --no-cache gcc musl-dev
WORKDIR /src
COPY engine/ ./engine/
COPY c/include/ ./c/include/
COPY c/src/ ./c/src/
COPY server/kanti_server.c server/page.h ./server/
COPY LICENSE NOTICE CMUDICT-LICENSE ./
RUN gcc -static -O3 -std=c99 -ffp-contract=off \
    -Ic/include -Iengine -DKT_WEIGHTS='"kt_weights.h"' \
    server/kanti_server.c c/src/kanti_lib.c engine/kt.c engine/g2p.c \
    -lm -lpthread -o /kanti-server \
    && strip /kanti-server

FROM scratch
COPY --from=build /kanti-server /kanti-server
COPY --from=build /src/LICENSE /LICENSE
COPY --from=build /src/NOTICE /NOTICE
COPY --from=build /src/CMUDICT-LICENSE /CMUDICT-LICENSE
EXPOSE 8080
ENTRYPOINT ["/kanti-server", "--host", "0.0.0.0", "--port", "8080"]
