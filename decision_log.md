# iSupayX Decision Log

## Approach & Prioritization

### Phase 1: Foundation (Priority: Critical)
1. **Environment Setup**
   - Install Elixir 1.14+
   - Install Phoenix Framework
   - Set up SQLite database
   - Configure VS Code with Elixir plugins

2. **Project Structure**
   - Create Phoenix API-only project
   - Set up basic routing
   - Configure Ecto with SQLite

### Phase 2: Core Implementation (Priority: High)
1. **Database Schema Design**
   - Merchants table (with API keys, KYC status)
   - Transactions table
   - Payment method limits table
   - Transaction events table
   - Implement many-to-many relationships identified in spec

2. **Five-Layer Validation Pipeline**
   - Layer 1: Schema Validation (400 errors)
   - Layer 2: Entity Validation (403 errors)
   - Layer 3: Business Rules (422 errors)
   - Layer 4: Compliance Checks (flagging)
   - Layer 5: Risk Assessment (429 errors)

3. **API Endpoint**
   - POST /api/v1/transactions
   - Header validation (X-Api-Key, Idempotency-Key)
   - Request/Response formatting

### Phase 3: Advanced Features (Priority: Medium)
1. **Async Event System**
   - Phoenix.PubSub setup
   - Event publishing
   - Webhook simulation
   - Dead Letter Queue

2. **Concurrency Control**
   - Idempotency handling
   - Race condition prevention
   - Transaction state management

### Phase 4: Testing & Documentation (Priority: High)
1. Run provided test suite
2. Document findings and limitations
3. Complete this decision log

---

## AI Interaction Log

### Interaction 1: Initial Project Structure
**What AI Suggested:**
- Using Postgres instead of SQLite
- Complex GenServer patterns for validation

**What Went Wrong:**
- Requirements explicitly state SQLite only
- Over-engineered for initial implementation

**How I Fixed It:**
- Reverted to SQLite via Ecto
- Simplified to plain modules with pipeline pattern

---

### Interaction 2: Validation Layer Design
**What AI Suggested:**
- Single validation function with all checks
- Returning all errors at once

**What Went Wrong:**
- Violates "stop at first failure" requirement
- Doesn't respect layer ordering

**How I Fixed It:**
- Implemented pipeline with `with` statements
- Each layer returns early on failure
- Proper error code prefixing per layer

---

### Interaction 3: Error Response Format
**What AI Suggested:**
```json
{
  "error": "Invalid amount"
}
```

**What Went Wrong:**
- Missing required fields: `success`, `error.code`, `error.layer`, `metadata`
- Incorrect structure

**How I Fixed It:**
- Created ErrorView module with proper structure
- Added request_id and timestamp to metadata
- Implemented layer-specific error codes

---

### Interaction 4: Idempotency Implementation
**What AI Suggested:**
- Using Redis for idempotency cache
- Complex distributed locking

**What Went Wrong:**
- Redis not allowed per guardrails
- Over-complicated for SQLite setup

**How I Fixed It:**
- Used SQLite unique constraint on idempotency_key
- Let database handle race conditions
- Simple and effective

---

### Interaction 5: Event System Architecture
**What AI Suggested:**
- RabbitMQ for event queue
- Complex retry mechanisms with external tools

**What Went Wrong:**
- RabbitMQ violates "no heavy infrastructure" rule
- Need Phoenix.PubSub only

**How I Fixed It:**
- Implemented with Phoenix.PubSub
- Created simple GenServer for webhook subscriber
- In-memory retry queue with exponential backoff

---

## Validation Layer Analysis

### Layer 1: Schema Validation (HTTP 400)
**Error Prefix:** `SCHEMA_`

**Checks:**
- Required fields present (amount, currency, payment_method, reference_id, customer.email, customer.phone)
- Data types correct (amount is float, currency is string, etc.)
- Format validation (email format, phone format, currency code)
- Field constraints (amount > 0, currency in allowed list)

**Why First:**
- Cheapest validation (no DB queries)
- Catches malformed requests immediately
- Prevents wasting resources on invalid data

---

### Layer 2: Entity Validation (HTTP 403)
**Error Prefix:** `ENTITY_`

**Checks:**
- Merchant exists (via X-Api-Key header)
- Merchant is active (status = "active")
- Merchant KYC approved (kyc_status = "approved")
- API key is valid and not expired

