# dnf5 for RHEL 8, beside dnf4. Binary package of the staging root that rhel8/build-deps.sh and
# rhel8/build-dnf5.sh produce; build it with rhel8/package.sh.
#
# dnf5 and its newer private libraries (libsolv, librepo, sqlite, fmt, json-c, sdbus-c++) live in
# /opt/dnf5; /usr/bin/dnf5 links there. The system libraries and dnf4 stay as they are: the
# private sonames are neither provided nor required, and dnf4's files (/etc/dnf/dnf.conf, ...)
# are not shipped.

%global prefix5 /opt/dnf5
%global debug_package %{nil}
%global __provides_exclude_from ^%{prefix5}/.*$
%global __requires_exclude ^(libdnf5|libdnf5-cli|libsolv|libsolvext|librepo|libsqlite3|libfmt|libjson-c|libsdbus-c\\+\\+)\\.so.*$

Name:           dnf5
Version:        %{dnf5_version}
Release:        3.rhel8%{?dist}
Summary:        Command-line package manager (dnf5) for RHEL 8, installed beside dnf
License:        GPL-2.0-or-later AND LGPL-2.1-or-later AND BSD-3-Clause AND MIT AND blessing
URL:            https://github.com/eelgaev/dnf5
ExclusiveOS:    linux

Requires:       rpm-libs >= 4.14.3
Requires:       dnf-data

%description
dnf5 %{version} built for RHEL 8 with gcc-toolset-14 against the system rpm 4.14. It runs from
%{prefix5} with its own copies of the newer libraries it needs; /usr/bin/dnf5 starts it. It reads
the same configuration and repositories as dnf (/etc/dnf/dnf.conf, /etc/yum.repos.d) and keeps
its own state in /usr/lib/sysimage/libdnf5 and cache in /var/cache/libdnf5.

%prep

%build

%install
cp -a %{stage}/. %{buildroot}/
cd %{buildroot}
# dnf4 owns it
rm -f etc/dnf/dnf.conf
# Fedora ships the local plugin (keeps every downloaded package in a local repo) as an opt-in
# subpackage; here it is one package, so ship it off
sed -i 's/^enabled = host-only$/enabled = 0/' etc/dnf/libdnf5-plugins/local.conf
grep -qx 'enabled = 0' etc/dnf/libdnf5-plugins/local.conf
# build-only files of the private libraries
rm -rf .%{prefix5}/include .%{prefix5}/lib64/pkgconfig .%{prefix5}/lib64/cmake .%{prefix5}/share/cmake \
       .%{prefix5}/share/man .%{prefix5}/lib64/*.a
find .%{prefix5}/lib64 -maxdepth 1 -name '*.so' -type l -delete
# libsolv and sqlite command-line tools
find .%{prefix5}/bin -type f ! -name dnf5 ! -name dnf-automatic -delete
# systemd only reads units from its own directories; the dnf-automatic.* names belong to dnf4
mv .%{prefix5}/lib/systemd/system/dnf5-automatic.service .%{prefix5}/lib/systemd/system/dnf5-automatic.timer \
   usr/lib/systemd/system/
rm -rf .%{prefix5}/lib/systemd
rmdir .%{prefix5}/lib 2>/dev/null || :
mkdir -p usr/bin
ln -s %{prefix5}/bin/dnf5 usr/bin/dnf5
mkdir -p usr/lib/sysimage/libdnf5 var/cache/libdnf5

%files
%{_bindir}/dnf5
%dir %{prefix5}
%{prefix5}/bin
%{prefix5}/lib64
%{prefix5}/share
%dir %{_sysconfdir}/dnf/dnf5-aliases.d
%{_sysconfdir}/dnf/dnf5-aliases.d/README
%dir %{_sysconfdir}/dnf/libdnf5-plugins
%config(noreplace) %{_sysconfdir}/dnf/libdnf5-plugins/*.conf
%{_unitdir}/dnf5-*.service
%{_unitdir}/dnf5-*.timer
%{_tmpfilesdir}/libdnf5.conf
%{_datadir}/bash-completion/completions/dnf5
%dir /usr/lib/sysimage
%dir /usr/lib/sysimage/libdnf5
%dir %{_localstatedir}/cache/libdnf5
