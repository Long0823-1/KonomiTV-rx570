# KonomiTV image for AMD Radeon RX 570 (Polaris).
#
# The stock KonomiTV image cannot run on this card: VCEEncC defaults to the
# AMF backend, which is unavailable there, so `VCEEncC --check-hw` fails and
# KonomiTV's config validation refuses to start the server.
#
# This image only replaces VCEEncC.elf with wrap.sh, which
#   1. runs the real binary (VCEEncC-real.elf) with --backend vaapi, and
#   2. scales anamorphic outputs (e.g. 1440x1080 + --dar 16:9) to square
#      pixels (1920x1080), because the web player ignores SAR and would
#      otherwise show the picture squeezed to 4:3.
# Safe to build on an already-wrapped base: the real binary is kept.
ARG BASE_IMAGE=konomitv:latest
FROM ${BASE_IMAGE}
COPY wrap.sh /tmp/wrap.sh
RUN cd /code/server/thirdparty/VCEEncC \
 && if [ ! -f VCEEncC-real.elf ]; then mv VCEEncC.elf VCEEncC-real.elf; fi \
 && cp /tmp/wrap.sh VCEEncC.elf \
 && chmod 755 VCEEncC.elf \
 && rm /tmp/wrap.sh
