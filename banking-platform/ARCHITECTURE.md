# Distributed Banking Microservices Platform - Architecture

## 🏗️ System Architecture Overview

### High-Level Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                         CLIENTS                                  │
│              (Web Browser / Mobile Apps)                          │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             ▼
                    ┌────────────────┐
                    │  API Gateway   │
                    │   (Port 8080)  │
                    └────────┬───────┘
                             │
        ┌────────────────────┼────────────────────┐
        │                    │                    │
        ▼                    ▼                    ▼
┌──────────────┐      ┌──────────────┐    ┌──────────────┐
│ Auth Service │      │Account Svc   │    │Transaction   │
│ (8001)       │      │ (8002)       │    │Service(8003) │
└──────────────┘      └──────────────┘    └──────┬───────┘
        │                    │                    │
        └────────┬───────────┴────────┬───────────┘
                 │                    │
                 ▼                    ▼
            ┌──────────────────────────────────────┐
            │     Apache Kafka (Event Bus)         │
            │  ┌──────────────────────────────┐   │
            │  │ Topics:                      │   │
            │  │ - transaction.created        │   │
            │  │ - transaction.completed      │   │
            │  │ - account.created            │   │
            │  │ - fraud.detected             │   │
            │  │ - user.registered            │   │
            │  └──────────────────────────────┘   │
            └──────────────────────────────────────┘
                 │        │        │        │
        ┌────────┴────┐   │        │        │
        │             │   │        │        │
        ▼             ▼   ▼        ▼        ▼
  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐
  │ Ledger   │ │Notif.    │ │ Fraud    │ │Account   │
  │Service   │ │Service   │ │Service   │ │Service   │
  │(8004)    │ │(8005)    │ │(8006)    │ │Consumer  │
  └──────────┘ └──────────┘ └──────────┘ └──────────┘
        │
        └──────────────┬──────────────────────────┐
                       │                          │
                   ┌───┴────┐            ┌────────┴────┐
                   │         │            │             │
            ┌──────▼──┐ ┌────▼─────┐ ┌──▼─────┐  ┌──▼─────┐
            │PostgreSQL           │ │ Redis   │  │MongoDB │
            │(Auth, Account)      │ │(Cache)  │  │(Fraud  │
            │(Ledger DB)          │ │         │  │Logs)   │
            └──────────┘ └────────┘ └─────────┘  └────────┘
