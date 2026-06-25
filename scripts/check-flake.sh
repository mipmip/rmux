#!/usr/bin/env sh
set -eu

echo "==> nix flake check"
nix flake check

echo "==> nix build .#packages.x86_64-linux.default"
nix build .#packages.x86_64-linux.default --no-link

expected_version=$(
  awk '
    /^\[workspace\.package\]/ { in_section = 1; next }
    /^\[/                     { in_section = 0 }
    in_section && /^[[:space:]]*version[[:space:]]*=/ {
      gsub(/^[^"]*"/, ""); gsub(/".*$/, ""); print; exit
    }
  ' Cargo.toml
)

if [ -z "$expected_version" ]; then
  echo "error: could not parse version from [workspace.package] in Cargo.toml" >&2
  exit 1
fi

expected="rmux ${expected_version}"
echo "==> nix run . -- -V"
actual=$(nix run . -- -V)
echo "    expected: ${expected}"
echo "    actual:   ${actual}"

if [ "$actual" != "$expected" ]; then
  echo "error: version mismatch between Cargo.toml and the built binary" >&2
  exit 1
fi

echo "Flake release gate passed (${expected})."
