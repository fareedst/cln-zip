#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

usage() {
  cat <<'EOF' >&2
Usage: scripts/dev-all.sh {build|test|clean}

  build  Compile/check Ruby, Go, and TypeScript spines
  test   Run tri-spine suite (same as scripts/verify-spines.sh)
  clean  Remove local build artifacts (not node_modules)
EOF
}

cmd_build() {
  echo "DEBUG: dev-all build — Ruby spine (syntax)"
  ruby -c "$ROOT/cln-zip.rb" >/dev/null
  while IFS= read -r -d '' rb; do
    echo "TRACE: ruby -c ${rb#"$ROOT"/}"
    ruby -c "$rb" >/dev/null
  done < <(find "$ROOT/lib/cln_zip" -name '*.rb' -print0 | sort -z)

  echo "DEBUG: dev-all build — Go spine"
  (
    cd "$ROOT/go"
    go build -o cln-zip-go ./cmd/clnzip
    go build ./...
  )

  echo "DEBUG: dev-all build — TypeScript spine"
  (
    cd "$ROOT/ts"
    if [[ ! -d node_modules ]]; then
      echo "TRACE: npm install (node_modules missing)"
      npm install
    fi
    npm run build
  )

  echo "DEBUG: dev-all build complete"
}

cmd_test() {
  echo "DEBUG: dev-all test — exec verify-spines.sh"
  exec "$ROOT/scripts/verify-spines.sh"
}

cmd_clean() {
  echo "DEBUG: dev-all clean — Ruby spine (no repo artifacts; tests use OS temp)"
  local paths=(
    "$ROOT/ts/dist"
    "$ROOT/ts/tsconfig.tsbuildinfo"
    "$ROOT/go/cln-zip-go"
    "$ROOT/go/bin"
  )
  for p in "${paths[@]}"; do
    if [[ -e "$p" ]]; then
      echo "TRACE: rm -rf $p"
      rm -rf "$p"
    else
      echo "TRACE: skip missing $p"
    fi
  done
  echo "DEBUG: dev-all clean complete"
}

main() {
  if [[ $# -ne 1 ]]; then
    usage
    exit 2
  fi
  case "$1" in
    build) cmd_build ;;
    test) cmd_test ;;
    clean) cmd_clean ;;
    *)
      usage
      exit 2
      ;;
  esac
}

main "$@"