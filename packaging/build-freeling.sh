#!/usr/bin/env bash
# VERSION 1.7.0
#
# build-freeling.sh -- builds FreeLing 4.2 with the changes of
# FreeLing es-CL 2027, installs it into /usr/local together with the
# Chilean data of this repository, and copies everything installed into
# pkgroot/ for nfpm to package. FreeLing carries its own copies of the
# ICU and Boost libraries it was built against (bundle-libraries.sh), so an
# upgrade of the system cannot break it.
#
# PREFIX=DIR installs into another prefix than /usr/local (the generic
# Linux tarball: /opt/freeling-es-cl-2027), and RELOCATABLE=yes makes the
# run paths relative to each file ($ORIGIN), so that folder can be moved
# anywhere (bundle-libraries.sh). The packages the libraries come from are
# found with rpm (Fedora, openSUSE, the Red Hat family), dpkg (Debian,
# Ubuntu), pacman (Arch Linux) or apk (Alpine Linux, whose musl C library
# has no ldconfig cache: the libraries are looked for in /lib, /usr/lib and
# the like) or pkg (FreeBSD, whose base system in /lib and /usr/lib is no
# package and is left out), under every name a library has (on
# merged-/usr systems such as Debian 12 a package may record /lib/... while
# the file's real path is /usr/lib/...). FreeLing is built with PORTABLE=ON
# (patch-freeling.sh, change 17), so the packages run on any processor of
# their architecture.
#
# Meant for a fresh, disposable machine or container (the GitHub build):
# it runs FreeLing's own "make install", which writes into /usr/local and
# cannot be redirected (FreeLing's install step builds its dictionaries
# straight into the install prefix). Run it as root, from anywhere:
#
#   packaging/build-freeling.sh FreeLing-src-4.2.tar.gz
#
# It writes, in the repository root:
#   pkgroot/          everything FreeLing's install and the Chilean data
#                     put into /usr/local (moved out of /usr/local, which is
#                     left as it was), plus the documents
#   pkgetc/           freeling-es-cl.conf, for /etc/ld.so.conf.d/
#   pkgdeps.txt       the distribution packages the installed programs and
#                     libraries need, one per line (found from their
#                     shared-library dependencies)

set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(dirname "$here")"
tarball="$(realpath "${1:?FreeLing-src-4.2.tar.gz}")"
jobs="${JOBS:-$(nproc 2>/dev/null || sysctl -n hw.ncpu)}"
prefix="${PREFIX:-/usr/local}"
share="$prefix/share/freeling"
work="${WORK:-/tmp/freeling-build}"

# FreeLing-src-4.2.tar.gz from https://github.com/TALP-UPC/FreeLing/releases/tag/4.2
echo "f96afbdb000d7375426644fb2f25baff9a63136dddce6551ea0fd20059bfce3b  $tarball" | sha256sum -c -

rm -rf "$work" "$repo/pkgroot" "$repo/pkgetc" "$repo/pkgdeps.txt"
mkdir -p "$work"
tar -xzf "$tarball" -C "$work"
src="$work/FreeLing-4.2"
[ "${REMOVE_TARBALL:-no}" = yes ] && rm -f "$tarball"

"$here/patch-freeling.sh" "$src" "$repo/software/patches/freeling-4.2-np-classes.patch" \
    "$repo/software/patches/freeling-4.2-known-roots.patch" \
    "$repo/software/patches/freeling-4.2-tag-probabilities.patch" \
    "$repo/software/patches/freeling-4.2-ambiguous-multiwords.patch" \
    "$repo/software/patches/freeling-4.2-numbers-lemma.patch"

# What is in the prefix before the install: none of it is packaged.
mkdir -p "$prefix"
find "$prefix" -mindepth 1 \( -type f -o -type l \) | sort > "$work/before.txt"

# Build fixes 1 to 3 as flags: CMake 4 refuses the bundled dynet's
# cmake_minimum_required(2.8); GCC 15 and later diagnose errors in the
# bundled Eigen's uninstantiated templates; libfoma is K&R C, which C23
# (GCC 15's default) rejects.
cmake -S "$src" -B "$work/build" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$prefix" \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
    -DPORTABLE=ON \
    -DCMAKE_CXX_FLAGS="-Wno-template-body" \
    -DCMAKE_C_FLAGS="-std=gnu17"
make -C "$work/build" -j"$jobs"
make -C "$work/build" install
# Disk space: the build and the source are no longer needed.
rm -rf "$work/build" "$src"

# The Chilean data, over FreeLing's own files (the files and places of
# freeling_escl_deploy.py --target system), and the link for FreeLing Old.
"$here/install-data.sh" "$share"

# The library must hold the name-class change.
n=$(strings -e L "$prefix/lib/libfreeling.so" | grep -c -x -E "DictionaryClasses|FixedClasses|ClassesAtSentenceStart|SentenceStartClasses|ClassShares|keep:" || true)
# On a 32-bit system the compiler may build a short string from
# instructions, where strings cannot find it: there a missing mark is a
# note (patch-freeling.sh has checked every change in the source, and
# test-freeling.sh checks them by what they do).
bits="$(getconf LONG_BIT 2>/dev/null || echo 64)"
if [ "$n" -ne 6 ]; then
    [ "$bits" = 32 ] || { echo "libfreeling.so lacks the name-class change ($n of 6 marks)" >&2; exit 1; }
    echo "NOTE  libfreeling.so: $n of 6 marks of the name-class change among its strings (32-bit)"
