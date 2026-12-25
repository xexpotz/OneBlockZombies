#!/bin/bash
# usage: tools/isles/render.sh OUTDIR WIDTH id [id@eye] [id@dusk] ...   rebuilds each island, then renders it
S="$1"; W="$2"; shift 2; mkdir -p "$S"
for i in "$@"; do k="${i%@*}"; [ -f "tools/isles/$k.py" ] && python "tools/isles/$k.py"; done
"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/blender/islands_render.py -- "$(pwd -W)/assets/export/blocks/BlockSetHD.glb" "$(pwd -W)/assets/islands/AtlasIsles.png" "$S" "$W" "$@" 2>&1 | grep -E "DONE|Error|Trace|line" | head -20
