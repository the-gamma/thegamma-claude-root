#!/usr/bin/env bash
# Clone the active The Gamma sub-projects into this directory.
# Run once after cloning thegamma-claude-root.

set -e
cd "$(dirname "$0")"

clone_if_missing() {
  local dir="$1"
  local url="$2"
  if [ -d "$dir" ]; then
    echo "  $dir already exists, skipping"
  else
    echo "  Cloning $url -> $dir"
    git clone "$url" "$dir"
  fi
}

echo "Initialising The Gamma workspace..."

clone_if_missing thegamma-unified      https://github.com/the-gamma/thegamma-unified.git
clone_if_missing the-gamma.github.io   https://github.com/the-gamma/the-gamma.github.io.git
clone_if_missing turing-web            https://github.com/the-gamma/turing-web.git
clone_if_missing thegamma-script       https://github.com/the-gamma/thegamma-script.git

if [ -f thegamma-data.zip ]; then
  echo "  Extracting thegamma-data.zip (skipping existing files)..."
  unzip -n thegamma-data.zip
else
  echo "  thegamma-data.zip not found, skipping data extraction"
fi

echo "Done."