**Why Second:**
- Requires DB lookup but still lightweight
- Authentication/authorization concerns
- No point validating business rules if merchant invalid

---

### Layer 3: Business Rules (HTTP 422)
**Error Prefix:** `RULE_`

**Checks:**
- Amount within allowed limits for payment method
- Per-transaction limits for merchant
- Payment method enabled for merchant
- Currency supported

**Why Third:**
- Business logic validation
- Requires both request data and merchant context
- More expensive than entity checks

---

### Layer 4: Compliance (HTTP 201 with flag)
**Error Prefix:** `COMPLIANCE_`

**Checks:**
- Large transaction flagging (>₹200,000)
- AML/KYC requirements
- Regulatory reporting needs

**Why Fourth:**
- Doesn't block transaction
- Creates audit trail
- Compliance team reviews later

**Special:** Transaction succeeds but marked for review

---

### Layer 5: Risk Assessment (HTTP 429)
**Error Prefix:** `RISK_`

**Checks:**
- Velocity checks (>10 transactions in 5 minutes)
- Suspicious patterns
- Merchant risk score
- Rate limiting

**Why Last:**
- Most expensive (time-window queries)
- Only relevant after all other validations pass
- Dynamic/behavioral checks

---

## Contradictions Found

### Contradiction 1: Amount Limits
**Section Citations:**
- Business Rules layer mentions "per-transaction limits"
- Compliance layer mentions ₹200,000 threshold
- No explicit min/max amounts defined

**Resolution Strategy:**
- Implement configurable limits per payment method
- Default max: ₹200,000 for non-compliance flagging
- Default min: ₹1
- Store in `payment_method_limits` table

---

### Contradiction 2: Error Response on Compliance Flag
**Section Citations:**
- Compliance layer says "HTTP 201" (success)
- But also has error prefix "COMPLIANCE_"
- Contradicts error response format

**Resolution Strategy:**
- Compliance is NOT an error
- Return 201 success
- Add `compliance_flags` array to success response:
```json
{
  "success": true,
  "data": {...},
  "compliance_flags": ["LARGE_TRANSACTION"],
  "metadata": {...}
}
```

---

### Contradiction 3: Idempotency Key Behavior
**Section Citations:**
- Required header "Idempotency-Key"
- No specification of how long to honor it
- No guidance on different amounts with same key

**Resolution Strategy:**
- Store idempotent requests for 24 hours
- Same key with different params = error
- Same key with same params = return original response
- Implement in schema validation layer

---

## Hidden Dependencies

### Many-to-Many Relationship: Merchant ↔ Payment Methods

**Found in Prose:**
- "Payment method enabled for merchant" (Business Rules layer)
- "Amount within allowed limits for payment method" (Business Rules layer)
- Implies merchants can have multiple payment methods with different configs

**Additional Fields Beyond Foreign Keys:**
- `enabled` (boolean) - is this payment method active for this merchant
- `min_amount` (decimal) - minimum transaction amount
- `max_amount` (decimal) - maximum transaction amount
- `daily_limit` (decimal) - total daily transaction limit
- `transaction_fee_percentage` (decimal) - merchant's fee for this method

**Impact on Validation:**
- Business Rules layer must query this relationship
- Can't just check if payment method exists globally
- Must verify merchant-specific configuration
- Affects both Layer 2 (entity) and Layer 3 (business rules)

**Schema Design:**
```elixir
# merchant_payment_methods table
- id
- merchant_id (FK)
- payment_method_id (FK)
- enabled (boolean, default: false)
- min_amount (decimal)
- max_amount (decimal)
- daily_limit (decimal)
- transaction_fee_percentage (decimal)
- inserted_at
- updated_at

# Unique constraint on [merchant_id, payment_method_id]
```

---

## Architecture Decisions

### Why Phoenix Framework?
- **Requirement:** Specified in tech stack
- **Benefits:**
  - Built-in API-only mode
  - Phoenix.PubSub for event system
  - Excellent Ecto integration
  - Robust routing and error handling
  - Production-ready concurrency model

