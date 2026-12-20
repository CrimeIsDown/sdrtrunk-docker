# sdrtrunk-docker

Run SDRTrunk in Docker, using [linuxserver/webtop](https://docs.linuxserver.io/images/docker-webtop/) for a web-based VNC server with audio support. Contains SDR support for RTL-SDR, AirSpy, HackRF, and SDRPlay.

## Getting Started

To get started with running SDRTrunk in Docker, follow these steps:

### Prerequisites

1. Ensure you have Docker and Docker Compose installed on your host machine.
2. Run the following script to set up necessary udev rules:
    ```sh
    bash ./install-on-host-machine/install-udev.sh
    ```

### Running the Service

1. Clone the repository:
    ```sh
    git clone https://github.com/CrimeIsDown/sdrtrunk-docker.git
    cd sdrtrunk-docker
    ```

2. Start the Docker Compose service:
    ```sh
    docker compose up -d
    ```

3. Access SDRTrunk by navigating to `http://localhost:3000` in your web browser.

The Compose configuration persists Webtop's complete `/config` directory in
`./appdata` by default. This retains application preferences that are stored
outside SDRTrunk's own configuration directory. Set `WEBTOP_CONFIG_DIR` to use
a different host location.

The image builds JMBE 3.1.0 and passes it to SDRTrunk at desktop startup. For
an existing Webtop configuration, back up its `.config/openbox/autostart` and
replace its SDRTrunk launch line with the line from
[`root/defaults/autostart`](root/defaults/autostart). Webtop copies that default
only when creating the persisted autostart file.

## Streaming the desktop to YouTube

The image includes an optional supervised FFmpeg service that captures the
Webtop desktop and its PulseAudio output. It sends 1280x720 H.264 video with
48 kHz stereo AAC audio to YouTube over RTMPS.

The Webtop desktop defaults to a native 16:9 resolution of 1280x720. Set
`VNC_GEOMETRY` to override it. Remote desktop resizing is disabled, so resizing
the browser scales the viewer without changing the captured desktop resolution.

The service stays disabled until a stream key is present. On the Docker host:

```sh
install -d -m 0700 secrets
# Save your YouTube stream key in secrets/youtube_stream_key.
chmod 600 secrets/youtube_stream_key
docker compose restart sdrtrunk
```

The default Compose file mounts this directory read-only at `/config/secrets`.
Never commit the key to this repository.

To confirm that the encoder started without printing the key:

```sh
docker logs sdrtrunk 2>&1 | grep youtube-stream
```

The defaults can be overridden with container environment variables:
`YOUTUBE_VIDEO_SIZE`, `YOUTUBE_FRAME_RATE`, `YOUTUBE_VIDEO_BITRATE`,
`YOUTUBE_AUDIO_BITRATE`, `YOUTUBE_PULSE_SOURCE`, `YOUTUBE_INGEST_URL`, and
`YOUTUBE_STREAM_KEY_FILE`.

## Rebuild a specific nightly

Upstream replaces the nightly download as new builds finish. To rebuild an
archived nightly, put its Linux ZIP in `artifacts/` with its original filename,
such as `sdr-trunk-linux-x86_64-vnightly.zip` or
`sdr-trunk-linux-aarch64-vnightly.zip`. Set `SDRTRUNK_ARCHIVE_SHA256` to the
expected checksum for the archive. The build checks the ZIP before extracting it.

```sh
docker compose build \
  --build-arg SDRTRUNK_ARCHIVE_SHA256="${SDRTRUNK_ARCHIVE_SHA256:?set the archive checksum}" \
  sdrtrunk
```

### Raspberry Pi 5

The image supports 64-bit Raspberry Pi OS. Docker Compose v2 passes the target
platform to the build automatically. If an older Compose installation cannot
detect it, build explicitly for arm64:

```sh
docker compose build --build-arg TARGETPLATFORM=linux/arm64
docker compose up -d
```

SDRplay's API requires a 4 KiB-page kernel. Raspberry Pi OS installations using
the newer 16 KiB-page kernel are not compatible with the vendor API; use the
standard 4 KiB kernel when an SDRplay device is required.

### Stopping the Service

To stop the service, run:
```sh
docker compose down
```

### Additional Information

For more details on configuring and using SDRTrunk, refer to the [official SDRTrunk documentation](https://github.com/DSheirer/sdrtrunk).
