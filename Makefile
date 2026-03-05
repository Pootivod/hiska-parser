SHELL := /bin/bash

# Detect Docker Compose command
DC := $(shell docker compose version >/dev/null 2>&1 && echo "docker compose" || echo "docker-compose")

OLLAMA_SERVICE ?= ollama
PYCLIENT_SERVICE ?= pyclient
MODEL ?= llama3.2
FILE ?= data/input.txt

.PHONY: help up down ps logs pull run exec-ollama build rebuild clean

help:
	@echo "Targets:"
	@echo "  make up                 - start Ollama server"
	@echo "  make down               - stop stack"
	@echo "  make ps                 - show status"
	@echo "  make logs [SVC=ollama]  - follow logs"
	@echo "  make pull [MODEL=...]   - pull model inside Ollama container"
	@echo "  make run [FILE=...]     - run python client once"
	@echo "  make exec-ollama        - open shell in Ollama container"
	@echo "  make build              - build pyclient image"
	@echo "  make rebuild            - rebuild pyclient without cache"
	@echo "  make clean              - down + remove volumes (models will be removed!)"

up:
	./scripts/ctl.sh up

down:
	./scripts/ctl.sh down

logs:
	./scripts/ctl.sh logs

pull: up
	@echo "Pulling model: $(MODEL)"
	$(DC) exec -T $(OLLAMA_SERVICE) sh -lc "ollama pull '$(MODEL)'"

run: up
	./scripts/ctl.sh run $(FILE) $(MODEL)

exec-ollama: up
	./scripts/ctl.sh exec-ollama

build:
	$(DC) build $(PYCLIENT_SERVICE)

clean:
	@echo "WARNING: This removes volumes, including downloaded models."
	./scripts/ctl.sh down -v