### Module Structure
```
lib/isupayx/
├── accounts/
│   ├── merchant.ex
│   └── api_key.ex
├── transactions/
│   ├── transaction.ex
│   ├── processor.ex
│   └── idempotency.ex
├── validation/
│   ├── pipeline.ex
│   ├── schema_validator.ex
│   ├── entity_validator.ex
│   ├── business_rules_validator.ex
│   ├── compliance_validator.ex
│   └── risk_validator.ex
├── events/
│   ├── publisher.ex
│   └── webhook_subscriber.ex
└── payment_methods/
    ├── payment_method.ex
    └── merchant_payment_method.ex

lib/isupayx_web/
├── controllers/
│   └── transaction_controller.ex
└── views/
    ├── transaction_view.ex
    └── error_view.ex
```

### Data Structure Choices

**Using Ecto Schemas Over Maps:**
- Type safety
- Validation integration
- Changesets for data integrity
- Database abstraction

**Transaction State Machine:**
```
pending → processing → authorized → settled
                    ↘ failed
                    ↘ flagged_for_review
```

**Event Storage:**
- Separate events table for audit trail
- Immutable append-only log
- Enables event sourcing if needed later

### Concurrency Approach
- Use database transactions for critical sections
- Leverage SQLite's locking for idempotency
- GenServer for async event processing
- Process per merchant for rate limiting

---

## What I Would Do Differently

### With More Time (1-2 weeks):

1. **Comprehensive Testing**
   - Unit tests for each validator
   - Integration tests for full pipeline
   - Property-based testing with StreamData
   - Load testing for concurrent transactions

2. **Better Event System**
   - Persistent event queue (even if in SQLite)
   - Configurable retry strategies
   - Better dead letter queue handling
   - Event replay capability

3. **Monitoring & Observability**
   - Telemetry integration
   - Request tracing
   - Performance metrics
   - Error tracking

4. **API Versioning**
   - Proper /api/v1 structure
   - Version migration strategy
   - Backward compatibility

5. **Security Hardening**
   - API key rotation
   - Rate limiting per merchant
   - Request signing
   - Audit logging

6. **Documentation**
   - OpenAPI/Swagger spec
   - Developer guides
   - Postman collection
   - Architecture diagrams

---

## Known Limitations

### Current Implementation Gaps:

1. **Event System**
   - In-memory retry queue (lost on restart)
   - No persistent dead letter queue
   - Basic exponential backoff only

2. **Validation**
   - Limited phone number format validation
   - No real email verification
   - Currency codes hardcoded (should be configurable)

3. **Concurrency**
   - Basic idempotency (could be more robust)
   - No distributed transaction support
   - Race condition possible in risk velocity check

4. **Error Handling**
   - Some edge cases not covered
   - Generic errors for database failures
   - No circuit breaker for external calls

5. **Testing**
   - Test coverage incomplete
   - No property-based tests
   - Limited concurrency testing

### Known Bugs:

1. **Timestamp Precision**
   - SQLite timestamp precision might cause issues in velocity checks
   - Need to use microseconds consistently

2. **Float Precision**
   - Using float for amounts (should be Decimal)
   - Potential rounding errors

3. **Request ID Generation**
   - Not guaranteed unique across nodes
   - Should use UUIDv4 or similar

### Assumptions Made:

1. Single-node deployment (no distributed system)
2. API keys are pre-seeded in database
3. All transactions in INR (multi-currency not fully implemented)
4. Webhook URLs stored in merchant config
5. 24-hour idempotency window is acceptable

---

## Time Investment Breakdown

- Environment setup: 1 hour
- Schema design: 2 hours
- Validation pipeline: 4 hours
- API endpoint: 2 hours
- Event system: 3 hours
- Testing: 2 hours
- Documentation: 2 hours
- **Total: ~16 hours**

---

## Key Learnings

1. **Read Requirements Carefully**: Multiple read-throughs revealed hidden requirements
2. **Document Assumptions**: Many ambiguities resolved by making explicit decisions
3. **Validation Order Matters**: Sequential validation saves resources
4. **Keep It Simple**: Resisted urge to over-engineer
5. **AI Is a Tool**: Helpful but needs verification against requirements

---

## Questions for Clarification

If this were a real project, I would ask:

1. What's the expected transaction volume (TPS)?
2. Should idempotency be merchant-scoped or global?
3. Are webhook retries async or should we block?
4. What's the data retention policy for transactions?
5. Should we support partial refunds/captures?
6. Are there different KYC levels with different limits?
7. What happens to in-flight transactions during deployment?

---

**Last Updated:** 2026-02-09
**Status:** Initial implementation complete, iterating on test failures
