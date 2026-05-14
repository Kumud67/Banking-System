# 🚀 Running the Application Locally

Complete guide to set up and run the Distributed Banking Microservices Platform on your local machine.

---

## 📋 Quick Start (Choose One Option)

### **Option 1: Fully Automated (Easiest - 5 minutes)**

```bash
cd banking-platform
./quick-start.sh
```

This script will:
- ✅ Check prerequisites (Docker, Maven, Java)
- ✅ Start all containers
- ✅ Initialize databases
- ✅ Create Kafka topics
- ✅ Build all services
- ✅ Print service URLs

**On Windows (PowerShell):**
```powershell
# Run as script
& ".\quick-start.sh"

# Or run bash directly
bash quick-start.sh
```

---

### **Option 2: Docker Only (10 minutes)**

If you only want to test the infrastructure without building services:

```bash
cd banking-platform
docker-compose up -d
sleep 30
bash config/create-topics.sh
```

---

### **Option 3: Complete Manual Setup (20 minutes)**

Full step-by-step control over each component.

---

## ✅ Prerequisites Checklist

Before starting, verify you have:

```bash
# 1. Docker & Docker Compose
docker --version          # Docker 20.10+ required
docker-compose --version  # Docker Compose 2.0+ required

# 2. Java Development Kit
java -version            # Java 17 or higher required

# 3. Maven
mvn -version             # Apache Maven 3.8+ required

# 4. Sufficient disk space
# Required: ~10GB for Docker images + databases
```

### **Installation Links**

| Tool | Download |
|------|----------|
| **Docker** | https://www.docker.com/products/docker-desktop |
| **Java 17** | https://www.oracle.com/java/technologies/downloads/#java17 |
| **Maven** | https://maven.apache.org/download.cgi |

---

## 🔧 Complete Manual Setup

### **Step 1: Start Infrastructure (5 minutes)**

Start all Docker containers:

```bash
cd banking-platform
docker-compose up -d
```

**What gets started:**
- PostgreSQL (4 instances) - Ports 5432-5435
- MongoDB (2 instances) - Ports 27017-27018
- Kafka + Zookeeper - Ports 9092, 2181
- Prometheus - Port 9090
- Grafana - Port 3000
- Redis - Port 6379
- Kafka UI - Port 8888

**Verify containers are running:**

```bash
docker-compose ps
```

**Expected output:**
```
NAME                COMMAND                  SERVICE         STATUS
postgres-auth       "docker-entrypoint..." postgres        Up 30s (healthy)
postgres-account    "docker-entrypoint..." postgres        Up 30s (healthy)
postgres-trans      "docker-entrypoint..." postgres        Up 30s (healthy)
postgres-ledger     "docker-entrypoint..." postgres        Up 30s (healthy)
mongodb-notif       "docker-entrypoint..." mongodb         Up 30s (healthy)
mongodb-fraud       "docker-entrypoint..." mongodb         Up 30s (healthy)
zookeeper           "/docker-entrypoint..." zookeeper      Up 35s (healthy)
kafka               "/docker-entrypoint..." kafka          Up 25s (healthy)
prometheus          "/bin/prometheus..."    prometheus     Up 20s
grafana             "/run.sh"               grafana        Up 15s
redis               "redis-server"          redis          Up 10s
kafka-ui            "sh -c java..."         kafka-ui       Up 5s
```

**Troubleshooting: Container won't start?**
```bash
# Check container logs
docker-compose logs postgres-auth
docker-compose logs kafka

# Restart all containers
docker-compose restart

# Complete rebuild
docker-compose down
docker-compose up -d --build
```

---

### **Step 2: Initialize Databases (2 minutes)**

Create all database schemas, tables, and permissions.

**Option A: Using Docker exec**
```bash
docker exec postgres-auth psql -U postgres -f /docker-entrypoint-initdb.d/init.sql
```

**Option B: Direct psql connection**
```bash
# Windows PowerShell:
$env:PGPASSWORD = 'postgres'
psql -h localhost -U postgres -f config/init-databases.sql

# macOS/Linux:
PGPASSWORD=postgres psql -h localhost -U postgres -f config/init-databases.sql
```

**Verify databases created:**

