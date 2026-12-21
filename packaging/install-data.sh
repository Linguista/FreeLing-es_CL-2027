#!/usr/bin/env bash
# VERSION 1.5.0
#
# install-data.sh -- puts FreeLing es-CL 2027's data into an installed
# FreeLing 4.2: the 28 Chilean files over FreeLing's own (es/afixos.dat,
# FreeLing's affix rules with the clitic rules restricted;
# es/afixos-chilean-prefixes.dat, the same with the Chilean prefixes split
# off, read only when asked for with --fafx; the informal and 19th-century
# dictionaries; the four configs, one per kind of text, with their user
# maps and CoNLL columns file; and the stand-in tokens, among them),
# FreeLing's Chilean city list removed (the Chilean cities.dat merges it),
# and es/locucions.dat, the multiword file FreeLing Old reads, made a link
# to es-cl/locucions.dat.
# build-freeling.sh (Linux packages) and the macOS and Windows jobs of
# .github/workflows/packages.yml run it. On Windows (MSYS2), where the
# package is a zip and a zip holds no symbolic links, es/locucions.dat is a
# copy of es-cl/locucions.dat instead of a link.
#
# Usage: packaging/install-data.sh SHARE
#   SHARE  FreeLing's installed data folder, e.g. /usr/local/share/freeling

set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(dirname "$here")"
share="${1:?the installed FreeLing data folder, e.g. /usr/local/share/freeling}"
[ -d "$share/es/es-cl" ] && [ -d "$share/config" ] || { echo "install-data.sh: $share is not FreeLing's data folder" >&2; exit 1; }

files="es/es-cl/dicc.src es/es-cl/informal/dicc.src es/es-cl/19th-century/dicc.src es/es-cl/19th-century/probabilitats.dat
es/es-cl/19th-century/locucions.dat es/es-cl/probabilitats.dat
es/es-cl/locucions.dat es/es-cl/tagset.dat es/es-cl/np.dat es/es-cl/np-speech.dat
es/es-cl/quantities.dat es/es-cl/stand-ins.tsv common/nec/cities.dat es/nerc/data/gazLOC-c.dat
es/nerc/data/gazPER-c.dat es/nerc/data/gazPER-p.dat es/nerc/nec/nec-ab-poor1.dat
es/afixos.dat es/afixos-chilean-prefixes.dat es/es-cl/usermap/es-cl.dat es/es-cl/usermap/es-cl-informal.dat
es/es-cl/usermap/es-cl-speech.dat es/es-cl/usermap/es-cl-19th-century.dat
config/es-cl.cfg config/es-cl-informal.cfg config/es-cl-speech.cfg config/es-cl-19th-century.cfg
config/es-cl-conll-columns.cfg"
n=0
for f in $files; do
    mkdir -p "$(dirname "$share/$f")"
    cp "$repo/data/$f" "$share/$f"
    chmod 644 "$share/$f"
    n=$((n + 1))
done
rm -f "$share/common/nec/cities-CL.dat"
rm -f "$share/es/locucions.dat"
case "$(uname -s)" in
    MINGW*|MSYS*)
        cp "$share/es/es-cl/locucions.dat" "$share/es/locucions.dat"
        how="a copy of es-cl/locucions.dat" ;;
    *)
        ln -s es-cl/locucions.dat "$share/es/locucions.dat"
        how="-> es-cl/locucions.dat" ;;
esac
echo "install-data.sh: $n Chilean files in $share; es/locucions.dat $how"
