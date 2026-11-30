#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if [[ $# -gt 0 ]]; then
  source_dir=$1
else
  source_dir=$tmp/example
  python3 Tests/fetch-example.py "$source_dir"
fi
cc -O2 -Wall -Wextra -Werror -c Core/Island.c -o "$tmp/Island.o"
libs=()
if [[ $(uname) == Linux ]]; then libs=(-lcrypto); fi
swiftc -O -import-objc-header Core/Island.h Core/*.swift Tests/main.swift "$tmp/Island.o" ${libs[@]+"${libs[@]}"} -o "$tmp/check"
"$tmp/check" "$source_dir" "$tmp"
