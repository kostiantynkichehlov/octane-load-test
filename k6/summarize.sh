#!/usr/bin/env bash
# summarize.sh - Print a summary table from *-stats.csv files in k6/results/

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
RESULTS_DIR="$SCRIPT_DIR/results"

shopt -s nullglob
csv_files=("$RESULTS_DIR"/*-stats.csv)

if [ ${#csv_files[@]} -eq 0 ]; then
  echo "No *-stats.csv files found in $RESULTS_DIR"
  exit 0
fi

printf "\n%-38s %8s %8s %12s %13s %8s\n" \
  "Test" "Avg CPU" "Peak CPU" "Avg Memory" "Peak Memory" "Samples"
printf '%s\n' "$(printf '%.0s-' {1..95})"

for csv in "${csv_files[@]}"; do
  # Derive test name from filename: strip path and -stats.csv suffix
  test_name="$(basename "$csv" -stats.csv)"

  awk -F',' -v name="$test_name" '
    NR == 1 { next }   # skip header
    {
      # cpu_percent is column 3, strip trailing %
      cpu = $3
      gsub(/%/, "", cpu)

      # mem_usage is column 4 — value like 812.5MiB or 1.2GiB
      mem = $4
      # Convert to MiB for uniform comparison
      val  = mem + 0   # numeric portion
      unit = mem
      gsub(/[0-9.]+/, "", unit)

      if (unit ~ /GiB/) val = val * 1024
      # MiB stays as-is; kB / kiB treated as 0-ish but handle anyway
      if (unit ~ /kB|kiB|KiB/) val = val / 1024

      sum_cpu  += cpu
      sum_mem  += val
      if (cpu > peak_cpu) peak_cpu = cpu
      if (val > peak_mem) peak_mem = val
      n++
    }
    END {
      if (n == 0) { print name ": no data"; exit }
      avg_cpu = sum_cpu / n
      avg_mem = sum_mem / n
      printf "%-38s %7.1f%% %7.1f%%  %10.1fMiB  %10.1fMiB %8d\n",
        name, avg_cpu, peak_cpu, avg_mem, peak_mem, n
    }
  ' "$csv"
done

echo ""