```

---

## 🧩 Microservices Breakdown

### 1. **API Gateway** (Port 8080)
**Technology**: Spring Cloud Gateway
**Responsibility**: 
- Single entry point for all client requests
- Route requests to appropriate microservices
- JWT authentication filter
- Rate limiting & load balancing
- Request/response logging

**Key Features**:
- Authentication interceptor
- Dynamic routing based on URL patterns
- Circuit breaker integration
- Centralized error handling

**Dependencies**: Spring Cloud Gateway, Spring Security

---

### 2. **Auth Service** (Port 8001)
**Database**: PostgreSQL (auth_db)
**Responsibility**:
- User registration
- User login with JWT token generation
- Token validation & refresh
- Role assignment (CUSTOMER, ADMIN)
- Password encryption

**Key Features**:
- JWT token generation (exp: 1 hour)
- Refresh tokens (exp: 7 days)
- Role-Based Access Control (RBAC)
- Kafka publisher for user.registered events

**Endpoints**:
- `POST /api/auth/register` - Register new user
- `POST /api/auth/login` - Login & get JWT
- `POST /api/auth/refresh` - Refresh token
- `GET /api/auth/validate` - Validate token

---

### 3. **Account Service** (Port 8002)
**Database**: PostgreSQL (account_db)
**Responsibility**:
- Create & manage user accounts
- Maintain account balance (pessimistic locking)
- Account freeze/unfreeze
- Account details retrieval
- Kafka consumer for account events

**Key Features**:
- Account status management (ACTIVE, FROZEN, CLOSED)
- Balance updates with versioning
- Audit timestamp on each update
- Circuit breaker for external calls

**Endpoints**:
- `POST /api/accounts` - Create account
- `GET /api/accounts/{accountId}` - Get account details
- `PUT /api/accounts/{accountId}/balance` - Update balance
- `PUT /api/accounts/{accountId}/freeze` - Freeze account

---

### 4. **Transaction Service** (Port 8003)
**Database**: PostgreSQL (transaction_db)
**Responsibility** (CORE SERVICE):
- Process money transfers (debit + credit)
- Handle deposits & withdrawals
- Transaction validation & idempotency
- Publish transaction events to Kafka
- Implement distributed transaction saga pattern

**Key Features**:
- **Idempotency Key**: Prevents double spending
- **Saga Pattern**: Coordinates distributed transactions
- **Event Sourcing**: Immutable transaction log
- **Compensation Logic**: Rollback on failure
- Resilience4j circuit breaker & retry

**Endpoints**:
- `POST /api/transactions/transfer` - Transfer money
- `POST /api/transactions/deposit` - Deposit
- `POST /api/transactions/withdraw` - Withdraw
- `GET /api/transactions/{transactionId}` - Get status
- `GET /api/transactions/history` - Get user transactions

---

### 5. **Ledger Service** (Port 8004)
**Database**: PostgreSQL (ledger_db)
**Responsibility**:
- Immutable transaction history (append-only)
- Audit trail for compliance
- Source of truth for past transactions
- Kafka consumer for transaction events

**Key Features**:
- Append-only log (never update/delete)
- Timestamps for all entries
- Transaction hashing for integrity
- Monthly statement generation

**Endpoints**:
- `GET /api/ledger/{accountId}/history` - Get transaction history
- `GET /api/ledger/{accountId}/statement` - Get monthly statement
- `GET /api/ledger/audit` - Get audit logs

---

### 6. **Notification Service** (Port 8005)
**Database**: MongoDB (notifications_db)
**Responsibility**:
- Send email/SMS notifications
- Kafka consumer for transaction events
- Notification template management
- Retry logic for failed notifications

**Key Features**:
- Async notification processing
- Template-based emails
- Retry with exponential backoff
- Notification history tracking

**Endpoints**:
- `POST /api/notifications/templates` - Create notification template
- `GET /api/notifications/history/{userId}` - Get notification history

---

### 7. **Fraud Detection Service** (Port 8006)
**Database**: MongoDB (fraud_logs_db)
**Responsibility**:
- Detect suspicious transactions
- Pattern analysis (velocity checks)
- Risk scoring
- Alert generation
- Kafka consumer for transaction events

**Key Features**:
- Real-time transaction pattern analysis
- Velocity checks (transactions/minute)
- Unusual amount detection
- Geographic anomaly detection
- Risk scoring algorithm

**Endpoints**:
- `GET /api/fraud/alerts/{userId}` - Get fraud alerts
- `POST /api/fraud/alerts/{alertId}/resolve` - Resolve alert
- `GET /api/fraud/risk-score/{transactionId}` - Get transaction risk

---

## 🔄 Communication Patterns

### Synchronous (REST/HTTP)
```
Client → API Gateway → Specific Service
│
└─→ Auth Service (login, token validation)
└─→ Account Service (account details)
└─→ Transaction Service (transaction status)
```

### Asynchronous (Kafka Events)
```
Transaction Service (Publisher)
    │
    ├─→ Kafka Topic: transaction.created
    │
    └─→ Subscribers:
         ├─ Account Service (debit/credit)
         ├─ Ledger Service (record transaction)
         ├─ Notification Service (send notification)
         └─ Fraud Service (pattern analysis)
```

---

## 🗄️ Database Strategy

### **Per-Service Database** (Database per Service Pattern)
Each service has its own PostgreSQL database to ensure:
- Loose coupling
- Independent scaling
- Fault isolation

**Databases**:
- `auth_db` → Auth Service
- `account_db` → Account Service
- `transaction_db` → Transaction Service
- `ledger_db` → Ledger Service (PostgreSQL - immutable logs)
- `notifications_db` → MongoDB (Notification Service)
- `fraud_logs_db` → MongoDB (Fraud Service)

---

## 🔐 Security Model

### **JWT Authentication**
```
User Login → Auth Service → JWT Token
             │
             └─→ Token: {userId, email, roles, exp}
                 Secret: Stored in config server / AWS Secrets Manager

API Gateway validates JWT on every request
```

### **Role-Based Access Control (RBAC)**

| Role | Permissions |
|------|------------|
| **CUSTOMER** | Send/Receive money, View own transactions, View balance |
| **ADMIN** | View all transactions, Manage users, Handle fraud alerts, System configuration |

---

## 📨 Kafka Topic Design

### Topics & Event Schemas

| Topic | Producer | Consumers | Event Schema |
|-------|----------|-----------|--------------|
| `transaction.created` | Transaction Service | Account, Ledger, Fraud, Notification | `{transactionId, from, to, amount, timestamp, idempotencyKey}` |
| `transaction.completed` | Transaction Service | Ledger, Notification | `{transactionId, status, completedAt}` |
| `transaction.failed` | Transaction Service | Notification | `{transactionId, reason, failedAt}` |
| `account.created` | Account Service | Ledger, Notification | `{accountId, userId, email, createdAt}` |
| `account.balance_updated` | Account Service | Ledger | `{accountId, balance, updatedAt}` |
| `fraud.detected` | Fraud Service | Notification | `{fraudAlertId, transactionId, riskScore, reason}` |
| `user.registered` | Auth Service | Notification | `{userId, email, registeredAt}` |

---

## 🔄 Transaction Flow (Saga Pattern)

### Transfer Money Flow

```
Client Request: Transfer $100 from A → B

