# Interview Preparation Guide - Banking Microservices Platform

## 📚 How to Use This Project for Interview Preparation

This guide helps you explain this project effectively in technical interviews. Prepare answers to these common questions.

---

## 🎯 Opening Statement (30 seconds)

**"I built a distributed banking microservices platform to demonstrate real-world system design. It simulates a fintech backend similar to PhonePe with 7 microservices handling money transfers, transactions, and fraud detection using Kafka for event-driven communication and PostgreSQL for data storage. The system implements patterns like saga for distributed transactions, circuit breakers for resilience, and eventual consistency for scalability."**

---

## 🏗️ Architecture Deep Dive (2 minutes)

### Walk Through Example: User Transfers $50

```
1. Client makes API call → API Gateway (8080)
   └─ Validates JWT token
   
2. Gateway routes to Transaction Service (8003)
   └─ Validates account exists
   └─ Checks balance >= 50
   └─ Stores transaction as PENDING
   
3. Transaction Service publishes: "transaction.created" event to Kafka
   
4. Multiple services consume in parallel:
   a) Account Service: 
      └─ Debits Account A by 50
      └─ Credits Account B by 50
      
   b) Ledger Service:
      └─ Creates immutable record
      
   c) Fraud Service:
      └─ Analyzes transaction for risks
      
   d) Notification Service:
      └─ Sends email confirmation
      
5. Transaction status changes to COMPLETED
   └─ Publishes "transaction.completed" event
   
6. Client gets response (with eventual consistency)
```

**Key Points to Mention**:
- **Async Processing**: Kafka allows parallel processing
- **Loose Coupling**: Services don't call each other directly
- **Scalability**: Easy to add new services (e.g., loyalty points service)

---

## 🔐 Security Questions

### Q: "How do you handle authentication?"

**Answer**:
1. User sends email + password to Auth Service
2. Auth Service hashes password with BCrypt
3. Returns JWT token (RS256 signed)
4. Token structure: `{userId, email, role, exp: 1 hour}`
5. API Gateway validates JWT on every request
6. If invalid/expired: return 401 Unauthorized

**Mention**:
- Separate refresh tokens (7-day expiry)
- JWT secret in environment variables
- HTTPS for production

---

### Q: "How do you prevent unauthorized access?"

**Answer**:
1. **RBAC (Role-Based Access Control)**:
   - CUSTOMER: Can only view own accounts/transactions
   - ADMIN: Can view all transactions, freeze accounts, etc.

2. **Implementation**:
   - Roles stored in JWT token
   - API Gateway checks role before routing
   - Service-level authorization checks

3. **Example**:
   ```
   @PreAuthorize("hasRole('ADMIN')")
   public List<User> getAllUsers() { ... }
   ```

---

## 💰 Distributed Transactions

### Q: "How do you handle money transfers safely?"

**Answer**:
```
Critical Issue: 
- What if debit succeeds but credit fails?
- Money disappears!

Solution: SAGA PATTERN

Step 1: Start Saga
  Transaction: PENDING
  
Step 2: Debit Phase
  Lock Account A
  Check balance >= 50
  Debit 50
  Release lock
  
Step 3: Credit Phase
  Lock Account B
  Credit 50
  Release lock
  
Step 4: If both succeed
  Transaction: COMPLETED
  Publish "transaction.completed"
  
Step 5: If any fails (e.g., Account B frozen)
  Compensate: Reverse debit from Account A
  Transaction: FAILED
  Publish "transaction.failed"
  Send notification to user
```

**Key Points**:
- **Idempotency Key**: Unique per request, prevents double spending
- **Compensation Logic**: Undo operation if later steps fail
- **Eventual Consistency**: Accounts eventually match

---

## 🛡️ Resilience Patterns

### Q: "What happens if Account Service crashes?"

**Answer**:
1. **Request Path**:
   ```
   API Gateway → tries to call Account Service → Connection refused
   ```

2. **Circuit Breaker Activation**:
   ```
   Failure count > 50% for 10 requests
   → Circuit OPENS
   → New requests fail immediately (no timeout wait)
   ```