```bash
# Windows:
$env:PGPASSWORD = 'postgres'
psql -h localhost -U postgres -l

# macOS/Linux:
PGPASSWORD=postgres psql -h localhost -U postgres -l
```

**Expected output shows these databases:**
```
auth_db       | postgres | UTF8
account_db    | postgres | UTF8
transaction_db| postgres | UTF8
ledger_db     | postgres | UTF8
```

**Verify tables in auth_db:**
```bash
# Windows:
$env:PGPASSWORD = 'postgres'
psql -h localhost -U postgres -d auth_db -c "\dt"

# macOS/Linux:
PGPASSWORD=postgres psql -h localhost -U postgres -d auth_db -c "\dt"
```

Should show tables:
- users
- refresh_tokens
- audit_logs

---

### **Step 3: Create Kafka Topics (1 minute)**

Initialize 15 Kafka topics with proper configurations.

```bash
bash config/create-topics.sh
```

**Or manually create main topics:**

```bash
# Windows (using docker exec):
docker exec kafka kafka-topics.sh --create `
  --bootstrap-server kafka:9092 `
  --topic transaction.created `
  --partitions 10 `
  --replication-factor 1

# macOS/Linux:
docker exec kafka kafka-topics.sh --create \
  --bootstrap-server kafka:9092 \
  --topic transaction.created \
  --partitions 10 \
  --replication-factor 1
```

**Verify topics created:**

```bash
docker exec kafka kafka-topics.sh --list --bootstrap-server kafka:9092
```

Should show these topics:
```
transaction.created
transaction.completed
transaction.failed
account.created
account.balance_updated
account.frozen
fraud.detected
fraud.alert.resolved
user.registered
user.updated
notification.sent
notification.failed
notification.retry
dlq.failed-events
dlq.processing-errors
```

---

### **Step 4: Build All Services (5-10 minutes)**

Compile all microservices with Maven.

```bash
cd banking-platform
mvn clean install -DskipTests
```

**Or build individual services:**

```bash
# Build only Auth Service
mvn -pl services/auth-service clean install -DskipTests

# Build multiple services
mvn -pl services/auth-service,services/account-service clean install -DskipTests
```

**Expected output:**
```
[INFO] BUILD SUCCESS
[INFO] Total time: 45s
[INFO] Finished at: 2026-05-14T...
```

**If build fails:**
```bash
# Check Java version (must be 17+)
java -version

# Clear Maven cache
mvn clean

# Build with verbose output
mvn clean install -DskipTests -X
```

---

### **Step 5: Start Microservices**

Each service runs on its own port. Start them in separate terminals.

#### **Service Ports Reference**

| Service | Port | Command |
|---------|------|---------|
| API Gateway | 8080 | `mvn -pl services/api-gateway spring-boot:run` |
| Auth Service | 8001 | `mvn -pl services/auth-service spring-boot:run` |
| Account Service | 8002 | `mvn -pl services/account-service spring-boot:run` |
| Transaction Service | 8003 | `mvn -pl services/transaction-service spring-boot:run` |
| Ledger Service | 8004 | `mvn -pl services/ledger-service spring-boot:run` |
| Notification Service | 8005 | `mvn -pl services/notification-service spring-boot:run` |
| Fraud Service | 8006 | `mvn -pl services/fraud-service spring-boot:run` |

---

#### **Terminal 1 - API Gateway (Entry Point)**

```bash
cd banking-platform
mvn -pl services/api-gateway spring-boot:run
```

**Expected output:**
```
2026-05-14 10:30:45.123 INFO 12345 --- [main] com.banking.gateway.GatewayApplication  : Started GatewayApplication on port 8080
```

---

#### **Terminal 2 - Auth Service**

```bash
cd banking-platform
mvn -pl services/auth-service spring-boot:run
```

**Expected output:**
```
2026-05-14 10:31:00.456 INFO 12346 --- [main] com.banking.auth.AuthApplication : Started AuthApplication on port 8001
```

---

#### **Terminal 3 - Account Service**

```bash
cd banking-platform
mvn -pl services/account-service spring-boot:run
```

---

#### **Terminal 4 - Transaction Service**

```bash
cd banking-platform
mvn -pl services/transaction-service spring-boot:run
```

---

#### **Terminal 5 - Ledger Service**

```bash
cd banking-platform
mvn -pl services/ledger-service spring-boot:run
```

