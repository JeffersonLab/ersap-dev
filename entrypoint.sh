#!/bin/bash
# ERSAP container entrypoint
#
# Ensures the ERSAP/CODA/ROOT environment is active for every execution
# context: interactive login shells, non-login shells, and non-interactive
# `docker run <image> <cmd>` invocations.
#
# ENV variables set via Dockerfile ENV instructions are already available in
# all contexts.  Sourcing /etc/profile.d/ersap.sh here is belt-and-suspenders
# for shells that do not process profile.d automatically (e.g. non-login bash
# started via `docker exec -it ... bash`).
#
# UID/GID matching (optional)
# ----------------------------
# By default the image runs as the 'ersap' user (UID/GID set at build time via
# --build-arg USER_UID / USER_GID).
#
# If you need to match the host user at *runtime* (so that files written into a
# mounted volume are owned by you), run as root and pass RUNTIME_UID/GID:
#
#   docker run --rm -it \
#     -u 0 \
#     -e RUNTIME_UID=$(id -u) -e RUNTIME_GID=$(id -g) \
#     -v "$PWD":/work \
#     haidis-dp:dev bash
#
# The entrypoint will re-chown ${ERSAP_HOME}/lib and /work to the requested
# UID:GID and then drop privileges before executing the command.

set -e

# Source the ERSAP profile so non-login shells also get the full environment.
# shellcheck disable=SC1091
if [ -f /etc/profile.d/ersap.sh ]; then
    . /etc/profile.d/ersap.sh
fi

# Optional runtime UID/GID adaptation (only when running as root).
if [ "$(id -u)" = "0" ] && [ -n "${RUNTIME_UID:-}" ]; then
    RUNTIME_GID="${RUNTIME_GID:-${RUNTIME_UID}}"

    # Ensure the target UID/GID exist so su can switch to them.
    if ! getent group  "${RUNTIME_GID}"  >/dev/null 2>&1; then
        groupadd -g "${RUNTIME_GID}" runtimegrp 2>/dev/null || true
    fi
    if ! getent passwd "${RUNTIME_UID}" >/dev/null 2>&1; then
        useradd -u "${RUNTIME_UID}" -g "${RUNTIME_GID}" \
                -m -d /home/runtime -s /bin/bash runtimeusr 2>/dev/null || true
    fi

    # Re-own writable locations so the runtime user can install/write there.
    chown -R "${RUNTIME_UID}:${RUNTIME_GID}" "${ERSAP_HOME}/lib" /work 2>/dev/null || true

    # Drop privileges and exec the requested command.
    exec su -s /bin/bash "#${RUNTIME_UID}" -- -c "$(printf ' %q' "$@")"
fi

exec "$@"
