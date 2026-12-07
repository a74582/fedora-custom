# Allow build scripts and pre-signed NVIDIA akmods to be mounted without copying into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

FROM ghcr.io/ublue-os/akmods-nvidia-open:main-44 AS akmods-nvidia

# Base Image (Final Stage)
FROM quay.io/fedora/fedora-kinoite:44

### [IM]MUTABLE /opt
# RUN rm /opt && mkdir /opt

### MODIFICATIONS
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=akmods-nvidia,source=/rpms,target=/tmp/akmods-rpms \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp/build-tmp \
    /ctx/build.sh

### LINTING
RUN bootc container lint