---

#### **Terminal 6 - Notification Service**

```bash
cd banking-platform
mvn -pl services/notification-service spring-boot:run
```

---

#### **Terminal 7 - Fraud Service**

```bash
cd banking-platform
mvn -pl services/fraud-service spring-boot:run
```

---

### **Step 6: Verify All Services Are Running**

Check health endpoints in a new terminal:

```bash
# Check each service
curl http://localhost:8001/actuator/health    # Auth Service
curl http://localhost:8002/actuator/health    # Account Service
curl http://localhost:8003/actuator/health    # Transaction Service
curl http://localhost:8004/actuator/health    # Ledger Service
curl http://localhost:8005/actuator/health    # Notification Service
curl http://localhost:8006/actuator/health    # Fraud Service
curl http://localhost:8080/actuator/health    # API Gateway
```

**Expected response (all services):**
```json
{
  "status": "UP",
  "components": {
    "db": {
      "status": "UP"
    },
    "kafkaStream": {
      "status": "UP"
    }
  }
}
```

---

## 🧪 Test the Application

Once all services are running, test the complete flow:

### **1. Register a New User**

```bash
curl -X POST http://localhost:8080/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user1@example.com",
    "password": "SecurePassword123!",
    "name": "John Doe"
  }'
```

**Expected response:**
```json
{
  "userId": "550e8400-e29b-41d4-a716-446655440000",
  "email": "user1@example.com",
  "name": "John Doe",
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "expiresIn": 3600
}
```

### **2. Login and Get Token**

```bash
# Windows PowerShell:
$response = curl -X POST http://localhost:8080/api/auth/login `
  -H "Content-Type: application/json" `
  -d '{
    "email": "user1@example.com",
    "password": "SecurePassword123!"
  }' | ConvertFrom-Json

$TOKEN = $response.token
echo $TOKEN

# macOS/Linux:
TOKEN=$(curl -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user1@example.com",
    "password": "SecurePassword123!"
  }' | jq -r '.token')

echo $TOKEN
```

**Expected response:**
```json
{
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "expiresIn": 3600
}
```

### **3. Create Bank Account**

```bash
# Using the token from previous step
curl -X POST http://localhost:8080/api/accounts \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "accountNumber": "ACC001",
    "accountType": "SAVINGS",
    "initialBalance": 5000.00,
    "currency": "USD"
  }'
```

**Expected response:**
```json
{
  "accountId": "a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d",
  "userId": "550e8400-e29b-41d4-a716-446655440000",
  "accountNumber": "ACC001",
  "balance": 5000.00,
  "status": "ACTIVE",
  "createdAt": "2026-05-14T10:35:20Z"
}
```

**Save the accountId for next step:**
```bash
# Windows PowerShell:
$accountId1 = "a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d"

# macOS/Linux:
export ACCOUNT_ID_1="a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d"
```

### **4. Create Second Account (for transfer)**

Register another user and create account:

```bash
# Register second user
curl -X POST http://localhost:8080/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user2@example.com",
    "password": "SecurePassword456!",
    "name": "Jane Smith"
  }'

# Get token for user2
TOKEN2=$(curl -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user2@example.com",
    "password": "SecurePassword456!"
  }' | jq -r '.token')

# Create account for user2
curl -X POST http://localhost:8080/api/accounts \
  -H "Authorization: Bearer $TOKEN2" \
  -H "Content-Type: application/json" \
  -d '{
    "accountNumber": "ACC002",
    "accountType": "SAVINGS",
    "initialBalance": 2000.00,
    "currency": "USD"
  }'
```

Save the second account ID.

### **5. Transfer Money (Core Business Logic)**

```bash
# Transfer $100 from user1 account to user2 account
curl -X POST http://localhost:8080/api/transactions/transfer \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "fromAccountId": "a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d",
    "toAccountId": "b2c3d4e5-f6a7-4b5c-8d9e-1f2a3b4c5d6e",
    "amount": 100.00,
    "description": "Payment for services",
    "idempotencyKey": "txn-001-unique-key-12345"
  }'
```