3. **Kafka Backup**:
   ```
   Event stored in Kafka topic: "account.balance_updated"
   When Account Service recovers:
   → Consumer polls from offset
   → Processes all queued messages
   → System self-heals
   ```

4. **Response to Client**:
   ```
   503 Service Unavailable
   Client retries with exponential backoff
   ```

**Mention**: 
- No cascading failures
- Graceful degradation
- Observability via metrics

---

## 🚀 Scalability

### Q: "How would you handle 1 billion transactions/day?"

**Answer**:

1. **Transaction Service Scaling**:
   ```
   Horizontal: 10 instances
   Kafka partition: 10 (one per instance)
   Throughput: 10,000 TPS per instance
   Total: 100,000 TPS
   ```

2. **Database Sharding**:
   ```
   Instead of: 1 account_db for all users
   
   Use: 1000 database instances
   Shard key: userId % 1000
   
   User 12345 → Shard 345
   User 54321 → Shard 321
   
   Each shard handles 1M users independently
   ```

3. **Caching Layer**:
   ```
   Redis cache:
   - Store: Account balance (TTL: 5 minutes)
   - Read-through cache for frequently accessed accounts
   - Invalidate on balance update
   ```

4. **Read Replicas**:
   ```
   Database: 1 Master (writes), 3 Slaves (reads)
   Account Service: Reads from slave
   Transaction Service: Reads from slave
   Replication lag: < 100ms
   ```

---

## 🐛 Fraud Detection

### Q: "How do you detect fraud?"

**Answer**:
```
Real-time Analysis on transaction.created event:

1. Velocity Check:
   - 5 transactions in 1 minute → Risk 80
   - Expected: ~1 per hour
   
2. Amount Anomaly:
   - Usual transfer: $50
   - Current transfer: $5,000 (100x)
   - Risk 75
   
3. New Recipient:
   - Never sent money to this account before
   - Risk 60
   
4. Geographic Anomaly:
   - Last transaction: USA
   - Current: India (same hour)
   - Risk: 50
   
5. Time Anomaly:
   - Usually active 9-17 (business hours)
   - Current: 3 AM
   - Risk: 40
   
Total Risk Score: (80 + 75 + 60 + 50 + 40) / 5 = 61

Decision:
  Score > 80: BLOCK + Freeze account
  Score 60-80: Manual review
  Score < 60: Allow
  
Action: Publish "fraud.detected" event
Services consume and notify user
```

**Mention**:
- Machine learning future enhancement
- Historical pattern analysis
- White-listed recipients

---

## 📊 Data Consistency

### Q: "Your system uses eventual consistency. What if balance is wrong?"

**Answer**:

1. **Ledger is Source of Truth**:
   ```
   Immutable append-only log
   Never delete/update entries
   All entries timestamped
   Sum of all credits - debits = actual balance
   ```

2. **Reconciliation**:
   ```
   Night batch job (every 24 hours):
   - Recalculate balance from ledger
   - Compare with account_db balance
   - Flag discrepancies
   - Notify admin
   - Investigate issues
   ```

3. **Example**:
   ```
   Account balance shows: $900
   Ledger: $1000 (should be)
   
   Reconciliation detects:
   Found missing debit transaction
   Update account balance to $900
   Alert sent
   ```

---

## 📈 Performance & Metrics

### Q: "What's your target performance?"

**Answer**:
| Metric | Target |
|--------|--------|
| API Latency (p95) | < 100ms |
| Throughput | 10,000 TPS |
| Error Rate | < 0.01% |
| Availability | 99.99% |
| Kafka Lag | < 100ms |

**How We Measure**:
- Prometheus: Metrics collection
- Grafana: Dashboards
- Alerts: Triggered if latency > 500ms or error rate > 0.1%

---

## 🔗 Event-Driven Design

### Q: "Why Kafka instead of REST calls?"

**Answer**:

