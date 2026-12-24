#!/bin/sh
set -eu
installer=$PWD/scripts/install.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
unset TEXINPUTS
export TEXMFHOME="$tmp/personal tree"
mkdir -p "$TEXMFHOME/tex/latex/impe"
touch "$TEXMFHOME/tex/latex/impe/impereport.cls"
sh "$installer"
test "$(kpsewhich impebook.cls)" = "$TEXMFHOME/tex/latex/impe/impebook.cls"
test -f "$TEXMFHOME/tex/latex/impe/beamerthemeClean.sty"
test ! -e "$TEXMFHOME/tex/latex/impe/impereport.cls"
for component in '' color font inner outer; do
    file="beamer${component}themeYing.sty"
    test "$(kpsewhich "$file")" = "$TEXMFHOME/tex/latex/impe/$file"
done

# Fail only one required copy, even when running as root.
mkdir bin
export real_cp=$(command -v cp)
cat >bin/cp <<'EOF'
#!/bin/sh
case "$2" in
    */impebook.cls) exit 1 ;;
esac
exec "$real_cp" "$@"
EOF
chmod +x bin/cp
if PATH="$tmp/bin:$PATH" sh "$installer" "$tmp/explicit tree" >output 2>&1; then
    exit 1
fi
grep -F 'Failed to copy' output | grep -F "$tmp/explicit tree/tex/latex/impe/impebook.cls"
! grep -F 'Installation complete' output