**Expected response:**
```json
{
  "transactionId": "txn-550e8400-e29b-41d4-a716-446655440001",
  "fromAccountId": "a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d",
  "toAccountId": "b2c3d4e5-f6a7-4b5c-8d9e-1f2a3b4c5d6e",
  "amount": 100.00,
  "status": "COMPLETED",
  "createdAt": "2026-05-14T10:40:15Z",
  "completedAt": "2026-05-14T10:40:16Z"
}
```

### **6. Check Transaction History**

```bash
curl -X GET http://localhost:8080/api/transactions/history \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json"
```

### **7. Get Account Balance**

```bash
curl -X GET "http://localhost:8080/api/accounts/a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json"
```

---

## 📊 Access Monitoring & Management Tools

### **Grafana (Dashboards)**
```
URL: http://localhost:3000
Username: admin
Password: admin
```

Navigate to:
- Dashboards → Banking System Dashboard (if configured)
- Or create new dashboard for metrics

---

### **Prometheus (Metrics)**
```
URL: http://localhost:9090
```

Query examples:
- `rate(http_requests_total[5m])` - Request rate
- `jvm_memory_used_bytes` - JVM memory usage
- `process_uptime_seconds` - Service uptime

---

### **Kafka UI (Message Browser)**
```
URL: http://localhost:8888
```

Features:
- View all topics
- Browse messages in real-time
- Check consumer groups
- Monitor lag

---

### **PostgreSQL Databases**
```
Host: localhost
Ports:
  - 5432: auth_db
  - 5433: account_db
  - 5434: transaction_db
  - 5435: ledger_db
Username: postgres
Password: postgres
```

Connect with pgAdmin or DBeaver:
```
Server: localhost
Port: 5432
Database: auth_db
Username: postgres
Password: postgres
```

---

### **MongoDB Databases**
```
Connection String:
mongodb://admin:admin@localhost:27017

Collections:
- notifications (notifications_db)
- fraud_alerts (fraud_logs_db)
```

---

### **Redis Cache**
```
Host: localhost
Port: 6379
```

Check cache:
```bash
docker exec redis redis-cli
> KEYS *
> GET account:ACC001:balance
> FLUSHDB
```

---

## ⏱️ Expected Setup Time

| Step | Estimated Time |
|------|-----------------|
| Prerequisites check | 5 min |
| Docker infrastructure startup | 2 min |
| Database initialization | 1 min |
| Kafka topics creation | 1 min |
| Maven build (all services) | 5-10 min |
| Service startup (all 7) | 2-3 min |
| **Total First Time** | **16-24 min** |
| **Subsequent Runs** | **5-7 min** |

---

## 🛑 Stop & Cleanup

### **Stop All Services**

```bash
# Press Ctrl+C in each terminal running a service

# Or kill specific processes:
# Windows PowerShell:
Stop-Process -Name "java" -Force

# macOS/Linux:
killall java
```

### **Stop Docker Containers**

```bash
cd banking-platform
docker-compose stop
```

### **Remove Everything (Data Loss!)**

```bash
cd banking-platform
# Stop and remove containers
docker-compose down

# Also remove volumes (delete databases)
docker-compose down -v

# Clean up images (optional)
docker-compose down -v --rmi all
```

---

## ❌ Troubleshooting Guide

### **Problem: Port Already in Use**

```bash
# Find process using port 8001
# Windows:
netstat -ano | findstr :8001

# macOS/Linux:
lsof -i :8001

# Kill the process
# Windows:
taskkill /PID <PID> /F

# macOS/Linux:
kill -9 <PID>
```

**Solution: Use different port**
```yaml
# In services/auth-service/src/main/resources/application.yml
server:
  port: 8011  # Changed from 8001
```

---

### **Problem: Docker Container Won't Start**

```bash
# Check container logs
docker-compose logs postgres-auth
docker-compose logs kafka

# Check available disk space
df -h  # macOS/Linux
Get-Volume  # Windows

# Restart Docker daemon
# Docker Desktop: Quit and restart

# Rebuild containers
docker-compose down
docker-compose up -d --build
```

---

### **Problem: Cannot Connect to Database**

```bash
# Verify PostgreSQL container is running
docker ps | grep postgres

# Check PostgreSQL logs
docker-compose logs postgres-auth

# Test connection
# Windows PowerShell:
$env:PGPASSWORD = 'postgres'
psql -h localhost -U postgres -d auth_db -c "SELECT 1;"

# macOS/Linux:
PGPASSWORD=postgres psql -h localhost -U postgres -d auth_db -c "SELECT 1;"
```

