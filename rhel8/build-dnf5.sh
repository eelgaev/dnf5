#!/bin/bash
# Build dnf5 for RHEL 8 against the private dependencies (rhel8/build-deps.sh) and the system
# rpm 4.14, and install it into the staging root.
set -euo pipefail
source /opt/rh/gcc-toolset-14/enable
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/env.sh"
B=$WORK/dnf5
S=$STAGE$PREFIX
export PKG_CONFIG_PATH=$S/lib64/pkgconfig
LDF="-L$S/lib64 -Wl,-rpath-link,$S/lib64 -Wl,--disable-new-dtags"
if [[ ! -f $B/build.ninja ]]; then
    # -isystem: the private headers win over the system fmt 6, libsolv 0.7.20, json-c 0.13
    # and toml11 3 headers in /usr/include
    cmake -S $TOP -B $B -G Ninja \
        -DCMAKE_BUILD_TYPE=RelWithDebInfo \
        -DCMAKE_C_FLAGS="-isystem $S/include" -DCMAKE_CXX_FLAGS="-isystem $S/include" \
        -DCMAKE_EXE_LINKER_FLAGS="$LDF" -DCMAKE_SHARED_LINKER_FLAGS="$LDF" -DCMAKE_MODULE_LINKER_FLAGS="$LDF" \
        -DCMAKE_PREFIX_PATH=$S \
        -DCMAKE_INSTALL_PREFIX=$PREFIX -DCMAKE_INSTALL_LIBDIR=lib64 \
        -DCMAKE_INSTALL_SYSCONFDIR=/etc -DCMAKE_INSTALL_LOCALSTATEDIR=/var \
        -DCMAKE_INSTALL_RPATH=$PREFIX/lib64 -DCMAKE_SKIP_INSTALL_RPATH=OFF \
        -DWITH_DNF5_OBSOLETES_DNF=OFF \
        -DWITH_DNF5DAEMON_CLIENT=OFF -DWITH_DNF5DAEMON_SERVER=OFF \
        -DWITH_PLUGIN_MANIFEST=OFF -DWITH_PLUGIN_APPSTREAM=OFF -DWITH_PLUGIN_RHSM_CONTAINER=OFF \
        -DWITH_PYTHON_PLUGINS_LOADER=OFF -DWITH_PYTHON3=OFF -DWITH_PERL5=OFF -DWITH_RUBY=OFF -DWITH_GO=OFF \
        -DWITH_TESTS=OFF -DWITH_MAN=OFF -DWITH_HTML=OFF "$@"
fi
ninja -C $B -j$J
DESTDIR=$STAGE ninja -C $B install >/dev/null
echo "=== dnf5 installed into $STAGE"
