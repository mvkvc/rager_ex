help:
    @just --list

deps:
    mix deps.get

clean-deps:
    rm -rf _build .direnv .elixir_ls .expert .mix deps doc

clean: clean-deps

format:
    mix format

lint:
    mix lint

test: services-up
    mix test

check:
    mix precommit

services-up:
    docker compose up -d

services-down:
    docker compose down

ci-lint:
    act -W .github/workflows/lint.yml

ci-test:
    act -W .github/workflows/test.yml --env-file .env --secret-file .env

ci: ci-lint ci-test
