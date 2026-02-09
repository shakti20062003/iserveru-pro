# iSupayX Implementation Checklist

Use this checklist to track your implementation progress.

## Phase 1: Environment Setup ✅

- [ ] Elixir 1.14+ installed
- [ ] Phoenix Framework installed (`mix archive.install hex phx_new`)
- [ ] VS Code installed
- [ ] VS Code ElixirLS extension installed
- [ ] SQLite3 installed

## Phase 2: Project Creation ✅

- [ ] Run `mix phx.new isupayx --no-html --no-assets --database sqlite3`
- [ ] Run `cd isupayx`
- [ ] Run `mix deps.get`
- [ ] Run `mix ecto.create`
- [ ] Project compiles without errors (`mix compile`)

## Phase 3: Database Schema 📋

### Migrations
- [ ] Copy migration files from `/migrations` to `priv/repo/migrations/`
- [ ] Rename migrations with timestamps:
  - [ ] `20260209100000_create_merchants.exs`
  - [ ] `20260209100001_create_payment_methods.exs`
  - [ ] `20260209100002_create_merchant_payment_methods.exs`
  - [ ] `20260209100003_create_transactions.exs`
  - [ ] `20260209100004_create_transaction_events.exs`
  - [ ] `20260209100005_create_idempotency_keys.exs`
- [ ] Run `mix ecto.migrate`
- [ ] Verify all tables created (use SQLite browser or `mix ecto.dump`)

### Schemas
- [ ] Create directory `lib/isupayx/accounts/`
- [ ] Copy `merchant.ex` to `lib/isupayx/accounts/`
- [ ] Create directory `lib/isupayx/payment_methods/`
- [ ] Copy `payment_method.ex` to `lib/isupayx/payment_methods/`
- [ ] Copy `merchant_payment_method.ex` to `lib/isupayx/payment_methods/`
- [ ] Create directory `lib/isupayx/transactions/`
- [ ] Copy `transaction.ex` to `lib/isupayx/transactions/`
- [ ] Copy `transaction_event.ex` to `lib/isupayx/transactions/`
- [ ] Copy `idempotency_key.ex` to `lib/isupayx/transactions/`

## Phase 4: Validation Pipeline 🔍

- [ ] Create directory `lib/isupayx/validation/`
- [ ] Copy all validator files to `lib/isupayx/validation/`:
  - [ ] `pipeline.ex`
  - [ ] `schema_validator.ex`
  - [ ] `entity_validator.ex`
  - [ ] `business_rules_validator.ex`
  - [ ] `compliance_validator.ex`
  - [ ] `risk_validator.ex`
- [ ] Verify all validators compile

## Phase 5: Transaction Processing 💳

- [ ] Copy `transaction_processor.ex` to `lib/isupayx/transactions/processor.ex`
- [ ] Update module name if needed (IsupayxWeb vs Isupayx)
- [ ] Verify it compiles

## Phase 6: Event System 📡

- [ ] Create directory `lib/isupayx/events/`
- [ ] Copy `publisher.ex` to `lib/isupayx/events/`
- [ ] Update `lib/isupayx/application.ex`:
  - [ ] Add `{Phoenix.PubSub, name: Isupayx.PubSub}` to children list
  - [ ] Verify supervision tree starts correctly

## Phase 7: API Layer 🌐

### Plugs
- [ ] Create directory `lib/isupayx_web/plugs/`
- [ ] Copy `api_key_auth.ex` to `lib/isupayx_web/plugs/`
- [ ] Copy `idempotency_check.ex` to `lib/isupayx_web/plugs/`
- [ ] Update module names to match your project

### Controller
- [ ] Copy `transaction_controller.ex` to `lib/isupayx_web/controllers/`
- [ ] Update module name to match your project

### Router
- [ ] Update `lib/isupayx_web/router.ex` with the API pipeline and routes
- [ ] Use the `config/router_example.ex` as reference
- [ ] Verify routes with `mix phx.routes`

## Phase 8: Seed Data 🌱

- [ ] Copy `seeds.exs` to `priv/repo/`
- [ ] Run `mix run priv/repo/seeds.exs`
- [ ] Verify data created:
  - [ ] 4 payment methods (upi, credit_card, debit_card, net_banking)
  - [ ] 3 merchants (active, inactive, pending KYC)
  - [ ] Merchant payment method configurations

## Phase 9: Testing 🧪

