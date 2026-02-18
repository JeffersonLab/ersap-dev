## Overview

`ersap-dev` is a Docker-based development environment for building and running
[ERSAP](https://github.com/JeffersonLab/ersap-java) data-processing actors
(C++ shared libraries) in the context of nuclear-physics data acquisition.

The image bundles four pre-built binary distributions on top of Ubuntu 24.04:

| Component | Role |
|-----------|------|
| **ERSAP** ([Java](https://github.com/JeffersonLab/ersap-java) / [C++](https://github.com/JeffersonLab/ersap-cpp)) | Data Processing Environment — loads actor plugins and drives the processing pipeline |
| **CODA / ET** | JLab CEBAF Online Data Acquisition; provides the ET ring-buffer transport layer |
| **ROOT** (CERN) | High-energy/nuclear physics data analysis framework |
| **E2SAR** | Event-to-Segment Aggregation and Reassembly library for streaming data over high-speed networks |

Three image flavours are available (built from `Dockerfile.cli`):

| Tag | Purpose |
|-----|---------|
| `slim` | Minimal runtime — no compiler toolchain |
| `dev` | Adds gcc/g++, cmake, gdb for actor development |
| `debug` | Extends `dev` with network tools (tcpdump, scapy, iproute2, …) |

A non-root `ersap` user owns `${ERSAP_HOME}/lib` so that `make install` drops
actor `.so` files directly into the path scanned by `c_dpe` — no container
restart required.

---

#### Developer workflow

##### 1. Build the dev image (once)

```bash
# Match your host UID/GID to avoid volume ownership issues:
docker build --target deploy-dev \
  --build-arg USER_UID=$(id -u) --build-arg USER_GID=$(id -g) \
  -t ersap:dev -f Dockerfile.cli .
```

##### 2. Start an interactive session with your workspace mounted

```bash
docker run --rm -it \
  -v "$PWD":/work \
  ersap:dev bash
```

Your source tree is available at `/work`.  All ERSAP/CODA/ROOT paths are
pre-configured in the environment.

##### 3. Build and install a C++ actor into `${ERSAP_HOME}/lib`

```bash
# Inside the container:
mkdir -p /work/build && cd /work/build

cmake /work \
  -DCMAKE_INSTALL_PREFIX=${ERSAP_HOME} \
  -DCMAKE_PREFIX_PATH="${ERSAP_HOME};${CODA}/common;${ROOTSYS}" \
  -DPKG_CONFIG_PATH=${PKG_CONFIG_PATH}

make -j$(nproc)
make install
# libMyActor.so is now in ${ERSAP_HOME}/lib and will be found by c_dpe
# via LD_LIBRARY_PATH immediately — no container restart needed.
```

##### 4. Run a minimal ERSAP processing session

```bash
# Terminal 1 – start ET system:
et_start -f /tmp/et_sys -v -d -n 1000 -s 2097152 -p 23911

# Terminal 2 – start ERSAP DPE with your actor:
${ERSAP_HOME}/bin/ersap-shell ${ERSAP_USER_DATA}/haidis.ersap
```

##### 5. Persistent actor installs across container runs

**Option A** – named volume mounted at `${ERSAP_HOME}/lib`:
```bash
docker run --rm -it \
  -v ersap-lib:/opt/ersap/lib \
  -v "$PWD":/work \
  ersap:dev bash
# Actors installed into ${ERSAP_HOME}/lib persist in the 'ersap-lib' volume.
```

**Option B** – install into `/work/install`, prepend to `LD_LIBRARY_PATH`:
```bash
cmake /work -DCMAKE_INSTALL_PREFIX=/work/install ...
make install
export LD_LIBRARY_PATH=/work/install/lib:$LD_LIBRARY_PATH
```

##### 6. Match host UID at runtime (advanced)

If you built with a fixed UID (the default is 1000) but need to match a
different host UID at runtime, pass `RUNTIME_UID`/`RUNTIME_GID` and run
as root:

```bash
docker run --rm -it \
  -u 0 \
  -e RUNTIME_UID=$(id -u) -e RUNTIME_GID=$(id -g) \
  -v "$PWD":/work \
  ersap:dev bash
# The entrypoint re-chowns ${ERSAP_HOME}/lib and /work, then drops to
# the requested UID before starting the shell.
```

#### Pushing the docker image to Docker Hub

```bash
docker login
docker tag ersap:dev gurjyan/ersap-dev:latest
docker push gurjyan/ersap-dev:latest
```

## License

TBD
