#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tools="$root/tools"
mkdir -p "$tools/dl"
cd "$tools"

fetch() { [[ -s "dl/$2" ]] || curl -fL --retry 3 -o "dl/$2" "$1"; }

if ! jdk/bin/java -version 2>&1 | grep -q 'version "25'; then
  rm -rf jdk
  fetch "https://api.adoptium.net/v3/binary/latest/25/ga/linux/x64/jdk/hotspot/normal/eclipse" jdk25.tar.gz
  mkdir -p jdk && tar -xzf dl/jdk25.tar.gz -C jdk --strip-components=1
fi

if [[ ! -x ghidra/support/analyzeHeadless ]]; then
  fetch "https://github.com/NationalSecurityAgency/ghidra/releases/download/Ghidra_12.2_build/ghidra_12.2_PUBLIC_20261016.zip" ghidra.zip
  echo "2c2cd776db3c1f6a097ba418922378ac3649cadd5e844a6f5f088ae628a7be67  dl/ghidra.zip" | sha256sum -c -
  rm -rf ghidra_tmp && mkdir ghidra_tmp && (cd ghidra_tmp && unzip -q ../dl/ghidra.zip)
  mv ghidra_tmp/ghidra_* ghidra && rmdir ghidra_tmp
fi

props=ghidra/support/launch.properties
grep -q "^JAVA_HOME_OVERRIDE=$tools/jdk$" "$props" || { sed -i '/^JAVA_HOME_OVERRIDE=/d' "$props"; echo "JAVA_HOME_OVERRIDE=$tools/jdk" >> "$props"; }

spock/bin/spock --version 2>/dev/null | grep -q "0.7.0" || cargo install --locked --root "$tools/spock" --version 0.7.0 spock-cli

"$tools/jdk/bin/java" -version 2>&1 | head -1
echo "ghidra: $tools/ghidra/support/analyzeHeadless"
"$tools/spock/bin/spock" --version
