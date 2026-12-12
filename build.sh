#!/bin/sh
# Build the github-runner-ubuntu image.
#
# Can be run from the repository root (or anywhere else - the script resolves
# its own location): ./build.sh
# Extra arguments are passed through to docker build, e.g.:
#   ./build.sh --build-arg RUNNER_VERSION=2.339.0
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$ROOT_DIR"

IMAGE_NAME=github-runner-ubuntu
CERT_PATH="$ROOT_DIR/runner/intermediate.der"

# The Dockerfile COPYs intermediate.der into the JDK trust store, so the build
# context must contain it. It is gitignored (*.der) and provided manually.
if [ ! -f "$CERT_PATH" ]; then
    echo "ERROR: intermediate.der not found." >&2
    echo "Place the intermediate certificate at:" >&2
    echo "  $CERT_PATH" >&2
    echo "(the Dockerfile imports it into the JDK trust store, see runner/Dockerfile)" >&2
    exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
    echo "ERROR: docker is not found in PATH. Install Docker and try again." >&2
    exit 1
fi

echo "Building $IMAGE_NAME (build context: runner/, certificate: $CERT_PATH)"
cd runner
if ! docker build -t "$IMAGE_NAME" "$@"; then
    echo "ERROR: docker build failed." >&2
    exit 1
fi

echo "Build succeeded: $IMAGE_NAME"
