#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

INPUT_DIR="SCAD"
OUTPUT_DIR="STL"

mkdir -p "$OUTPUT_DIR"

for file in "$INPUT_DIR"/*.scad; do
    filename=$(basename "$file")
    openscad -o "$OUTPUT_DIR/${filename}.stl" "$file"
done
