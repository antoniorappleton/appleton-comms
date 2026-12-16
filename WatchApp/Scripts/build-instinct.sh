#!/bin/bash
# Compila a app do relógio para o Instinct 3 (árvore de memória baixa l/) a partir da cópia de
# trabalho, incluindo alterações ainda não guardadas no git.
#
# Uso (a partir de qualquer pasta):
#   WatchApp/Scripts/build-instinct.sh <saída.prg> [aparelho]   instalação por cabo / simulador
#   WatchApp/Scripts/build-instinct.sh <saída.iq>                pacote para a loja
#   WatchApp/Scripts/build-instinct.sh <saída.prg> test          testes unitários (monkeydo /t)
#
# O .prg usa a configuração local (com os auxiliares de teste e as definições de programador).
# O .iq da loja usa a configuração prod do projeto original (dist, -lm e versioning prod): sem
# logs, sem testDebug, sem as funções de teste (seedUiData escreve dados falsos) e sem o grupo
# de definições de programador (traits/dev).
# Variáveis: DEVELOPER_KEY (por omissão Desktop/Garmin/developer_key). A chave nunca vai para o git.
set -euo pipefail
wa="$(cd "$(dirname "$0")/.." && pwd)"
out="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
device="${2:-instinct3solar45mm}"
sdk="$(tr -d '\r\n' < "$APPDATA/Garmin/ConnectIQ/current-sdk.cfg")"
key="${DEVELOPER_KEY:-$USERPROFILE/Desktop/Garmin/developer_key}"
[ -f "$key" ] || { echo "Chave de programador não encontrada: $key" >&2; exit 1; }

# Os scripts Python chamam python3; no Windows, o python3 da Microsoft Store não serve.
shim="$(mktemp -d)"
printf '#!/bin/bash\nexec /c/Python314/python "$@"\n' > "$shim/python3"
chmod +x "$shim/python3"
export PATH="$shim:$PATH"

cd "$wa"
restore() {
    # os scripts reescrevem jungle/dist (com CRLF no Windows): volta a versão do git
    git checkout -- jungle/dist 2>/dev/null || true
    [ -f "$shim/made-build" ] && rm -rf build
    if [ -f "$shim/app.jungle.bak" ]; then
        cp "$shim/app.jungle.bak" jungle/type/app.jungle
        rm -f jungle/type/manifest-instinct3.xml
    fi
    rm -rf "$shim"
}
trap restore EXIT

# l/ a partir do HEAD, com a cópia de trabalho por cima; depois os textos embutidos outra vez.
rm -rf l && mkdir -p l
git archive HEAD | tar -x -C l
cp -pR source resources traits l/
[ -d local ] && cp -pR local l/ 2>/dev/null || true
for variant in local beta prod; do
    python3 Scripts/generate_low_memory_jungle.py --root . --derive-from "jungle/dist/$variant.jungle" >/dev/null
done
python3 Scripts/inline_rez_strings.py --language eng --output l >/dev/null

common="jungle/dist/local.jungle;local/lang-resources.jungle;jungle/generated/device-id.jungle;jungle/dist/local-lm.jungle;jungle/shared/shared.jungle;x.jungle"
if [[ "$out" == *.iq ]]; then
    # só o instinct3solar45mm (a exportação para os 212 aparelhos falha no SDK 9.3)
    # a versão prod usa a constante sourceVersion, que o build-all gera em build/source
    if [ ! -d build ]; then
        touch "$shim/made-build"
        version="$(git rev-list --count HEAD)-$(git describe --match 736fd2e --dirty --always | sed 's/dirty/?/g')"
        mkdir -p build/source build/resources
        sed "s/__SOURCE_VERSION__/$version/g" local/source/SourceVersion.mc-template > build/source/SourceVersion.mc
        sed "s/__SOURCE_VERSION__/$version/g" local/resources/sourceVersion.xml-template > build/resources/sourceVersion.xml
    fi
    cp jungle/type/app.jungle "$shim/app.jungle.bak"
    cp bin/export/app-instinct3.jungle jungle/type/app.jungle
    cp bin/export/manifest-instinct3.xml jungle/type/manifest-instinct3.xml
    java -Xms1g -Dfile.encoding=UTF-8 -jar "$sdk/bin/monkeybrains.jar" -o "$out" \
        -f "jungle/type/app.jungle;jungle/dist/prod.jungle;local/lang-resources.jungle;jungle/generated/device-id.jungle;jungle/dist/prod-lm.jungle;jungle/versioning/prod.jungle;jungle/shared/shared.jungle;x.jungle" \
        -y "$key" -e -r -l 3 --warn
elif [[ "$device" == "test" ]]; then
    java -Xms1g -Dfile.encoding=UTF-8 -jar "$sdk/bin/monkeybrains.jar" -o "$out" \
        -f "jungle/type/app.jungle;jungle/versioning/local.jungle;$common" -y "$key" -d instinct3solar45mm -t -l 3 --warn
else
    java -Xms1g -Dfile.encoding=UTF-8 -jar "$sdk/bin/monkeybrains.jar" -o "$out" \
        -f "jungle/type/app.jungle;jungle/versioning/local.jungle;$common" -y "$key" -d "$device" -r -l 3 --warn
fi
echo "COMPILADO: $out"
