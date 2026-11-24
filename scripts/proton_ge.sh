#!/usr/bin/env bash
# Descarga la última versión de GE-Proton desde su proyecto oficial, verifica la suma SHA-512
# y la instala para Steam. No necesita sudo. Steam la ve al reiniciarse.
set -eu
DEST="$HOME/.local/share/Steam/compatibilitytools.d"
TMP="$(mktemp -d "${1:-/tmp}/ge-proton.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"
curl -fsSL https://api.github.com/repos/GloriousEggroll/proton-ge-custom/releases/latest -o rel.json
read -r TAG URLT URLS < <(python3 -I -c '
import json,platform
r=json.load(open("rel.json"))
a={x["name"]:x["browser_download_url"] for x in r["assets"]}
arq=platform.machine()
t=[n for n in a if n.endswith(".tar.gz") and arq in n][0]
s=[n for n in a if n.endswith(".sha512sum") and arq in n][0]
print(r["tag_name"],a[t],a[s])')
echo "Versión: $TAG"
if [ -d "$DEST/$TAG" ]; then echo "Ya instalada."; exit 0; fi
curl -fsSL "$URLS" -o sum.txt
curl -fsSL "$URLT" -o "$TAG.tar.gz"
python3 -I -c '
import hashlib,sys
h=hashlib.sha512()
with open(sys.argv[1],"rb") as f:
    for b in iter(lambda:f.read(1<<20),b""): h.update(b)
e=open("sum.txt").read().split()[0]
print("sha512 OK" if h.hexdigest()==e else "FALLO")
sys.exit(0 if h.hexdigest()==e else 1)' "$TAG.tar.gz"
# Solo se acepta un archivo con una única carpeta raíz y sin rutas que se salgan de ella
RAIZ=$(tar -tzf "$TAG.tar.gz" | cut -d/ -f1 | sort -u)
if [ "$(echo "$RAIZ" | wc -l)" != 1 ] || [ "$RAIZ" = ".." ] || tar -tzf "$TAG.tar.gz" | grep -qE '(^/|(^|/)\.\.(/|$))'; then echo "Contenido inesperado en el archivo"; exit 1; fi
mkdir -p extraido "$DEST"
tar -xzf "$TAG.tar.gz" --no-same-owner -C extraido
mv "extraido/$RAIZ" "$DEST/$TAG"
du -sh "$DEST/$TAG"
echo "Instalada en $DEST/$TAG"
