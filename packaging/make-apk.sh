#!/usr/bin/env bash
# VERSION 1.1.0
#
# make-apk.sh -- makes the Alpine Linux package of FreeLing es-CL 2027
# with Alpine's own abuild, from what build-freeling.sh left in the
# repository (pkgroot/ and pkgdeps.txt), built with
# PREFIX=/opt/freeling-es-cl-2027 RELOCATABLE=yes: everything in
# /opt/freeling-es-cl-2027, with FreeLing's own ICU and Boost found
# relative to each file, so nothing is registered with the system (musl has
# no ldconfig cache), and a two-line script for each of its programs in
# /usr/local/bin (on every shell's PATH on Alpine), which runs the program
# in /opt by its full path: a symbolic link would not do, since FreeLing's
# analyze finds its data from the folder it is run from. Run as root in an
# Alpine container; abuild itself
# runs as an ordinary user, "builder", made here. Packages made by nfpm are
# refused by Alpine's apk ("package file format error"), hence abuild.
#
# THE SIGNING KEY. With APK_PRIVATE_KEY set (the private key in PEM form,
# which the workflow takes from the repository secret of that name), the
# package is signed with that permanent key, under the name
# linguista-freeling-es-cl.rsa (APK_KEY_NAME to change it): the public key
# a user puts once in /etc/apk/keys/ is then good for every release. When
# packaging/linguista-freeling-es-cl.rsa.pub is in the repository, the key
# of the secret must be its private half, or nothing is made. Without
# APK_PRIVATE_KEY a key is made for this build alone (builder-XXXXXXXX.rsa),
# and said so; such a package is installed with apk add --allow-untrusted.
# Either way the public half is left beside the package, under the name apk
# looks for.
#
#   make-apk.sh RELEASE ARCH OUTDIR
#   APK_WORK=/mnt make-apk.sh RELEASE ARCH OUTDIR
#
# RELEASE is apk's package release, a number; ARCH is x86_64 or aarch64.
# The package is named freeling-es-cl-alpine-4.2.0-rRELEASE-ARCH.apk, since
# Alpine's own names carry no architecture and both are attached to the
# same release.
set -euo pipefail
rel="$1"; arch="$2"; out="$3"
repo="$(cd "$(dirname "$0")/.." && pwd)"
ver=4.2.0
[ -d "$repo/pkgroot/opt/freeling-es-cl-2027" ] || { echo "make-apk.sh: $repo/pkgroot/opt/freeling-es-cl-2027 is not there (build-freeling.sh with PREFIX=/opt/freeling-es-cl-2027 RELOCATABLE=yes first)"; exit 1; }
[ -s "$repo/pkgdeps.txt" ] || { echo "make-apk.sh: $repo/pkgdeps.txt is missing or empty"; exit 1; }
mkdir -p "$out"
apk add -q abuild openssl
id builder >/dev/null 2>&1 || { adduser -D builder; addgroup builder abuild; }
keyname="${APK_KEY_NAME:-linguista-freeling-es-cl.rsa}"
if [ -n "${APK_PRIVATE_KEY:-}" ]; then
    mkdir -p /home/builder/.abuild
    key="/home/builder/.abuild/$keyname"
    ( umask 077; printf '%s\n' "$APK_PRIVATE_KEY" | tr -d '\r' > "$key" )
    if ! grep -q "BEGIN .*PRIVATE KEY" "$key"; then
        echo "APK_PRIVATE_KEY has no -----BEGIN PRIVATE KEY----- line: paste the whole private key into the secret, its first and last lines included"
        exit 1
    fi
    openssl pkey -in "$key" -pubout -out "$key.pub" 2>/dev/null || { echo "APK_PRIVATE_KEY is not a private key OpenSSL can read"; exit 1; }
    published="$repo/packaging/$keyname.pub"
    if [ -f "$published" ]; then
        if ! cmp -s <(openssl pkey -pubin -in "$published" -outform DER) <(openssl pkey -pubin -in "$key.pub" -outform DER); then
            echo "The key of APK_PRIVATE_KEY is not the private half of $published: nothing is made"
            exit 1
        fi
        echo "signing key: $keyname (the permanent key, matching packaging/$keyname.pub)"
    else
        echo "signing key: $keyname (the permanent key; packaging/$keyname.pub is not in the repository to check it against)"
    fi
    echo "PACKAGER_PRIVKEY=\"$key\"" > /home/builder/.abuild/abuild.conf
    chown -R builder /home/builder/.abuild
else
    su builder -c "abuild-keygen -a -n -q" >/dev/null 2>&1 || su builder -c "abuild-keygen -a -n"
    key="$(ls /home/builder/.abuild/*.rsa | head -1)"
    echo "signing key: $(basename "$key"), made for this build alone (no APK_PRIVATE_KEY): install with apk add --allow-untrusted"
fi
cp "$key.pub" /etc/apk/keys/
cp "$key.pub" "$out/"
work="${APK_WORK:-/tmp}/apkbuild"; dest="${APK_WORK:-/tmp}/apkrepo"
rm -rf "$work" "$dest"; mkdir -p "$work/freeling-es-cl" "$dest"; chown builder "$work" "$dest"
cat > "$work/freeling-es-cl/APKBUILD" <<APK
pkgname=freeling-es-cl
pkgver=$ver
pkgrel=$rel
pkgdesc="FreeLing 4.2 for Chilean Spanish (FreeLing es-CL 2027), with its own ICU and Boost, in /opt/freeling-es-cl-2027"
url="https://github.com/Linguista/FreeLing-es_CL-2027"
arch="$arch"
license="AGPL-3.0-or-later"
depends="$(tr '\n' ' ' < "$repo/pkgdeps.txt")"
options="!check !strip !tracedeps !fhs"
source=""
package() {
	mkdir -p "\$pkgdir/usr/local/bin"
	cp -a "$repo/pkgroot/." "\$pkgdir/"
	for f in "\$pkgdir"/opt/freeling-es-cl-2027/bin/*; do
		n="\$(basename "\$f")"
		[ -f "\$f" ] && [ -x "\$f" ] && [ "\$n" != fl_initialize ] || continue
		printf '#!/bin/sh\nexec /opt/freeling-es-cl-2027/bin/%s "\$@"\n' "\$n" > "\$pkgdir/usr/local/bin/\$n"
		chmod 0755 "\$pkgdir/usr/local/bin/\$n"
	done
}
APK
chown -R builder "$work/freeling-es-cl"
su builder -c "cd '$work/freeling-es-cl' && REPODEST='$dest' abuild -d rootpkg"
f="$(find "$dest" -name "freeling-es-cl-$ver-r$rel.apk" | head -1)"
[ -n "$f" ] || { echo "make-apk.sh: abuild made no freeling-es-cl-$ver-r$rel.apk"; find "$dest"; exit 1; }
cp "$f" "$out/freeling-es-cl-alpine-$ver-r$rel-$arch.apk"
ls -l "$out"
