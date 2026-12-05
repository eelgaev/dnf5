# Shared settings of the RHEL 8 build scripts.
PREFIX=${PREFIX:-/opt/dnf5}                              # private root dnf5 runs from
TOP=${TOP:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}
WORK=${WORK:-$TOP/build-rhel8}
DEPS_SRC=${DEPS_SRC:-$WORK/deps-src}
DEPS_BUILD=${DEPS_BUILD:-$WORK/deps-build}
STAGE=${STAGE:-$WORK/stage}                              # DESTDIR of every install
J=${J:-$(nproc)}

FMT_TAG=12.2.1
SQLITE_VER=3500400
SQLITE_YEAR=2025
LIBSOLV_TAG=0.7.41
LIBREPO_TAG=1.22.1
SDBUS_TAG=v2.4.0
JSONC_TAG=json-c-0.18-20240915
TOML11_TAG=v4.4.0
