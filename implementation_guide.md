# iSupayX Implementation Guide

## Step 1: Environment Setup

### Install Elixir (if not already installed)

**macOS:**
```bash
brew install elixir
```

**Ubuntu/Debian:**
```bash
sudo apt-get install elixir
```

**Verify installation:**
```bash
elixir --version
# Should show Elixir 1.14+ and Erlang/OTP 24+
```

### Install Phoenix

```bash
mix local.hex --force
mix archive.install hex phx_new --force
```

### Install VS Code Extensions

1. Open VS Code
2. Install these extensions:
   - ElixirLS: Elixir support and debugger
   - Elixir Formatter
   - Phoenix Framework

---

## Step 2: Create Phoenix Project

```bash
# Create API-only Phoenix project with SQLite
mix phx.new isupayx --no-html --no-assets --database sqlite3

# Navigate to project
cd isupayx

# Install dependencies
mix deps.get

# Create database
mix ecto.create
```

---

## Step 3: Database Schema Design

### Create Migrations

```bash
# Merchants table
mix ecto.gen.migration create_merchants

# Payment methods table
mix ecto.gen.migration create_payment_methods

# Merchant payment methods (join table)
mix ecto.gen.migration create_merchant_payment_methods

# Transactions table
mix ecto.gen.migration create_transactions

# Transaction events table
mix ecto.gen.migration create_transaction_events

# Idempotency keys table
mix ecto.gen.migration create_idempotency_keys
```

### Migration Files Content

See the migration files in the `migrations/` folder for complete schema definitions.

---

## Step 4: Create Ecto Schemas

### File Structure
```
lib/isupayx/
├── accounts/
│   └── merchant.ex
├── payment_methods/
│   ├── payment_method.ex
│   └── merchant_payment_method.ex
├── transactions/
│   ├── transaction.ex
│   ├── transaction_event.ex
│   └── idempotency_key.ex
```

---

## Step 5: Implement Validation Pipeline

### Create Validation Modules

```
lib/isupayx/validation/
├── pipeline.ex              # Orchestrates all validators
├── schema_validator.ex      # Layer 1: Schema validation
├── entity_validator.ex      # Layer 2: Entity validation
├── business_rules_validator.ex  # Layer 3: Business rules
├── compliance_validator.ex  # Layer 4: Compliance
└── risk_validator.ex        # Layer 5: Risk assessment
```

---

## Step 6: Transaction Processing

### Create Transaction Processor

```
lib/isupayx/transactions/
└── processor.ex
```

This module orchestrates:
1. Validation pipeline
2. Transaction creation
3. Event publishing
4. Response formatting

---

## Step 7: API Implementation

### Update Router

Edit `lib/isupayx_web/router.ex`:

```elixir
defmodule Isupayx Web.Router do
  use Isupayx Web, :router

  pipeline :api do
    plug :accepts, ["json"]
    plug Isupayx Web.Plugs.ApiKeyAuth
    plug Isupayx Web.Plugs.IdempotencyCheck
  end

  scope "/api/v1", Isupayx Web do
    pipe_through :api

    post "/transactions", TransactionController, :create
  end
end
```

### Create Controller

```
lib/isupayx_web/controllers/
└── transaction_controller.ex
```

### Create Views

```
lib/isupayx_web/views/
├── transaction_view.ex
└── error_view.ex
```

---

## Step 8: Event System

### Configure Phoenix.PubSub

In `lib/isupayx/application.ex`:

```elixir
children = [
  # ... existing children
  {Phoenix.PubSub, name: IsuPayx.PubSub}
]
```

### Create Event Publisher

```
lib/isupayx/events/
├── publisher.ex
└── webhook_subscriber.ex
```

---

## Step 9: Seed Data

Create `priv/repo/seeds.exs`:

```elixir
# Create payment methods
upi = Repo.insert!(%PaymentMethod{
  code: "upi",
  name: "UPI",
  enabled: true
})

# Create test merchant
merchant = Repo.insert!(%Merchant{
  name: "Test Merchant",
  email: "merchant@test.com",
  api_key: "test_api_key_123",
  kyc_status: "approved",
  status: "active"
})

# Link payment method to merchant
Repo.insert!(%MerchantPaymentMethod{
  merchant_id: merchant.id,
  payment_method_id: upi.id,
  enabled: true,
  min_amount: Decimal.new("1.00"),
  max_amount: Decimal.new("200000.00"),
  daily_limit: Decimal.new("1000000.00"),
  transaction_fee_percentage: Decimal.new("1.5")
})
```

Run seeds:
```bash
mix run priv/repo/seeds.exs
```

---

## Step 10: Testing

### Run Provided Tests

```bash
# Copy test file to your project
cp isupayx_assessment_test.exs test/

# Run tests
mix test test/isupayx_assessment_test.exs

# Run with details
mix test test/isupayx_assessment_test.exs --trace
```

### Test with Postman

**Create Transaction Request:**
```
POST http://localhost:4000/api/v1/transactions
Headers:
  X-Api-Key: test_api_key_123
  Idempotency-Key: unique-key-12345
  Content-Type: application/json

Body:
{
  "amount": 1500.00,
  "currency": "INR",
  "payment_method": "upi",
  "reference_id": "ORDER-001",
  "customer": {
    "email": "customer@example.com",
    "phone": "+919876543210"
  }
}
```

---

## Step 11: Run the Server

```bash
# Start Phoenix server
mix phx.server

# Or in interactive mode
iex -S mix phx.server
```

Server will start at: http://localhost:4000

---

## Common Issues & Solutions

### Issue 1: SQLite Not Found
```bash
# macOS
brew install sqlite3

# Ubuntu
sudo apt-get install sqlite3
```

### Issue 2: Port 4000 Already in Use
Edit `config/dev.exs`:
```elixir
config :isupayx, Isupayx Web.Endpoint,
  http: [port: 4001]  # Change port
```

### Issue 3: Mix Dependencies Won't Compile
```bash
mix deps.clean --all
mix deps.get
mix deps.compile
```

### Issue 4: Database Migration Fails
```bash
mix ecto.drop
mix ecto.create
mix ecto.migrate
```

---

## Development Workflow

### 1. Make Changes
Edit your code in VS Code

### 2. Run Tests
```bash
mix test
```

### 3. Check Format
```bash
mix format
```

### 4. Commit Changes
```bash
git add .
git commit -m "Descriptive message"
```

### 5. Iterate

---

## Code Quality Checklist

- [ ] All functions have typespecs
- [ ] All public functions have @doc comments
- [ ] Code follows Elixir style guide (mix format)
- [ ] No compiler warnings
- [ ] Tests passing (at least 70%)
- [ ] Decision log updated
- [ ] Git commits are incremental and descriptive

---

## Next Steps After Basic Implementation

1. **Improve Error Messages**: Make them more user-friendly
2. **Add Logging**: Use Logger for debugging
3. **Performance Optimization**: Add database indices
4. **Security**: Implement rate limiting
5. **Documentation**: Add ExDoc comments
6. **Monitoring**: Add Telemetry events

---

## Resources

- [Phoenix Guides](https://hexdocs.pm/phoenix/overview.html)
- [Ecto Documentation](https://hexdocs.pm/ecto/Ecto.html)
- [Elixir School](https://elixirschool.com/)
- [Phoenix PubSub](https://hexdocs.pm/phoenix_pubsub/Phoenix.PubSub.html)

---

## Getting Help

If stuck:
1. Check error messages carefully
2. Read the stack trace
3. Search hexdocs.pm
4. Check decision_log.md for similar issues
5. Review the specification document

---

**Good luck! Remember to document your journey in decision_log.md**
