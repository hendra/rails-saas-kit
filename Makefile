SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

export DATABASE_HOST ?= 127.0.0.1
export DATABASE_PORT ?= 55432
export DATABASE_USERNAME ?= rails_saas_kit
export DATABASE_PASSWORD ?= rails_saas_kit
export RAILS_ENV ?= test
export BUNDLE_WITHOUT ?=
export DISABLE_SPRING ?= 1

COMPOSE := docker compose
LOG_DIR := tmp/verify
TIMEOUT ?= 600

.PHONY: help setup lint typecheck test test-integration test-isolation tenantguard-audit test-e2e security benchmark build docker-build docs-build release-dry-run backup-restore-drill verify db-up db-down db-prepare clean

help:
	@grep -E '^[a-zA-Z_-]+:.*?## ' Makefile | sed 's/:.*## /: /'

db-up: ## Start local Postgres (or confirm existing DB is reachable)
	@if pg_isready -h $${DATABASE_HOST} -p $${DATABASE_PORT} -U $${DATABASE_USERNAME} >/dev/null 2>&1; then \
		echo "db already reachable at $${DATABASE_HOST}:$${DATABASE_PORT}"; \
	else \
		$(COMPOSE) up -d db; \
		for i in $$(seq 1 30); do \
			if $(COMPOSE) exec -T --interactive=false db pg_isready -U $${DATABASE_USERNAME} -d rails_saas_kit_development >/dev/null 2>&1; then \
				echo "db ready"; exit 0; \
			fi; \
			sleep 1; \
		done; \
		echo "db not ready"; exit 1; \
	fi

db-down: ## Stop local services
	$(COMPOSE) down

db-prepare: db-up ## Prepare databases
	DATABASE_HOST=$${DATABASE_HOST} DATABASE_PORT=$${DATABASE_PORT} DATABASE_USERNAME=$${DATABASE_USERNAME} DATABASE_PASSWORD=$${DATABASE_PASSWORD} bin/rails db:prepare
	DATABASE_HOST=$${DATABASE_HOST} DATABASE_PORT=$${DATABASE_PORT} DATABASE_USERNAME=$${DATABASE_USERNAME} DATABASE_PASSWORD=$${DATABASE_PASSWORD} RAILS_ENV=test bin/rails db:prepare

setup: ## Install deps and prepare DB
	bundle install
	$(MAKE) db-prepare
	DATABASE_HOST=$${DATABASE_HOST} DATABASE_PORT=$${DATABASE_PORT} DATABASE_USERNAME=$${DATABASE_USERNAME} DATABASE_PASSWORD=$${DATABASE_PASSWORD} bin/rails db:seed

lint: ## Run RuboCop
	bundle exec rubocop

typecheck: ## No static typechecker configured (Ruby/Rails app uses runtime + lint gates)
	@echo "No dedicated typechecker configured; relying on Ruby runtime checks, RuboCop, and test suite."
	@bin/rails zeitwerk:check

test: ## Run unit/request/policy/model specs
	mkdir -p $(LOG_DIR)
	DATABASE_HOST=$${DATABASE_HOST} DATABASE_PORT=$${DATABASE_PORT} DATABASE_USERNAME=$${DATABASE_USERNAME} DATABASE_PASSWORD=$${DATABASE_PASSWORD} bundle exec rspec --exclude-pattern "spec/integration/**/*_spec.rb,spec/isolation/**/*_spec.rb,spec/system/**/*_spec.rb"

test-integration: ## Run integration specs
	mkdir -p $(LOG_DIR)
	DATABASE_HOST=$${DATABASE_HOST} DATABASE_PORT=$${DATABASE_PORT} DATABASE_USERNAME=$${DATABASE_USERNAME} DATABASE_PASSWORD=$${DATABASE_PASSWORD} bundle exec rspec spec/integration

test-isolation: ## Run tenant isolation specs
	mkdir -p $(LOG_DIR)
	DATABASE_HOST=$${DATABASE_HOST} DATABASE_PORT=$${DATABASE_PORT} DATABASE_USERNAME=$${DATABASE_USERNAME} DATABASE_PASSWORD=$${DATABASE_PASSWORD} bundle exec rspec spec/isolation

tenantguard-audit: ## Run TenantGuard audit (or documented fallback)
	mkdir -p $(LOG_DIR)
	./scripts/tenantguard_audit.sh

test-e2e: ## Run end-to-end system specs
	mkdir -p $(LOG_DIR)
	DATABASE_HOST=$${DATABASE_HOST} DATABASE_PORT=$${DATABASE_PORT} DATABASE_USERNAME=$${DATABASE_USERNAME} DATABASE_PASSWORD=$${DATABASE_PASSWORD} bundle exec rspec spec/system

security: ## Run security checks
	mkdir -p $(LOG_DIR)
	./scripts/security_scan.sh

benchmark: ## Run performance smoke benchmarks
	mkdir -p $(LOG_DIR)
	DATABASE_HOST=$${DATABASE_HOST} DATABASE_PORT=$${DATABASE_PORT} DATABASE_USERNAME=$${DATABASE_USERNAME} DATABASE_PASSWORD=$${DATABASE_PASSWORD} ./scripts/benchmark.sh

build: ## Verify app boots and assets build
	DATABASE_HOST=$${DATABASE_HOST} DATABASE_PORT=$${DATABASE_PORT} DATABASE_USERNAME=$${DATABASE_USERNAME} DATABASE_PASSWORD=$${DATABASE_PASSWORD} RAILS_ENV=production SECRET_KEY_BASE_DUMMY=1 bin/rails assets:precompile
	DATABASE_HOST=$${DATABASE_HOST} DATABASE_PORT=$${DATABASE_PORT} DATABASE_USERNAME=$${DATABASE_USERNAME} DATABASE_PASSWORD=$${DATABASE_PASSWORD} bin/rails runner "puts 'boot ok'"

docker-build: ## Build production Docker image
	docker build -t rails-saas-kit:verify .

docs-build: ## Build docs (Astro Starlight) if present
	./scripts/docs_build.sh

release-dry-run: ## Validate release packaging steps without publishing
	./scripts/release_dry_run.sh

backup-restore-drill: ## Run disposable DB backup/restore integrity drill
	./scripts/backup_restore_drill.sh

verify: ## Run all mandatory gates
	mkdir -p $(LOG_DIR)
	./scripts/verify.sh