fi
# and the numbers-lemma option.
if [ "$(strings "$prefix/lib/libfreeling.so" | grep -c -x "NumbersLemma" || true)" -lt 1 ]; then
    [ "$bits" = 32 ] || { echo "libfreeling.so lacks the option NumbersLemma" >&2; exit 1; }
    echo "NOTE  libfreeling.so: the option NumbersLemma not among its strings (32-bit)"
fi

# FreeLing's own copies of the ICU and Boost libraries it was built against,
# in /usr/local/lib/freeling-es-cl/, found first by every program and
# library of FreeLing (their run path), so that an upgrade of the system
# cannot break it; the package then needs no ICU or Boost package.
"$here/bundle-libraries.sh" "$prefix"

# The distribution packages that provide the shared libraries the
# programs and libraries need, other than those installed here.
find "$prefix" -mindepth 1 \( -type f -o -type l \) | sort > "$work/after.txt"
comm -13 "$work/before.txt" "$work/after.txt" > "$work/new.txt"
own="$(grep -E '/lib/(freeling-es-cl/)?[^/]*\.so' "$work/new.txt" | xargs -r -n1 basename | sort -u)"
needed="$(grep -v '/share/' "$work/new.txt" | while read -r f; do
        [ -f "$f" ] && [ ! -L "$f" ] && file -b "$f" | grep -q '^ELF' && readelf -d "$f"
    done | sed -n 's/.*NEEDED.*\[\(.*\)\]/\1/p' | sort -u)"
# The package that holds a library, tried under the path ldconfig gives,
# its real path, and each with /usr added or taken away.
apk_owner() {   # Alpine Linux: the package that holds a file, and its version
    apk info -W "$1" 2>/dev/null | sed -n 's/.* is owned by //p' | head -1
}
system_library() {   # where the system keeps a library, by its soname
    local p
    p="$(ldconfig -p 2>/dev/null | awk -v l="$1" '$1 == l {print $NF; exit}')"
    if [ -z "$p" ]; then
        # The musl C library (Alpine Linux) has no ldconfig cache
        for d in /lib /usr/lib /usr/local/lib /lib64 /usr/lib64; do
            [ -e "$d/$1" ] && { p="$d/$1"; break; }
        done
    fi
    printf '%s' "$p"
}
owner_of() {
    local p cands=()
    for p in "$1" "$(realpath "$1")"; do
        cands+=("$p")
        case "$p" in
            /usr/*) cands+=("${p#/usr}") ;;
            *) cands+=("/usr$p") ;;
        esac
    done
    for p in "${cands[@]}"; do
        if command -v pacman >/dev/null 2>&1 && pacman -Qoq "$p" >/dev/null 2>&1; then
            pacman -Qoq "$p"; return 0
        elif command -v rpm >/dev/null 2>&1 && rpm -qf "$p" >/dev/null 2>&1; then
            rpm -qf --qf '%{NAME}\n' "$p" | head -1; return 0
        elif command -v dpkg >/dev/null 2>&1 && dpkg -S "$p" >/dev/null 2>&1; then
            dpkg -S "$p" | head -1 | cut -d: -f1; return 0
        elif command -v apk >/dev/null 2>&1 && [ -n "$(apk_owner "$p")" ]; then
            apk_owner "$p" | sed -E 's/-[0-9][^-]*-r[0-9]+$//'; return 0
        elif [ "$(uname -s)" = FreeBSD ] && pkg which -q "$p" >/dev/null 2>&1; then
            pkg which -q "$p" | head -1 | sed 's/-[^-]*$//'; return 0
        fi
    done
    return 1
}
: > "$repo/pkgdeps.txt"
for lib in $needed; do
    grep -qx "$lib" <<<"$own" && continue
    path="$(system_library "$lib")"
    [ -n "$path" ] || { echo "no system library for $lib" >&2; exit 1; }
    # FreeBSD's base system (/lib, /usr/lib) is not made of packages
    if [ "$(uname -s)" = FreeBSD ]; then case "$path" in /lib/*|/usr/lib/*) continue ;; esac; fi
    owner_of "$path" || { echo "no package holds $path" >&2; exit 1; }
done | sort -u >> "$repo/pkgdeps.txt"
echo "dependencies:"
sed 's/^/  /' "$repo/pkgdeps.txt"
[ -s "$repo/pkgdeps.txt" ] || [ "$(uname -s)" = FreeBSD ] || { echo "no dependencies found" >&2; exit 1; }

# Everything the install added, moved into pkgroot/.
mkdir -p "$repo/pkgroot" "$repo/pkgetc"
tar -cf - -T "$work/new.txt" --remove-files | tar -xf - -C "$repo/pkgroot"
echo "$prefix/lib" > "$repo/pkgetc/freeling-es-cl.conf"
docs="$repo/pkgroot$prefix/share/doc/freeling-es-cl"
mkdir -p "$docs"
cp "$repo/README.md" "$repo/LICENSE" "$repo/BUILD-REPORT.md" "$repo/CHANGELOG.tsv" "$docs/"
echo "packaged: $(wc -l < "$work/new.txt") files, $(du -sh "$repo/pkgroot" | cut -f1)"
