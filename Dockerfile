# This Webtop release provides the KasmVNC desktop and PulseAudio socket used by the encoder.
FROM lscr.io/linuxserver/webtop:ubuntu-openbox-f69fdc11-ls215@sha256:539248133c65e3d2d70dff67c8f9ff297186615487972491451210b1b9ee4d71

# Install dependencies
RUN apt update && \
    apt -y dist-upgrade && \
    apt install -y expect libgtk-3-0 airspy rtl-sdr hackrf unzip

# Download the SDRplay RSP API and install it with an expect script
COPY install_sdrplay.sh /tmp/install_sdrplay.sh
ARG SDRPLAY_API_VERSION=3.15.2
ARG SDRPLAY_API_SHA256=3a97ca764263bbe76fb0f2220e6408942357e8864c19e1408a6d6987af382fe3
# SDRplay retired the original software URL.  Gentoo retains the unmodified
# upstream installer; verify its digest so the mirror is not implicitly trusted.
ARG SDRPLAY_API_URL=https://ftp.fau.de/gentoo/distfiles/30/SDRplay_RSP_API-Linux-${SDRPLAY_API_VERSION}.run
RUN cd /tmp && \
    curl -sSfL --retry 3 -o SDRplay_RSP_API-Linux-${SDRPLAY_API_VERSION}.run ${SDRPLAY_API_URL} && \
    echo "${SDRPLAY_API_SHA256}  SDRplay_RSP_API-Linux-${SDRPLAY_API_VERSION}.run" | sha256sum --check --status && \
    chmod +x SDRplay_RSP_API-Linux-${SDRPLAY_API_VERSION}.run && \
	./install_sdrplay.sh ./SDRplay_RSP_API-Linux-${SDRPLAY_API_VERSION}.run && \
    rm install_sdrplay.sh SDRplay_RSP_API-Linux-${SDRPLAY_API_VERSION}.run

# Add the user to the plugdev group so they can access the SDR devices
RUN usermod -aG plugdev abc

# Use a native 16:9 desktop and allow deployments to override the geometry.
RUN sed -i \
    -e '/-geometry 1024x768/a\    -AcceptSetDesktopSize=0 \\' \
    -e 's/-geometry 1024x768/-geometry ${VNC_GEOMETRY:-1280x720}/' \
    /etc/s6-overlay/s6-rc.d/svc-kasmvnc/run

# Install SDRTrunk and build the JMBE voice codec for the target architecture.
ARG TARGETPLATFORM
ARG SDRTRUNK_ARCHIVE_SHA256
RUN --mount=type=bind,source=artifacts,target=/mnt/sdrtrunk-artifacts \
    --mount=type=bind,source=install_sdrtrunk.sh,target=/tmp/install_sdrtrunk.sh \
    /bin/bash /tmp/install_sdrtrunk.sh "$TARGETPLATFORM" "${SDRTRUNK_ARCHIVE_SHA256:-}"

# Copy all custom configuration files
COPY root/ /