---

### **Problem: Kafka Topics Not Created**

```bash
# Check Kafka logs
docker-compose logs kafka

# Check if topics exist
docker exec kafka kafka-topics.sh --list --bootstrap-server kafka:9092

# Manually create a topic
docker exec kafka kafka-topics.sh --create \
  --bootstrap-server kafka:9092 \
  --topic test-topic \
  --partitions 1 \
  --replication-factor 1
```

---

### **Problem: Service Won't Start - Compilation Error**

```bash
# Clean build
mvn clean install -DskipTests

# Check Java version (must be 17+)
java -version

# Check Maven version (3.8+)
mvn -version

# Verbose build output
mvn clean install -DskipTests -X

# Check local Maven repository
rm -rf ~/.m2/repository/com/banking
mvn clean install -DskipTests
```

---

### **Problem: Out of Memory**

```bash
# Increase Docker memory limit
# Docker Desktop: Preferences → Resources → Memory: 8GB+

# Check container memory usage
docker stats

# Increase JVM heap
# In application.yml or pom.xml:
export JAVA_OPTS="-Xmx512m -Xms256m"
mvn spring-boot:run
```

---

### **Problem: Services Can't Communicate**

```bash
# Check Docker network
docker network ls
docker network inspect banking-platform_banking-network

# Check service DNS resolution
docker exec kafka nslookup postgres-auth

# Check firewall (if outside Docker)
# Windows Firewall: Add exceptions for ports 8001-8006

# Verify service URLs in application.yml
# Auth Service should reference: postgres-auth:5432 (not localhost)
```

---

## 📚 Additional Resources

### **API Documentation**
See [docs/API_ENDPOINTS.md](docs/API_ENDPOINTS.md) for:
- Complete endpoint reference
- Request/response examples
- Error codes and handling
- Admin endpoints

---

### **Implementation Guide**
See [docs/IMPLEMENTATION_GUIDE.md](docs/IMPLEMENTATION_GUIDE.md) for:
- Service architecture details
- Code examples
- Database schema details
- Configuration options

---

### **System Architecture**
See [ARCHITECTURE.md](ARCHITECTURE.md) for:
- Microservices design
- Communication patterns
- Transaction flow (Saga pattern)
- Security model

---

### **Interview Preparation**
See [docs/INTERVIEW_GUIDE.md](docs/INTERVIEW_GUIDE.md) for:
- System design Q&A
- Technical talking points
- Practice scenarios

---

## ✨ Common Commands Quick Reference

```bash
# Build & Run
mvn clean install -DskipTests
mvn -pl services/auth-service spring-boot:run

# Docker
docker-compose up -d
docker-compose down
docker-compose logs -f kafka
docker ps

# Database
$env:PGPASSWORD='postgres'; psql -h localhost -U postgres -l
docker exec postgres-auth psql -U postgres -d auth_db -c "SELECT * FROM users;"

# Kafka
docker exec kafka kafka-topics.sh --list --bootstrap-server kafka:9092
docker exec kafka kafka-console-consumer.sh --bootstrap-server kafka:9092 --topic transaction.created

# Testing
curl http://localhost:8001/actuator/health
curl -X POST http://localhost:8080/api/auth/login -d '{"email":"test@test.com","password":"pass"}'
```

---

## 🎯 Next Steps

1. **Complete Setup** → Follow steps 1-6 above
2. **Test Features** → Run the test examples
3. **Monitor System** → Check Grafana/Prometheus
4. **Study Code** → Review microservice implementations
5. **Prepare for Interviews** → Study [docs/INTERVIEW_GUIDE.md](docs/INTERVIEW_GUIDE.md)

---

## 📞 Getting Help

If you encounter issues:

1. **Check logs**
   ```bash
   docker-compose logs <service-name>
   # Check individual service terminal output
   ```

2. **Restart infrastructure**
   ```bash
   docker-compose restart
   ```

3. **Full rebuild**
   ```bash
   docker-compose down -v
   docker-compose up -d --build
   mvn clean install
   ```

4. **Review troubleshooting** → See section above

---

**Happy developing! 🚀 Start with Step 1 and follow the guide sequentially.**

