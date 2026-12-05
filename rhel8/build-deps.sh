#!/bin/bash
# Build dnf5's private dependencies for RHEL 8 (newer than the system ones, which stay untouched).
# They are installed into a staging root ($STAGE$PREFIX); the RPM later ships them in $PREFIX.
#   rhel8/build-deps.sh [all|fmt|sqlite|libsolv|librepo|sdbus|json-c|toml11]
set -euo pipefail
source /opt/rh/gcc-toolset-14/enable
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/env.sh"
J=${J:-$(nproc)}
COMMON=(-DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_INSTALL_PREFIX=$PREFIX -DCMAKE_INSTALL_LIBDIR=lib64
        -DCMAKE_INSTALL_RPATH=$PREFIX/lib64 -DCMAKE_SKIP_INSTALL_RPATH=OFF
        -DCMAKE_EXE_LINKER_FLAGS=-Wl,--disable-new-dtags -DCMAKE_SHARED_LINKER_FLAGS=-Wl,--disable-new-dtags)
step() { echo "=== $1"; }
only=${1:-all}
want() { [[ $only == all || $only == "$1" ]]; }
fetch() {  # fetch <dir> <git url> <tag>
    [[ -d $DEPS_SRC/$1 ]] || git -c advice.detachedHead=false clone -q --depth 1 -b "$3" "$2" "$DEPS_SRC/$1"
}
cmake_build() {  # cmake_build <name> <cmake args...>
    local name=$1; shift
    cmake -S $DEPS_SRC/$name -B $DEPS_BUILD/$name -G Ninja "${COMMON[@]}" "$@" >/dev/null
    ninja -C $DEPS_BUILD/$name -j$J >/dev/null
    DESTDIR=$STAGE ninja -C $DEPS_BUILD/$name install >/dev/null
}
mkdir -p $DEPS_SRC $DEPS_BUILD $STAGE

if want fmt; then
    step fmt; fetch fmt https://github.com/fmtlib/fmt.git $FMT_TAG
    cmake_build fmt -DBUILD_SHARED_LIBS=ON -DFMT_TEST=OFF -DFMT_DOC=OFF
fi

if want sqlite; then
    step sqlite
    d=$DEPS_SRC/sqlite-autoconf-$SQLITE_VER
    if [[ ! -d $d ]]; then
        curl -sSfL -o $d.tar.gz https://www.sqlite.org/$SQLITE_YEAR/sqlite-autoconf-$SQLITE_VER.tar.gz
        tar -C $DEPS_SRC -xf $d.tar.gz
    fi
    mkdir -p $DEPS_BUILD/sqlite; cd $DEPS_BUILD/sqlite
    CFLAGS="-O2 -g -DSQLITE_ENABLE_COLUMN_METADATA=1 -DSQLITE_SECURE_DELETE=1 -DSQLITE_ENABLE_UNLOCK_NOTIFY=1 -DSQLITE_ENABLE_DBSTAT_VTAB=1" \
    LDFLAGS="-Wl,-rpath,$PREFIX/lib64 -Wl,--disable-new-dtags" \
        $d/configure --prefix=$PREFIX --libdir=$PREFIX/lib64 --disable-static --enable-threadsafe --soname=legacy >/dev/null
    make -j$J >/dev/null
    make install DESTDIR=$STAGE >/dev/null
fi

if want libsolv; then
    step libsolv; fetch libsolv https://github.com/openSUSE/libsolv.git $LIBSOLV_TAG
    cmake_build libsolv -DFEDORA=1 -DENABLE_STATIC=OFF -DDISABLE_SHARED=OFF \
        -DENABLE_RPMDB=ON -DENABLE_RPMDB_BYRPMHEADER=ON -DENABLE_RPMDB_LIBRPM=ON -DENABLE_RPMPKG_LIBRPM=ON \
        -DENABLE_RPMMD=ON -DENABLE_COMPS=ON -DENABLE_APPDATA=ON -DUSE_VENDORDIRS=ON -DWITH_LIBXML2=ON \
        -DENABLE_LZMA_COMPRESSION=ON -DENABLE_BZIP2_COMPRESSION=ON -DENABLE_ZSTD_COMPRESSION=ON \
        -DENABLE_ZCHUNK_COMPRESSION=ON -DWITH_SYSTEM_ZCHUNK=ON -DENABLE_COMPLEX_DEPS=ON \
        -DENABLE_PERL=OFF -DENABLE_RUBY=OFF -DENABLE_PYTHON=OFF -DENABLE_TCL=OFF
fi

if want librepo; then
    step librepo; fetch librepo https://github.com/rpm-software-management/librepo.git $LIBREPO_TAG
    # glib 2.56 on RHEL 8 (librepo wants 2.66 for GUri)
    git -C $DEPS_SRC/librepo apply --check $HERE/patches/librepo-glib-2.56.patch 2>/dev/null &&
        git -C $DEPS_SRC/librepo apply $HERE/patches/librepo-glib-2.56.patch
    cmake_build librepo -DENABLE_TESTS=OFF -DENABLE_DOCS=OFF -DENABLE_EXAMPLES=OFF -DENABLE_PYTHON=OFF \
        -DUSE_GPGME=ON -DWITH_ZCHUNK=ON -DENABLE_SELINUX=ON
fi

if want sdbus; then
    step sdbus-c++; fetch sdbus-cpp https://github.com/Kistler-Group/sdbus-cpp.git $SDBUS_TAG
    cmake_build sdbus-cpp -DBUILD_SHARED_LIBS=ON -DSDBUSCPP_BUILD_DOCS=OFF -DSDBUSCPP_BUILD_TESTS=OFF \
        -DSDBUSCPP_BUILD_CODEGEN=OFF -DSDBUSCPP_BUILD_EXAMPLES=OFF
fi

if want json-c; then
    step json-c; fetch json-c https://github.com/json-c/json-c.git $JSONC_TAG
    cmake_build json-c -DBUILD_SHARED_LIBS=ON -DBUILD_STATIC_LIBS=OFF -DBUILD_TESTING=OFF -DBUILD_APPS=OFF \
        -DDISABLE_EXTRA_LIBS=ON
fi

if want toml11; then
    step toml11; fetch toml11 https://github.com/ToruNiina/toml11.git $TOML11_TAG
    cmake_build toml11 -DTOML11_PRECOMPILE=OFF -DTOML11_BUILD_TESTS=OFF
fi

# pkg-config files in the staging root point into it (system .pc files must stay as they are,
# so PKG_CONFIG_SYSROOT_DIR is not an option)
for pc in $STAGE$PREFIX/lib64/pkgconfig/*.pc; do
    grep -q "$STAGE" "$pc" || sed -i "s|$PREFIX|$STAGE$PREFIX|g" "$pc"
done
echo "=== done"
