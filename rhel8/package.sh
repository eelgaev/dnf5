#!/bin/bash
# Build everything and the binary RPM: rhel8/package.sh  ->  build-rhel8/rpms/ppc64le/dnf5-*.rpm
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/env.sh"
[[ ${SKIP_BUILD:-0} == 1 ]] || { "$HERE/build-deps.sh"; "$HERE/build-dnf5.sh"; }
version=$(sed -n 's/^%global project_version_\(prime\|major\|minor\|micro\) //p' "$TOP/dnf5.spec" | paste -sd.)
rpmbuild -bb "$HERE/dnf5-rhel8.spec" \
    --define "_topdir $WORK/rpmbuild" --define "_rpmdir $WORK/rpms" \
    --define "stage $STAGE" --define "dnf5_version $version"
ls -l "$WORK"/rpms/*/dnf5-*.rpm
