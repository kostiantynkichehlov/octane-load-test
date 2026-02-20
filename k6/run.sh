#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$SCRIPT_DIR/results"

get_container() {
  local server_name="$1"
  case "$server_name" in
    swoole-*)      echo "octane-swoole"     ;;
    frankenphp-*)  echo "octane-frankenphp" ;;
    *)             echo "$server_name"      ;;
  esac
}

cleanup() {
  local pf container
  for pf in "$SCRIPT_DIR/results"/.monitor-*.pid; do
    [ -f "$pf" ] || continue
    container="$(basename "$pf" .pid | sed 's/^\.monitor-//')"
    bash "$SCRIPT_DIR/monitor.sh" stop "$container" 2>/dev/null || true
  done
}
trap cleanup EXIT

run_k6() {
  local script="$1" server_name="$2" target_url="$3"
  shift 3

  local container stats_csv
  container="$(get_container "$server_name")"
  stats_csv="$SCRIPT_DIR/results/${server_name}-$(basename "$script" .js)-stats.csv"

  echo "=== Running $script against $server_name ($target_url) ==="

  bash "$SCRIPT_DIR/monitor.sh" start "$container" "$stats_csv"

  docker run --rm -i \
    -v "$SCRIPT_DIR/scripts:/scripts" \
    -v "$SCRIPT_DIR/results:/results" \
    grafana/k6 run "/scripts/$script" \
    -e TARGET_URL="$target_url" \
    -e SERVER_NAME="$server_name" \
    "$@" || true

  bash "$SCRIPT_DIR/monitor.sh" stop "$container"
  echo ""
}

echo "--- Matched 16-worker: Constant Rate (12 RPS, 1 min) ---"
run_k6 constant-rate.js swoole-16w     http://host.docker.internal:8000 -e RATE=12
run_k6 constant-rate.js frankenphp-16t http://host.docker.internal:8001 -e RATE=12

echo "--- Matched 16-worker: Breakpoint (ramp 1→60 RPS, 3 min) ---"
run_k6 breakpoint.js swoole-16w     http://host.docker.internal:8000 -e MAX_RATE=60
run_k6 breakpoint.js frankenphp-16t http://host.docker.internal:8001 -e MAX_RATE=60

echo "=== Results saved to $SCRIPT_DIR/results/ ==="

bash "$SCRIPT_DIR/summarize.sh"
