.PHONY: verify
verify:            ## preflight + test gate (chạy trước khi báo done)
	@bash scripts/verify.sh

SHELL := /bin/bash
COMPOSE ?= docker compose
MVN ?= ./mvnw -B

.PHONY: help keys up down logs build test package clean diagram diagrams-check chart guard

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-8s\033[0m %s\n", $$1, $$2}'

keys: ## Generate the development RSA key pair the JWT layer needs
	./scripts/gen-dev-keys.sh certs

up: ## Start postgres + redis + the api (generates dev keys; Docker builds the image)
	@$(MAKE) --no-print-directory keys
	$(COMPOSE) up -d --build
	@echo "grpc    : localhost:$${GRPC_PORT:-19090}"
	@echo "mapped  : localhost:$${GRPC_PORT:-19090}/swagger-ui.html (if http is enabled)"

down: ## Stop the stack
	$(COMPOSE) down

logs: ## Tail the api log
	$(COMPOSE) logs -f auth-api

build: ## Build the jar
	$(MVN) -DskipTests package

test: ## Tests
	$(MVN) test

clean: ## Remove build output and volumes
	$(MVN) clean
	$(COMPOSE) down -v

# Sources are HTML and Mermaid; a PNG is a build artifact.
diagram:
	@if command -v chromium >/dev/null 2>&1; then B=chromium; elif command -v google-chrome >/dev/null 2>&1; then B=google-chrome; else echo "no chromium on PATH: open docs/diagrams/*.html in a browser"; exit 0; fi; \
	for f in docs/diagrams/*.html; do $$B --headless --screenshot="$${f%.html}.png" --window-size=1200,1000 "$$f" && echo "wrote $${f%.html}.png"; done

# The chart is part of the repository, so it gets the same gate as the code.
chart:
	helm lint charts/game-api --strict --set secret.allowMissing=true
	helm template dev charts/game-api --set secret.allowMissing=true > /dev/null
	@echo "the chart lints and renders"

# The guard is a feature, so it gets a test: a chart that quietly installs with no credentials
# is a chart whose pods crash loop and say nothing about why.
diagrams-check: ## Parse every Mermaid diagram (a broken one only shows up as an error box on GitHub)
	@cd tools/mermaid-check && npm ci --silent --no-audit --no-fund && node check.mjs

guard:
	@if helm template dev charts/game-api > /dev/null 2>&1; then \
		echo "the chart rendered with no credentials: the guard is broken"; exit 1; \
	fi
	@echo "the chart refuses to render without credentials"
