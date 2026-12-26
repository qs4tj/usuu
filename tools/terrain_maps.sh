#!/usr/bin/env bash
# Pack OpenGL tangent normals (RGB) and roughness (alpha) without gamma changes.
set -eu
for name in snow_03 forest_ground_04; do
    src="art/field/$name"
    convert "${src}_n.jpg" "${src}_r.jpg" -alpha off -compose CopyOpacity -composite -strip "PNG32:${src}_nr.png"
done
