#!/usr/bin/env bash
# [IMPL-CLN_ZIP_DEV_ALL_RUN] [ARCH-CLN_ZIP_DEV_ALL_RUN] [REQ-CLN_ZIP_DEV_ALL_RUN]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

usage() {
  cat <<'EOF' >&2
Usage: scripts/dev-all.sh {build|test|clean|run} [run-args...]

  build  Compile/check Ruby, Go, and TypeScript spines
  test   Run tri-spine suite (same as scripts/verify-spines.sh)
  clean  Remove local build artifacts (not node_modules)
  run    Fan one cln-zip argv across Ruby, Go, and TypeScript

run usage:
  scripts/dev-all.sh run [--allow-mutate] [--] [cln-zip-args...]

  With no cln-zip args, each spine receives --help.
  Mutating argv is refused unless --allow-mutate (use a zip copy).
  Safe without --allow-mutate when argv includes -h/--help/--examples
  or --list/--find/--dry-run/--explain/--count.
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

# [IMPL-CLN_ZIP_DEV_ALL_RUN] How: safe if empty or help/examples or inspect flags.
is_safe_product_argv() {
  if [[ $# -eq 0 ]]; then
    return 0
  fi
  local tok
  for tok in "$@"; do
    case "$tok" in
      -h|--help|--examples|--list|--find|--dry-run|--explain|--count)
        return 0
        ;;
    esac
  done
  return 1
}

# [IMPL-CLN_ZIP_DEV_ALL_RUN] How: parse harness flags, mutate gate, fan-out with banners.
cmd_run() {
  local allow_mutate=0
  local -a product_argv=()
  local saw_separator=0
  local tok

  while [[ $# -gt 0 ]]; do
    tok="$1"
    if [[ "$saw_separator" -eq 1 ]]; then
      product_argv+=("$tok")
      shift
      continue
    fi
    case "$tok" in
      --)
        saw_separator=1
        shift
        ;;
      --allow-mutate)
        allow_mutate=1
        shift
        ;;
      -h|--help)
        usage
        exit 2
        ;;
      *)
        product_argv+=("$tok")
        shift
        ;;
    esac
  done

  if [[ ${#product_argv[@]} -eq 0 ]]; then
    product_argv=(--help)
  elif ! is_safe_product_argv "${product_argv[@]}" && [[ "$allow_mutate" -ne 1 ]]; then
    echo "ERROR: mutating cln-zip argv refused without --allow-mutate (use a zip copy)." >&2
    echo "TRACE: pass --list/--find/--dry-run/--explain/--count/--help, or --allow-mutate" >&2
    exit 2
  fi

  local go_bin="$ROOT/go/cln-zip-go"
  local ts_cli="$ROOT/ts/dist/cmd/clnzip/cli.js"
  if [[ ! -x "$go_bin" && ! -f "$go_bin" ]]; then
    echo "ERROR: missing Go binary: ${go_bin#"$ROOT"/}" >&2
    echo "TRACE: run ./scripts/dev-all.sh build" >&2
    exit 2
  fi
  if [[ ! -f "$ts_cli" ]]; then
    echo "ERROR: missing TypeScript CLI: ${ts_cli#"$ROOT"/}" >&2
    echo "TRACE: run ./scripts/dev-all.sh build" >&2
    exit 2
  fi

  local ruby_ec=0 go_ec=0 ts_ec=0

  echo "===== RUBY =====" >&2
  set +e
  ruby "$ROOT/cln-zip.rb" "${product_argv[@]}"
  ruby_ec=$?
  set -e

  echo "===== GO =====" >&2
  set +e
  "$go_bin" "${product_argv[@]}"
  go_ec=$?
  set -e

  echo "===== TYPESCRIPT =====" >&2
  set +e
  node "$ts_cli" "${product_argv[@]}"
  ts_ec=$?
  set -e

  echo "===== SUMMARY =====" >&2
  echo "ruby: $ruby_ec" >&2
  echo "go: $go_ec" >&2
  echo "typescript: $ts_ec" >&2

  if [[ "$ruby_ec" -eq 0 && "$go_ec" -eq 0 && "$ts_ec" -eq 0 ]]; then
    exit 0
  fi
  if [[ "$ruby_ec" -ne 0 ]]; then
    exit "$ruby_ec"
  fi
  if [[ "$go_ec" -ne 0 ]]; then
    exit "$go_ec"
  fi
  if [[ "$ts_ec" -ne 0 ]]; then
    exit "$ts_ec"
  fi
  exit 1
}

main() {
  if [[ $# -lt 1 ]]; then
    usage
    exit 2
  fi
  local cmd="$1"
  shift
  case "$cmd" in
    build)
      if [[ $# -ne 0 ]]; then
        usage
        exit 2
      fi
      cmd_build
      ;;
    test)
      if [[ $# -ne 0 ]]; then
        usage
        exit 2
      fi
      cmd_test
      ;;
    clean)
      if [[ $# -ne 0 ]]; then
        usage
        exit 2
      fi
      cmd_clean
      ;;
    run)
      cmd_run "$@"
      ;;
    *)
      usage
      exit 2
      ;;
  esac
}

main "$@"
