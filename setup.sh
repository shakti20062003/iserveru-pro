#!/usr/bin/env bash
set -euo pipefail

echo "=== iSupayx Setup Helper ==="
echo

APP_NAME="isupayx"

if [ ! -d "$APP_NAME" ]; then
  echo "Creating new Phoenix project '$APP_NAME' (API-only, SQLite)..."
  mix local.hex --force
  mix archive.install hex phx_new --force
  mix phx.new "$APP_NAME" --no-html --no-assets --database sqlite3
else
  echo "Phoenix project '$APP_NAME' already exists, skipping creation."
fi

cd "$APP_NAME"

echo
echo "Fetching deps and creating database..."
mix deps.get
mix ecto.create

echo
echo "Now copy the solution files into the Phoenix project as follows:"
echo
echo "  # From the solution package root (this directory's parent):"
echo "  cp -v ../migrations/* priv/repo/migrations/"
echo "  mkdir -p lib/isupayx/accounts lib/isupayx/payment_methods lib/isupayx/transactions"
echo "  cp -v ../schemas/merchant.ex lib/isupayx/accounts/"
echo "  cp -v ../schemas/payment_method.ex lib/isupayx/payment_methods/"
echo "  cp -v ../schemas/merchant_payment_method.ex lib/isupayx/payment_methods/"
echo "  cp -v ../schemas/transaction.ex lib/isupayx/transactions/"
echo "  cp -v ../schemas/transaction_event.ex lib/isupayx/transactions/"
echo "  cp -v ../schemas/idempotency_key.ex lib/isupayx/transactions/"
echo
echo "  mkdir -p lib/isupayx/validation lib/isupayx/events"
echo "  cp -v ../validation/* lib/isupayx/validation/"
echo "  cp -v ../events/* lib/isupayx/events/"
echo
echo "  mkdir -p lib/isupayx/transactions"
echo "  cp -v ../processor/transaction_processor.ex lib/isupayx/transactions/processor.ex"
echo
echo "  mkdir -p lib/isupayx_web/plugs lib/isupayx_web/controllers"
echo "  cp -v ../plugs/* lib/isupayx_web/plugs/"
echo "  cp -v ../controller/transaction_controller.ex lib/isupayx_web/controllers/"
echo
echo "  cp -v ../seeds.exs priv/repo/seeds.exs"
echo "  # Use config/application_example.ex and config/router_example.ex"
echo "  # as references to update lib/isupayx/application.ex and lib/isupayx_web/router.ex"
echo
echo "Then run:"
echo "  mix ecto.migrate"
echo "  mix run priv/repo/seeds.exs"
echo "  mix phx.server"
echo
echo "Setup helper complete."


