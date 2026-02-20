#!/bin/bash
# monitor.sh - Poll docker stats for a container and write CSV output
# macOS /bin/bash 3.2 compatible (no associative arrays)
# Usage:
#   ./monitor.sh start <container> <output.csv>
#   ./monitor.sh stop <container>

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
RESULTS_DIR="$SCRIPT_DIR/results"
mkdir -p "$RESULTS_DIR"

pid_file() {
  local container="$1"
  echo "$RESULTS_DIR/.monitor-${container}.pid"
}

cmd="${1:-}"
container="${2:-}"

case "$cmd" in
  start)
    csv="${3:-}"
    if [ -z "$container" ] || [ -z "$csv" ]; then
      echo "Usage: $0 start <container> <output.csv>" >&2
      exit 1
    fi

    # Write CSV header
    echo "timestamp,container,cpu_percent,mem_usage,mem_limit,mem_percent,net_in,net_out,pids" > "$csv"

    # Background polling loop
    (
      while true; do
        ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
        # docker stats --no-stream outputs one line per container
        stats="$(docker stats --no-stream --format \
          "{{.Name}},{{.CPUPerc}},{{.MemUsage}},{{.MemPerc}},{{.NetIO}},{{.PIDs}}" \
          "$container" 2>/dev/null || true)"

        if [ -n "$stats" ]; then
          # stats format: name,cpu%,mem_usage / mem_limit,mem%,net_in / net_out,pids
          # Split mem and net fields that contain " / "
          name="$(echo "$stats"   | cut -d',' -f1)"
          cpu="$(echo "$stats"    | cut -d',' -f2)"
          memraw="$(echo "$stats" | cut -d',' -f3)"
          mempct="$(echo "$stats" | cut -d',' -f4)"
          netraw="$(echo "$stats" | cut -d',' -f5)"
          pids="$(echo "$stats"   | cut -d',' -f6)"

          mem_usage="$(echo "$memraw" | awk '{print $1}')"
          mem_limit="$(echo "$memraw" | awk '{print $3}')"
          net_in="$(echo "$netraw"    | awk '{print $1}')"
          net_out="$(echo "$netraw"   | awk '{print $3}')"

          echo "${ts},${name},${cpu},${mem_usage},${mem_limit},${mempct},${net_in},${net_out},${pids}" >> "$csv"
        fi
        sleep 1
      done
    ) &

    echo $! > "$(pid_file "$container")"
    echo "Monitor started for '$container' (PID $!), writing to $csv"
    ;;

  stop)
    if [ -z "$container" ]; then
      echo "Usage: $0 stop <container>" >&2
      exit 1
    fi

    pf="$(pid_file "$container")"
    if [ -f "$pf" ]; then
      pid="$(cat "$pf")"
      kill "$pid" 2>/dev/null && echo "Monitor stopped (PID $pid)" || echo "Monitor process not found"
      rm -f "$pf"
    else
      echo "No monitor PID file found for '$container'"
    fi
    ;;

  *)
    echo "Usage: $0 {start <container> <output.csv>|stop <container>}" >&2
    exit 1
    ;;
esac