REST Approach (❌ Problems):
```
Transaction Service → Account Service (call 1)
                   → Ledger Service (call 2)
                   → Notification Service (call 3)
                   → Fraud Service (call 4)

Issues:
- Cascading failures: If Account Service down, whole flow fails
- Tight coupling: Need to maintain 4 client libraries
- Synchronous: Each call adds latency
- Scaling hard: Load spikes propagate
```

Kafka Approach (✅ Benefits):
```
Transaction Service → Kafka: "transaction.created"
                   ↓
Multiple services consume in PARALLEL
- Account Service (async)
- Ledger Service (async)
- Fraud Service (async)
- Notification Service (async)

Benefits:
- Loose coupling: No direct dependencies
- Asynchronous: Client doesn't wait for all
- Auto-scaling: Add consumers if backlog grows
- Failure isolation: One service down doesn't block others
- Audit trail: All events logged
```

---

## 🎯 Practice Questions & Answers

### Q1: "Design multi-currency support"
**Answer**: Add currency field to transaction, store rates at transaction time, convert in notification service.

### Q2: "How do you handle payment reversals?"
**Answer**: Create reversal transaction with reference to original, compensate both accounts, update ledger with reversal entry.

### Q3: "How do you implement transaction fees?"
**Answer**: Calculate fee on transaction.created, deduct from sender, add to bank account, record in ledger.

### Q4: "How do you handle concurrency with multiple transfers on same account?"
**Answer**: Optimistic locking with version field, or pessimistic locking if strict consistency needed.

### Q5: "How do you prevent replay attacks?"
**Answer**: Nonce/timestamp validation, idempotency keys, token expiry.

---

## 💡 Red Flags to Avoid

❌ **Don't say**:
- "System is perfect" → No system is
- "We don't have any failures" → Dishonest
- "I used this tech because everyone uses it" → Show understanding
- Vague architecture descriptions → Be specific with numbers

✅ **Do say**:
- "We trade X for Y because..." → Show tradeoff thinking
- "When this fails, here's what happens..." → Show resilience thinking
- "At scale, this would need..." → Show scaling knowledge
- Draw diagrams → Visual explanation is powerful

---

## 🎓 Final Tips

1. **Know your weaknesses**: "This system doesn't handle..."
2. **Show curiosity**: "I'm exploring machine learning for fraud..."
3. **Explain tradeoffs**: "We chose PostgreSQL because... but MySQL would..."
4. **Quantify**: "This handles 100,000 TPS across 10 instances"
5. **Walk through examples**: Don't just describe, walk through $50 transfer
6. **Mention monitoring**: "We track latency with Prometheus, alert at p95 > 100ms"

---

## 📖 Interview Flow Template

```
1. PROBLEM STATEMENT (30 seconds)
   "System needs to handle secure money transfers with..."
   
2. ARCHITECTURE OVERVIEW (2 minutes)
   Draw 7 services, Kafka, databases
   Explain high-level flow
   
3. DEEP DIVE INTO CORE COMPONENT (3-5 minutes)
   "Let me walk you through transaction flow..."
   Explain saga pattern, idempotency, resilience
   
4. HANDLE FOLLOW-UP QUESTIONS
   Interviewer asks about edge cases
   Show you've thought about failures
   
5. DISCUSS TRADEOFFS & SCALING
   "At 1B transactions/day, we'd need..."
   Sharding, caching, multi-region...
   
6. CLOSE STRONG
   "In production, we'd add monitoring, security audit, load testing..."
   Shows maturity
```

---

## 🚀 Quick Reference Card

| Concept | Location | Key Point |
|---------|----------|-----------|
| Microservices | 7 services | Domain-driven decomposition |
| Events | Kafka topics | Loose coupling, async |
| Transactions | Saga pattern | Distributed consistency |
| Resilience | Circuit breaker | Graceful degradation |
| Security | JWT + RBAC | Token validation at gateway |
| Fraud | Risk scoring | Real-time pattern analysis |
| Scalability | Sharding | Horizontal distribution |
| Audit | Ledger | Immutable source of truth |

---

**Good luck with your interviews! 🎯**

Remember: It's not about being perfect, it's about showing you understand the system deeply and can discuss tradeoffs thoughtfully.

