#!/usr/bin/env bash
# Unified code runner for Zed (Linux / macOS).
# Usage: run.sh <file>
#
# Picks the right toolchain from the file extension, compiles if needed and
# runs the program from the file's own directory. If a file named
# <stem>.in sits next to the source, it is piped to the program as stdin.

set -u

file="${1:-}"
if [ -z "$file" ] || [ ! -f "$file" ]; then
  printf '\033[31m[!] File not found: %s\033[0m\n' "$file"
  exit 1
fi

file="$(cd "$(dirname "$file")" && pwd)/$(basename "$file")"
dir="$(dirname "$file")"
name="$(basename "$file")"
stem="${name%.*}"
ext="${name##*.}"
ext="${ext,,}"

build_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zed-run"
mkdir -p "$build_dir"
hash="$(printf '%s' "$file" | md5sum 2> /dev/null | cut -c1-8)"
[ -z "$hash" ] && hash="$(printf '%s' "$file" | cksum | cut -d' ' -f1)"
exe="$build_dir/$stem-$hash"

input_file="$dir/$stem.in"
[ -f "$input_file" ] || input_file=""

has() { command -v "$1" > /dev/null 2>&1; }
fail() {
  printf '\033[31m[!] %s\033[0m\n' "$1"
  exit 1
}

find_up() {
  local d="$1"
  while [ -n "$d" ]; do
    [ -e "$d/$2" ] && {
      printf '%s' "$d"
      return 0
    }
    [ "$d" = "/" ] && break
    d="$(dirname "$d")"
  done
  return 1
}

# Rebuild only when the binary is missing or older than the source or any
# file it may pull in from its folder (or one level below): headers for
# C/C++, other .rs files (`mod foo;`) for Rust.
is_stale() {
  [ -x "$exe" ] || return 0
  [ "$file" -nt "$exe" ] && return 0
  local pattern='.*\.\(h\|hpp\|hh\)$'
  [ "$ext" = "rs" ] && pattern='.*\.rs$'
  [ -n "$(find "$dir" -maxdepth 2 -type f -regex "$pattern" -newer "$exe" -print -quit 2> /dev/null)" ]
}

build() {
  has "$1" || fail "$1 is not installed or not on PATH."
  is_stale || return 0
  printf '\033[90m[build] %s\033[0m\n' "$*"
  if ! "$@"; then
    printf '\n\033[31m[x] Build failed\033[0m\n'
    exit 1
  fi
}

cmd=()
work_dir="$dir"
lang=""

case "$ext" in
  cpp | cc | cxx | c++)
    lang="C++"
    build g++ -std=c++20 -O2 -Wall "$file" -o "$exe"
    cmd=("$exe")
    ;;
  c)
    lang="C"
    build gcc -std=c17 -O2 -Wall "$file" -o "$exe" -lm
    cmd=("$exe")
    ;;
  java)
    lang="Java"
    has java || fail "java is not installed or not on PATH."
    v="$(java -version 2>&1 | sed -n 's/.*version "\([0-9]*\).*/\1/p')"
    if [ -z "$v" ] || [ "$v" = "1" ] || [ "$v" -lt 11 ] 2> /dev/null; then
      # Pre-11 JDKs can't launch source files: compile first.
      out="$build_dir/java-$hash"
      mkdir -p "$out"
      build javac -encoding UTF-8 -d "$out" "$file"
      cmd=(java -cp "$out" "$stem")
    else
      cmd=(java "$file")
    fi
    ;;
  py)
    lang="Python"
    py="python3"
    for v in .venv venv; do
      if root="$(find_up "$dir" "$v/bin/python")"; then
        py="$root/$v/bin/python"
        printf '\033[90m[venv] %s\033[0m\n' "$root/$v"
        break
      fi
    done
    cmd=("$py" -u "$file")
    ;;
  rs)
    lang="Rust"
    rel=""
    if crate="$(find_up "$dir" Cargo.toml)"; then rel="${file#"$crate"/}"; fi
    if [ -n "$rel" ] && [[ "$rel" =~ ^src/bin/([^/]+)\.rs$ ]]; then
      work_dir="$crate"
      cmd=(cargo run -q --bin "${BASH_REMATCH[1]}")
    elif [ -n "$rel" ] && [[ "$rel" =~ ^src/bin/([^/]+)/main\.rs$ ]]; then
      work_dir="$crate"
      cmd=(cargo run -q --bin "${BASH_REMATCH[1]}")
    elif [ -n "$rel" ] && [[ "$rel" =~ ^examples/([^/]+)\.rs$ ]]; then
      work_dir="$crate"
      cmd=(cargo run -q --example "${BASH_REMATCH[1]}")
    elif [ "$rel" = "src/main.rs" ]; then
      # Name the package's own binary so crates that also have
      # src/bin/* don't make cargo ask which one to run.
      work_dir="$crate"
      pkg="$(awk '/^\[/{p=($0=="[package]")} p && /^[[:space:]]*name[[:space:]]*=/{gsub(/.*=[[:space:]]*"|".*/,""); print; exit}' "$crate/Cargo.toml")"
      cmd=(cargo run -q)
      [ -n "$pkg" ] && cmd+=(--bin "$pkg")
    elif [ -n "$rel" ] && [[ "$rel" == src/* ]]; then
      work_dir="$crate"
      cmd=(cargo run -q)
    else
      build rustc --edition 2021 "$file" -o "$exe"
      cmd=("$exe")
    fi
    ;;
  go)
    lang="Go"
    cmd=(go run "$file")
    ;;
  js | mjs | cjs)
    lang="JavaScript"
    cmd=(node "$file")
    ;;
  ts | mts)
    lang="TypeScript"
    if has bun; then
      cmd=(bun run "$file")
    elif has deno; then
      cmd=(deno run -A "$file")
    else cmd=(node "$file"); fi
    ;;
  sh | bash)
    lang="Bash"
    cmd=(bash "$file")
    ;;
  sql)
    lang="MySQL"
    has mysql || fail "mysql client is not installed."
    cmd=(mysql -u root -t)
    input_file="$file"
    ;;
  html | htm | pdf | svg)
    if has xdg-open; then
      xdg-open "$file" > /dev/null 2>&1 &
    else open "$file"; fi
    printf '\033[90m[open] %s\033[0m\n' "$name"
    exit 0
    ;;
  *)
    fail "Don't know how to run '.$ext' files ($name)."
    ;;
esac

[[ "${cmd[0]}" == */* ]] || has "${cmd[0]}" || fail "${cmd[0]} is not installed or not on PATH."

note=""
[ -n "$input_file" ] && [ "$ext" != "sql" ] && note="  < $stem.in"
printf '\033[36m[run] %s  %s%s\033[0m\n\n' "$lang" "$name" "$note"

cd "$work_dir" || exit 1
start=$(date +%s%N)
if [ -n "$input_file" ]; then
  "${cmd[@]}" < "$input_file"
else
  "${cmd[@]}"
fi
code=$?
end=$(date +%s%N)

secs="$(awk -v n=$((end - start)) 'BEGIN { printf "%.2fs", n / 1e9 }')"
if [ "$code" -eq 0 ]; then
  printf '\n\033[32m[ok] exit 0  %s\033[0m\n' "$secs"
else
  printf '\n\033[31m[x] exit %s  %s\033[0m\n' "$code" "$secs"
fi
exit "$code"