- [ ] Copy `isupayx_assessment_test.exs` to `test/` (if provided)
- [ ] Run `mix test`
- [ ] Fix any compilation errors
- [ ] Aim for 70%+ test pass rate

### Manual API Testing
- [ ] Start server: `mix phx.server`
- [ ] Test with curl or Postman:

**Valid Request:**
```bash
curl -X POST http://localhost:4000/api/v1/transactions \
  -H "Content-Type: application/json" \
  -H "X-Api-Key: test_api_key_123" \
  -H "Idempotency-Key: test-key-001" \
  -d '{
    "amount": 1500.00,
    "currency": "INR",
    "payment_method": "upi",
    "reference_id": "ORDER-001",
    "customer": {
      "email": "customer@example.com",
      "phone": "+919876543210"
    }
  }'
```

**Expected Response:** HTTP 201 with transaction details

### Test Each Validation Layer

- [ ] **Schema Validation (400):**
  - [ ] Missing field: Omit "amount"
  - [ ] Invalid type: Send amount as string
  - [ ] Invalid format: Invalid email
  - [ ] Constraint violation: Negative amount

- [ ] **Entity Validation (403):**
  - [ ] Invalid API key: Use "invalid_api_key"
  - [ ] Inactive merchant: Use "inactive_api_key_456"
  - [ ] Pending KYC: Use "pending_api_key_789"

- [ ] **Business Rules (422):**
  - [ ] Amount too low: Send 0.50 INR
  - [ ] Amount too high: Send 500000 INR for UPI
  - [ ] Invalid payment method: Send "paypal"
  - [ ] Disabled payment method: (configure one as disabled)

- [ ] **Compliance (201 with flags):**
  - [ ] Large transaction: Send amount > 200000

- [ ] **Risk (429):**
  - [ ] Velocity check: Send 11 transactions within 5 minutes

## Phase 10: Documentation 📝

- [ ] Review `decision_log.md`
- [ ] Add your AI interaction examples
- [ ] Document contradictions found
- [ ] Document hidden dependencies identified
- [ ] Add architecture decisions
- [ ] List known limitations
- [ ] Complete "What I Would Do Differently" section

## Phase 11: Final Checks ✔️

- [ ] All files compile without warnings
- [ ] Tests run (at least 70% passing)
- [ ] API responds to requests
- [ ] Error responses follow spec format
- [ ] Success responses follow spec format
- [ ] Idempotency works (same key returns same response)
- [ ] Events are published (check logs)
- [ ] Code is formatted (`mix format`)
- [ ] Git commits are incremental and descriptive
- [ ] Decision log is complete

## Common Issues & Solutions 🔧

### Issue: "Module not found"
**Solution:** Check module names match your project name (Isupayx vs IsupayX)

### Issue: "Database locked"
**Solution:** Stop any running server, run `mix ecto.reset`

### Issue: "Compilation error in validator"
**Solution:** Ensure all `alias` statements are correct

### Issue: "PubSub not started"
**Solution:** Check `application.ex` includes `{Phoenix.PubSub, name: Isupayx.PubSub}`

### Issue: "Route not found"
**Solution:** Run `mix phx.routes` to see registered routes

### Issue: "Idempotency not working"
**Solution:** Check IdempotencyKey schema is in correct location and migration ran

## Performance Checklist ⚡

- [ ] Database has proper indices (check migrations)
- [ ] Validation stops at first failure
- [ ] No N+1 queries in validators
- [ ] Events published asynchronously

## Security Checklist 🔒

- [ ] API keys validated on every request
- [ ] Idempotency prevents duplicate transactions
- [ ] Error messages don't leak sensitive info
- [ ] SQL injection prevented (using Ecto parameterized queries)

## Documentation Checklist 📚

- [ ] README.md explains project
- [ ] implementation_guide.md provides step-by-step instructions
- [ ] decision_log.md documents all decisions
- [ ] Code has @moduledoc for each module
- [ ] Code has @doc for public functions
- [ ] Comments explain complex logic

---

## Submission Checklist 📦

Before submitting:

- [ ] All code files included
- [ ] decision_log.md complete
- [ ] Git history shows incremental commits
- [ ] Tests pass (70%+)
- [ ] Server starts without errors
- [ ] API responds correctly
- [ ] README.md up to date

---

**Estimated Time to Complete:** 12-16 hours

**Difficulty Level:** Intermediate to Advanced

**Good luck! 🚀**
