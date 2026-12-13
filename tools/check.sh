#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export EVIDENCE="build/check/${GITHUB_RUN_ID:-local}-${GITHUB_RUN_ATTEMPT:-$$}"
mkdir -p "$EVIDENCE"
touch build/.gdignore
checked() {
    local log="$EVIDENCE/$1.log"
    shift
    "$@" 2>&1 | tee "$log"
    if grep -E 'ERROR:|Failed to load|Parse Error' "$log"; then exit 1; fi
}
checked import ./run.sh --headless --import
while IFS= read -r -d '' file; do
    echo "Validating $file"
    checked "parse-${file//\//_}" ./run.sh --headless --check-only --script "$file"
done < <(find . -type d \( -name .godot -o -name backend -o -name build -o -name .git \) -prune -o -name '*.gd' -print0)
./verify.sh
checked pack ./pack.sh
cp artifacts/OUTSHIFT.pck "$EVIDENCE/"
