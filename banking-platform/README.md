# 🏦 Distributed Banking Microservices Platform

> **Real-world fintech backend system for interview preparation** - A production-grade distributed banking platform demonstrating microservices architecture, event-driven design, and distributed systems concepts.

## 📋 Table of Contents
- [Overview](#overview)
- [Architecture](#architecture)
- [Features](#features)
- [Tech Stack](#tech-stack)
- [Quick Start](#quick-start)
- [Project Structure](#project-structure)
- [Key Concepts](#key-concepts)
- [Interview Preparation](#interview-preparation)
- [Documentation](#documentation)

---

## 🎯 Overview

This project simulates a real banking backend similar to **PhonePe** or **traditional bank transaction systems**. It's designed for backend system design interview preparation and demonstrates:

- ✅ **Microservices Architecture** - 7 independent services with separated concerns
- ✅ **Event-Driven Design** - Apache Kafka for async communication
- ✅ **Distributed Transactions** - Saga pattern with compensation logic
- ✅ **Security** - JWT authentication + Role-Based Access Control (RBAC)
- ✅ **Resilience** - Circuit breakers, retry logic, fault tolerance
- ✅ **Scalability** - Database per service, horizontal scaling ready
- ✅ **Observability** - Logging, tracing, metrics
- ✅ **Data Consistency** - Eventual consistency with event sourcing

---

## 🏗️ Architecture

### System Diagram
```
┌─────────────────────────────────┐
│        CLIENT LAYER             │
│  (Web/Mobile - React Frontend)  │
└────────────────┬────────────────┘
                 │ HTTP/REST
         ┌───────▼────────┐
         │  API Gateway   │ ◄─── JWT Auth Filter
         │  (Port 8080)   │
         └───────┬────────┘
                 │
    ┌────────────┼────────────┐
    │            │            │
┌───▼───────┐ ┌──▼──────┐ ┌──▼───────────┐
│ Auth Svc  │ │Account  │ │ Transaction  │
│ (8001)    │ │ Svc     │ │ Service      │
│           │ │(8002)   │ │ (8003)       │
└───────────┘ └─────────┘ └──────────────┘
    │             │              │
    └─────────────┼──────────────┘
                  │
        ┌─────────▼──────────┐
        │  KAFKA (Event Bus) │ ◄─── Async messaging
        └─────────┬──────────┘
                  │
    ┌─────────────┼─────────────┐
    │             │             │
┌───▼───────┐ ┌──▼──────┐ ┌───▼────────┐
│ Ledger    │ │ Notif   │ │ Fraud      │
│ Svc       │ │ Svc     │ │ Service    │
│ (8004)    │ │(8005)   │ │ (8006)     │
└───────────┘ └─────────┘ └────────────┘
    │             │             │
┌───▼───────┬──────▼───┬───────▼────────┐
│ Ledger DB │ Mongo DB │ Mongo DB       │
│(PostgreSQL)           │(Notifications)│(Fraud)
└───────────┴────────┬──┴────────────────┘
                     │
            ┌────────▼─────────┐
            │   MongoDB        │
            │(Notifications)   │
            └──────────────────┘
```

---

## ✨ Features

### Core Banking Features
- ✅ User registration & authentication (JWT)
- ✅ Account creation & management
- ✅ Money transfer (P2P transactions)
- ✅ Deposits & withdrawals
- ✅ Transaction history & statements
- ✅ Account freeze/unfreeze
- ✅ KYC verification

### System Features
- ✅ **Distributed transactions** with saga pattern
- ✅ **Idempotency** to prevent double spending
- ✅ **Event sourcing** for audit trail
- ✅ **Circuit breaker** for resilience
- ✅ **Retry mechanism** with exponential backoff
- ✅ **Fraud detection** with risk scoring
- ✅ **Email/SMS notifications** via async Kafka events
- ✅ **Role-based access control** (CUSTOMER, ADMIN)

---

## 🛠️ Tech Stack

### Backend
| Component | Technology | Version | Purpose |
|-----------|-----------|---------|---------|
| Language | Java | 17+ | Core language |
| Framework | Spring Boot | 3.2.0 | Application framework |
| Gateway | Spring Cloud Gateway | 4.0.x | API Gateway |
| Security | Spring Security | 3.2.0 | Authentication/Authorization |
| ORM | Spring Data JPA | 3.2.0 | Data persistence |
| Database | PostgreSQL | 15+ | Relational DB for services |
| Cache DB | MongoDB | 6.0+ | Document DB for logs |
| Messaging | Apache Kafka | 3.5+ | Event streaming |
| Resilience | Resilience4j | 2.1.0 | Circuit breaker, retry |
| JWT | JJWT | 0.12.3 | Token management |

### Frontend (Optional)
| Component | Technology | Purpose |
|-----------|-----------|---------|
| UI Framework | React | 18.x | UI components |
| HTTP Client | Axios | API calls |
| State Mgmt | Redux | State management |
| Styling | Tailwind CSS | Styling |

### Infrastructure
| Component | Technology | Purpose |
|-----------|-----------|---------|
| Containerization | Docker | Container images |
| Orchestration | Docker Compose | Local orchestration |
| Monitoring | Prometheus | Metrics collection |
| Visualization | Grafana | Dashboard |
| Logging | ELK Stack | Centralized logging |

---

## 🚀 Quick Start

### Prerequisites
```bash
# Required
- Java 17+
- Maven 3.9+
- Docker & Docker Compose 24+
- Git

# Optional
- PostgreSQL 15+ (if not using Docker)
- MongoDB 6.0+ (if not using Docker)
- Kafka 3.5+ (if not using Docker)
```

### Step 1: Clone & Setup
```bash
# Clone repository
git clone <repo-url>
cd banking-platform

# Build all services
mvn clean install

# Start infrastructure (PostgreSQL, Kafka, MongoDB)
docker-compose up -d

# Wait for services to be ready
sleep 30

# Create Kafka topics
bash config/create-topics.sh

# Initialize databases
psql -h localhost -U postgres -f config/init-databases.sql
```

### Step 2: Start Services
```bash
# Terminal 1: API Gateway
cd services/api-gateway && mvn spring-boot:run

# Terminal 2: Auth Service
cd services/auth-service && mvn spring-boot:run

# Terminal 3: Account Service
cd services/account-service && mvn spring-boot:run

# Terminal 4: Transaction Service
cd services/transaction-service && mvn spring-boot:run

# Terminal 5: Ledger Service
cd services/ledger-service && mvn spring-boot:run

# Terminal 6: Notification Service
cd services/notification-service && mvn spring-boot:run

# Terminal 7: Fraud Service
cd services/fraud-service && mvn spring-boot:run
```

### Step 3: Test the System
```bash
# Register a user
curl -X POST http://localhost:8080/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "john@example.com",
    "password": "SecurePass123!",
    "fullName": "John Doe",
    "phone": "+1234567890"
  }'

# Login
curl -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "john@example.com",
    "password": "SecurePass123!"
  }'
# Copy the accessToken from response

# Create account (use token from login response)
curl -X POST http://localhost:8080/api/accounts \
  -H "Authorization: Bearer <YOUR_JWT_TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{
    "accountType": "SAVINGS",
    "initialDeposit": 1000.00,
    "currency": "USD"
  }'
```

### Step 4: Monitor Services
- **Prometheus**: http://localhost:9090 (metrics)
- **Grafana**: http://localhost:3000 (dashboards, admin/admin)
- **Kafka UI**: http://localhost:8888 (Kafka topics)

---

## 📁 Project Structure

```
banking-platform/
├── ARCHITECTURE.md                    # System design document
├── docker-compose.yml                # Docker setup
├── pom.xml                           # Parent POM
│
├── docs/
│   ├── DATABASE_SCHEMA.md           # Complete DB schemas
│   ├── KAFKA_DESIGN.md              # Kafka topics & design
│   ├── API_ENDPOINTS.md             # REST API documentation
│   └── IMPLEMENTATION_GUIDE.md       # Step-by-step build guide
│
├── config/
│   ├── init-databases.sql           # Database initialization
│   ├── create-topics.sh             # Kafka topic creation
│   ├── prometheus.yml               # Prometheus config
│   └── fluent-bit.conf              # Logging config
│
├── services/
│   ├── api-gateway/
│   │   ├── pom.xml
│   │   └── src/main/java/com/banking/gateway/
│   │       ├── GatewayApplication.java
│   │       ├── config/
│   │       │   ├── SecurityConfig.java      # JWT filter
│   │       │   └── GatewayConfig.java       # Routing rules
│   │       ├── filter/
│   │       │   ├── JwtAuthFilter.java
│   │       │   └── RequestLoggingFilter.java
│   │       └── exception/
│   │           └── GlobalExceptionHandler.java
│   │
│   ├── auth-service/
│   │   ├── pom.xml
│   │   └── src/main/java/com/banking/auth/
│   │       ├── AuthApplication.java
│   │       ├── controller/AuthController.java
│   │       ├── service/
│   │       │   ├── AuthService.java         # Business logic
│   │       │   ├── UserService.java
│   │       │   └── JwtTokenService.java
│   │       ├── repository/
│   │       │   ├── UserRepository.java
│   │       │   └── RefreshTokenRepository.java
│   │       ├── entity/
│   │       │   ├── User.java
│   │       │   └── RefreshToken.java
│   │       ├── security/
│   │       │   └── JwtTokenProvider.java
│   │       ├── dto/
│   │       │   ├── RegisterRequest.java
│   │       │   ├── LoginRequest.java
│   │       │   └── LoginResponse.java
│   │       ├── event/
│   │       │   └── UserRegisteredEvent.java
│   │       └── exception/
│   │           ├── UserAlreadyExistsException.java
│   │           └── InvalidCredentialsException.java
│   │
│   ├── account-service/          # Similar structure
│   ├── transaction-service/      # Similar structure
│   ├── ledger-service/           # Similar structure
│   ├── notification-service/     # Similar structure
│   └── fraud-service/            # Similar structure
│
└── frontend/                    # React frontend (optional)
    ├── public/
    ├── src/
    │   ├── components/
    │   │   ├── Login.jsx
    │   │   ├── Dashboard.jsx
    │   │   ├── TransferMoney.jsx
    │   │   └── TransactionHistory.jsx
    │   ├── services/
    │   │   └── api.js
    │   └── App.jsx
    └── package.json
```

---

## 🧠 Key Concepts

### 1. Microservices Architecture
- **Service Decomposition**: Each service owns its data and logic
- **API Gateway**: Single entry point for clients
- **Communication**: REST for sync, Kafka for async
- **Database per Service**: No shared databases (loose coupling)

### 2. Event-Driven Design
```
Transaction Service publishes: "transaction.created"
    ↓
Consumed by:
  - Account Service (debit/credit)
  - Ledger Service (record)
  - Fraud Service (analyze)
  - Notification Service (notify)
```

### 3. Saga Pattern (Distributed Transactions)
```
Transaction Flow:
1. Transaction Service: Status = PENDING
2. Account Service: Debit from Account A
3. Account Service: Credit to Account B
4. If both succeed → Transaction = COMPLETED
5. If either fails → Compensate (rollback)
```

### 4. Idempotency
```
POST /api/transactions/transfer
{
  "idempotencyKey": "uuid-unique-per-transaction",
  ...
}

Same request twice → Same response (no duplicate)
Prevents double-spending via database unique constraint
```

### 5. Circuit Breaker Pattern
```
Service A → Calls Service B
  ├─ Threshold failures (50%) → Circuit OPENS
  ├─ Requests fail fast (no timeout waste)
  └─ After wait duration → Try again (HALF-OPEN)
```

### 6. Event Sourcing
```
Instead of storing state:
  Account balance = $1000

Store events:
  Event 1: Deposit $500 → Balance = $500
  Event 2: Transfer $50 → Balance = $450
  Event 3: Deposit $1000 → Balance = $1450

Can replay to get any historical state
```

---

## 🎯 Interview Preparation

### System Design Questions to Master

#### Q1: "Explain your banking system architecture"
**Answer Structure**:
1. Start with problem statement (transfer money safely in distributed system)
2. Explain microservices decomposition (7 services by domain)
3. Walk through example flow (user transfer → multiple services)
4. Discuss tradeoffs (eventual consistency vs strong consistency)
5. Explain resilience patterns (circuit breaker, retry, idempotency)

#### Q2: "How do you prevent double spending?"
**Answer**:
- Idempotency keys in request
- Database unique constraint on idempotency_key
- Cached response within 24 hours
- Version numbers on balance (optimistic locking)

#### Q3: "How do you handle distributed transactions?"
**Answer**:
- Saga pattern with compensation
- Two-phase commit (if needed for critical transactions)
- Event-driven consistency
- Order of operations: Debit first, then Credit
- Retry logic for failed operations

#### Q4: "What if Account Service is down?"
**Answer**:
- API Gateway detects failure
- Circuit breaker opens
- Return 503 Service Unavailable
- After wait duration, try half-open state
- Clients can retry with exponential backoff
- Kafka events stored, processed when service recovers

#### Q5: "How do you scale this system?"
**Answer**:
- **Transaction Service**: Multiple instances, Kafka partitions by accountId
- **Database**: Sharding by userId (1000+ shards for billions)
- **Account Service**: Cache with Redis (5-minute TTL)
- **API Gateway**: Load balancer (round-robin)
- **Horizontal Scaling**: Kubernetes auto-scaling

#### Q6: "How do you detect fraud?"
**Answer**:
- Real-time pattern analysis on transaction events
- Velocity checks (5 transactions/minute = suspicious)
- Amount anomaly (300% above average)
- New recipient detection
- Geographic anomaly detection
- Risk scoring (0-100)

#### Q7: "Security approach?"
**Answer**:
- JWT with RS256 signature (RS256 > HS256)
- Refresh tokens separate from access tokens
- RBAC: CUSTOMER, ADMIN roles
- JWT validation on API Gateway
- Rate limiting per user/IP
- Encrypted sensitive data (SSN, passwords)
- HTTPS for all communication

#### Q8: "How do you audit transactions?"
**Answer**:
- Immutable ledger (append-only, never delete)
- Event sourcing for all changes
- Timestamps on every entry
- User attribution
- Cannot be modified for compliance

---

### Technical Deep Dives

#### Topic 1: Distributed Transactions
- Saga pattern vs Two-Phase Commit
- Compensation logic for rollback
- Idempotency in retries
- Event sourcing for recovery

#### Topic 2: Event-Driven Architecture
- Kafka partitioning strategy
- Consumer groups
- Dead Letter Queues
- Retention policies
- Compression (snappy vs gzip)

#### Topic 3: Resilience Patterns
- Circuit breaker (open/half-open/closed)
- Retry with exponential backoff
- Timeout configuration
- Bulkhead pattern
- Fallback strategies

#### Topic 4: Scalability
- Database sharding strategies
- Caching layers (Redis)
- Load balancing
- Horizontal vs vertical scaling
- Batch processing for analytics

#### Topic 5: Database Design
- Database per service
- Event sourcing
- CQRS (if query performance needed)
- Replication & backup
- Backup recovery procedures

---

### Practice Questions

1. **Design a payment system for 100M users**
   - How would you partition data?
   - What's your QPS target?
   - How do you handle peak load?

2. **The transaction service is getting slow. What could cause this?**
   - Database queries unoptimized
   - Kafka lag in consumers
   - Network latency to dependent services
   - Memory issues

3. **How do you do zero-downtime deployment?**
   - Blue-green deployment
   - Rolling deployment
   - Database migrations without downtime
   - Feature flags

4. **A customer claims they didn't receive their money. How do you investigate?**
   - Check ledger (immutable source of truth)
   - Check Kafka events in order
   - Check transaction status in transaction_db
   - Reconciliation procedure

5. **Your notification service is 10 minutes behind. How do you fix it?**
   - Check Kafka lag
   - Increase consumer instances
   - Increase batch size
   - Check database performance
   - Move to DLQ for failed messages

---

## 📚 Documentation

### Available Docs
1. **[ARCHITECTURE.md](ARCHITECTURE.md)** - Complete system design (read first!)
2. **[DATABASE_SCHEMA.md](docs/DATABASE_SCHEMA.md)** - All database schemas per service
3. **[KAFKA_DESIGN.md](docs/KAFKA_DESIGN.md)** - Event design & configurations
4. **[API_ENDPOINTS.md](docs/API_ENDPOINTS.md)** - All REST endpoints with examples
5. **[IMPLEMENTATION_GUIDE.md](docs/IMPLEMENTATION_GUIDE.md)** - Step-by-step setup

---

## 🔧 Common Commands

```bash
# Build & Test
mvn clean install
mvn test
mvn integration-test

# Run services
mvn spring-boot:run

# Docker
docker-compose up -d
docker-compose down
docker-compose logs -f service-name

# Database
psql -h localhost -U postgres -d auth_db
mongo --host localhost:27017

# Kafka
docker exec kafka kafka-topics --list --bootstrap-server kafka:9092
docker exec kafka kafka-console-consumer --bootstrap-server kafka:9092 --topic transaction.created --from-beginning

# Curl Examples
curl http://localhost:8080/api/auth/validate -H "Authorization: Bearer TOKEN"
```

---

## 📊 Performance Metrics

### Expected Throughput
- **Transactions**: 10,000 TPS (per service instance)
- **API Latency**: p95 < 100ms
- **Kafka**: 1M events/sec
- **Database**: 1000 queries/sec per node

### Resource Allocation
- **Auth Service**: 2 instances, 2GB RAM
- **Transaction Service**: 4 instances, 4GB RAM
- **Notification Service**: 2 instances, 1GB RAM
- **PostgreSQL**: 8GB RAM, 100GB storage
- **Kafka**: 3 brokers, 2GB RAM each

---

## 🤝 Contributing

To add new features:
1. Create a new branch
2. Implement following the existing patterns
3. Add tests
4. Update documentation
5. Create PR

---

## 📄 License

MIT License - See LICENSE file

---

## ❓ FAQ

**Q: Can I run this on my local machine?**
A: Yes! Docker Compose handles all infrastructure. 16GB RAM recommended.

**Q: How close is this to production?**
A: 80% production-ready. Missing: AML/KYC, payment gateway integration, legal compliance features.

**Q: How do I add a new service?**
A: Follow the pattern in existing services, add Kafka topics, update API Gateway routing.

**Q: How do I deploy to cloud?**
A: See `docs/DEPLOYMENT.md` for AWS/Azure/GCP guides.

**Q: Can I use MySQL instead of PostgreSQL?**
A: Yes, update datasource config and replace PostgreSQL driver with MySQL.

---

## 👨‍💼 Interview Tips

1. **Understand, don't memorize** - Know WHY we chose each technology
2. **Explain tradeoffs** - Why Kafka over RabbitMQ? Why Saga over 2PC?
3. **Scale your thinking** - What breaks at 1M users? 1B users?
4. **Handle failures** - What if database crashes? Network partitions?
5. **Show ownership** - How would you monitor this? Debug issues?

---

## 📞 Support

For questions or issues:
1. Check documentation first
2. Search GitHub issues
3. Create a new issue with details

---

**Happy Coding! 🚀**

For system design interview preparation, this project demonstrates:
- ✅ Microservices design thinking
- ✅ Event-driven architecture
- ✅ Distributed systems challenges
- ✅ Resilience & fault tolerance
- ✅ Real-world tradeoffs
- ✅ Production-grade thinking

**Good luck with your interviews!**

aaaaaaaaa
ssssss
eeeeee
eeee
rrrrr
tttttttt
yyyyyyy
uuuuuuuu
iiiiiiiiiii
ooooooo
zzzzzzzzz
cccc

sssssssssss
sssssssssss
qqqqqqqqqq
wwwwww
eeeeee
fffffffff
fffffffff
wwwwwwww
11111111
2222222
33333333
333
44444444
55555555
666666
77777777
88888888
99999
