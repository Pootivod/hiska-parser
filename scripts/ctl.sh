#!/usr/bin/env bash
set -euo pipefail

# =========================
# Config (можно переопределять через env)
# =========================
: "${OLLAMA_SERVICE:=ollama}"
: "${PYCLIENT_SERVICE:=pyclient}"
: "${OLLAMA_MODEL:=llama3.2}"
: "${OLLAMA_BASE_URL:=http://ollama:11434}"

# Root = папка, где лежит этот script (ожидаем, что тут же docker-compose.yml)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT_DIR"`

# =========================
# Helpers
# =========================
dc() {
  if docker compose version >/dev/null 2>&1; then
    docker compose "$@"
  elif command -v docker-compose >/dev/null 2>&1; then
    docker-compose "$@"
  else
    echo "ERROR: Docker Compose not found (docker compose / docker-compose)." >&2
    exit 1
  fi
}

abs_path() {
  local p="$1"
  if [[ "$p" != /* ]]; then
    p="$ROOT_DIR/$p"
  fi
  if command -v realpath >/dev/null 2>&1; then
    realpath "$p"
  elif command -v readlink >/dev/null 2>&1; then
    readlink -f "$p"
  else
    python3 - <<PY
import os,sys
print(os.path.realpath(sys.argv[1]))
PY
  fi
}

wait_ollama_ready() {
  local timeout_sec="${1:-60}"
  local start_ts
  start_ts="$(date +%s)"

  echo "Waiting for Ollama server to be ready (timeout=${timeout_sec}s)..."
  while true; do
    if dc exec -T "$OLLAMA_SERVICE" sh -lc 'ollama list >/dev/null 2>&1'; then
      echo "Ollama is ready."
      return 0
    fi

    local now_ts
    now_ts="$(date +%s)"
    if (( now_ts - start_ts >= timeout_sec )); then
      echo "ERROR: Ollama did not become ready within ${timeout_sec}s" >&2
      return 1
    fi
    sleep 0.5
  done
}

usage() {
  cat <<'USAGE'
Usage:
  ./ctl.sh help
  ./ctl.sh up
  ./ctl.sh down
  ./ctl.sh down -v
  ./ctl.sh ps
  ./ctl.sh logs [service]
  ./ctl.sh pull [model]
  ./ctl.sh run <host_file_path> [model]
  ./ctl.sh exec-ollama

Env overrides:
  OLLAMA_SERVICE=ollama
  PYCLIENT_SERVICE=pyclient
  OLLAMA_MODEL=llama3.2
  OLLAMA_BASE_URL=http://ollama:11434
USAGE
}

# =========================
# Commands
# =========================
cmd="${1:-help}"
shift || true

case "$cmd" in
  help|-h|--help)
    usage
    ;;

  up)
    dc up -d "$OLLAMA_SERVICE"
    echo "Started service: $OLLAMA_SERVICE"
    ;;

  down)
    # optional: -v to remove volumes
    dc down "$@"
    echo "Stack stopped."
    ;;
    
  logs)
    svc="${1:-$OLLAMA_SERVICE}"
    dc logs -f --tail=200 "$svc"
    ;;

  pull)
    model="${1:-$OLLAMA_MODEL}"
    dc up -d "$OLLAMA_SERVICE"
    wait_ollama_ready 120
    echo "Pulling model: $model"
    dc exec -T "$OLLAMA_SERVICE" sh -lc "ollama pull '$model'"
    echo "Done."
    ;;

  run)
    if [[ $# -lt 1 ]]; then
      echo "ERROR: run requires <host_file_path>" >&2
      usage
      exit 2
    fi

    host_path="$(abs_path "$1")"
    model="${2:-$OLLAMA_MODEL}"

    if [[ ! -f "$host_path" ]]; then
      echo "ERROR: file not found: $host_path" >&2
      exit 1
    fi

    in_container="/app/infile"

    # Ensure server is up and ready
    dc up -d "$OLLAMA_SERVICE"
    wait_ollama_ready 120

    # Ensure model exists (pull is idempotent: если уже есть — быстро)
    echo "Ensuring model is available: $model"
    dc exec -T "$OLLAMA_SERVICE" sh -lc "ollama pull '$model' >/dev/null"

    echo "Running client:"
    echo "  host file:      $host_path"
    echo "  container file: $in_container"
    echo "  model:          $model"
    echo "  base url:       $OLLAMA_BASE_URL"

    dc run --rm \
      -e "OLLAMA_MODEL=$model" \
      -e "OLLAMA_BASE_URL=$OLLAMA_BASE_URL" \
      -v "$host_path:$in_container:ro" \
      "$PYCLIENT_SERVICE" \
      python app.py "$in_container"
    ;;

  exec-ollama)
    dc up -d "$OLLAMA_SERVICE"
    dc exec "$OLLAMA_SERVICE" sh
    ;;

  *)
    echo "ERROR: unknown command: $cmd" >&2
    usage
    exit 2
    ;;
esac