Step 1: API Gateway validates JWT
   ↓
Step 2: Transaction Service receives request
        - Generates idempotencyKey
        - Stores transaction status: PENDING
        ↓
Step 3: Debit Account A (with lock/optimistic versioning)
        - Check balance
        - If insufficient → Compensate & fail
        ↓
Step 4: Debit succeeds → Publish: transaction.created event
        ↓
Step 5: Account Service consumes event
        - Updates balance for Account A (debit)
        - Updates balance for Account B (credit)
        ↓
Step 6: If both succeed → Transaction status: COMPLETED
        - Publish: transaction.completed event
        ↓
Step 7: Ledger Service consumes → Records in immutable log
        ↓
Step 8: Fraud Service consumes → Analyzes risk
        ↓
Step 9: Notification Service consumes → Sends confirmation emails
        ↓
Step 10: Client receives response
```

**Failure Handling**:
- If Account A debit fails → Compensate & retry
- If Account B credit fails → Retry with backoff (Resilience4j)
- If all retries fail → Manual reconciliation via admin

---

## 🛡️ Resilience Patterns

### Circuit Breaker
```
Service A calls Service B
↓
If Service B is down for N consecutive requests (threshold)
  → Circuit breaker opens
  → Requests fail fast (no timeout waste)
  → Fallback logic activated
↓
After wait duration → Try again (half-open state)
```

**Resilience4j Config**:
- Failure threshold: 50%
- Minimum requests: 10
- Wait duration: 30 seconds
- Max attempts: 3

### Retry Mechanism
```
Kafka Consumer fails to process message
  ↓
Retry immediately (backoff: 100ms)
↓
Retry after 1 second
  ↓
Retry after 5 seconds
  ↓
If all retries fail → Move to Dead Letter Queue (DLQ)
  ↓
Admin review & manual processing
```

### Idempotency
```
POST /api/transactions/transfer
{
  "idempotencyKey": "uuid-unique-per-request",
  "from": "ACC001",
  "to": "ACC002",
  "amount": 100
}

If same idempotencyKey arrives twice:
  → Return cached response (no duplicate transaction)
```

---

## 📊 Data Consistency Strategy

### **Eventual Consistency**
- Microservices communicate via Kafka
- Each service updates its own DB independently
- Final consistency achieved within seconds
- Trade-off: Accept temporary inconsistency for availability

### **Event Sourcing**
- All changes stored as immutable events
- Ledger Service is source of truth
- Can replay events to reconstruct state
- Enables audit trail & compliance

---

## 🚀 Deployment & Infrastructure

### Container Orchestration
- Docker: Each service containerized
- Kubernetes: Pod orchestration (optional)
- Or: Docker Compose for local development

### Observability Stack
- **Logging**: ELK Stack (Elasticsearch, Logstash, Kibana)
- **Tracing**: Distributed tracing with Zipkin
- **Metrics**: Micrometer + Prometheus
- **Monitoring**: Grafana dashboards

### Configuration Management
- Spring Cloud Config Server
- Environment variables for sensitive data
- Centralized JWT secret management

---

## Interview Preparation Points

### System Design Questions You Can Answer:
1. **"How do you handle distributed transactions?"**
   - Saga pattern with compensation
   - Idempotency for safety
   - Event-driven consistency

2. **"How do you prevent double-spending?"**
   - Idempotency keys
   - Pessimistic locking on account balance
   - Transactional integrity

3. **"How does the system handle service failures?"**
   - Circuit breaker pattern
   - Retry with exponential backoff
   - Dead letter queues

4. **"How do you scale this system?"**
   - Database sharding by accountId
   - Kafka partitions for parallel processing
   - Horizontal pod autoscaling

5. **"What's your security approach?"**
   - JWT with refresh tokens
   - RBAC at API Gateway level
   - Encrypted sensitive data at rest

6. **"How do you audit transactions?"**
   - Immutable ledger (append-only)
   - Event sourcing
   - Kafka audit trail

---

## 📈 Scalability Considerations

### Horizontal Scaling
- Transaction Service: Multiple instances with Kafka partitions
- Account Service: Load-balanced replicas
- Database: Sharding by userId/accountId

### Data Partitioning
- Kafka: Partitions by `accountId` for ordering
- DB: Hash partition by `userId` (1000+ shards for billions of transactions)

### Caching Strategy
- Redis cache for frequently accessed accounts
- Cache invalidation on balance updates
- TTL: 5 minutes for account data

---

## 🔗 Integration Points

**External Services** (for production):
- Email Service: AWS SES / Sendgrid
- SMS Service: AWS SNS / Twilio
- KYC/AML: Third-party verification
- Payment Gateway: NEFT/RTGS integration

