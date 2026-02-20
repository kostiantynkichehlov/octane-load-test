# Laravel Octane: Swoole vs FrankenPHP

Benchmarks comparing [Laravel Octane](https://laravel.com/docs/octane) running on Swoole and FrankenPHP under identical load. Each server handles a `/sleep` endpoint that simulates 1 second of I/O work, making concurrency the key differentiator.

## Setup

| | Swoole | FrankenPHP |
|---|---|---|
| Port | 8000 | 8001 |
| Workers | 16 fixed | 4 base + autoscale up to 36 threads |
| PHP | 8.4 | 8.4 |

## Requirements

- Docker + Docker Compose
- k6 (via Docker, no local install needed)

## Start

```bash
cd swoole && docker compose up --build -d
cd ../frankenphp && docker compose up --build -d
```

## Quick test

```bash
curl http://localhost:8000/sleep   # Swoole
curl http://localhost:8001/sleep   # FrankenPHP
```

The `/sleep` endpoint returns JSON with the server name, sleep duration, response time, and worker ID.

## Concurrency smoke test

Send 4 parallel requests — should complete in ~1s total:

```bash
time (for i in 1 2 3 4; do curl -s http://localhost:8000/sleep & done; wait)
time (for i in 1 2 3 4; do curl -s http://localhost:8001/sleep & done; wait)
```

## Load tests (k6)

Tests run via Docker, no local k6 install required. Results are saved to `k6/results/`.

```bash
cd k6 && bash run.sh
```

Two scenarios are run against both servers:

- **Constant rate** — 12 RPS sustained for 1 minute
- **Breakpoint** — ramp from 1 to 60 RPS over 3 minutes, aborts on >5% errors

CPU and memory are sampled via `docker stats` during each test and saved alongside the k6 JSON output:

```
k6/results/
  swoole-16w-constant-rate.json
  swoole-16w-constant-rate-stats.csv
  frankenphp-16t-constant-rate.json
  frankenphp-16t-constant-rate-stats.csv
  ...
```

A resource usage summary is printed automatically at the end of the run. To reprint it at any time:

```bash
bash k6/summarize.sh
```

To monitor a container independently:

```bash
bash k6/monitor.sh start octane-swoole /tmp/test-stats.csv
sleep 10
bash k6/monitor.sh stop octane-swoole
```
