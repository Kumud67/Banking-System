# Kafka Configuration & Topic Design

## 📨 Kafka Topics Architecture

### Topic Naming Convention
```
{domain}.{entity}.{action}
domain: transaction, account, user, fraud, notification
entity: created, updated, deleted, processed
action: specific details

Example:
- transaction.created (when new transaction is initiated)
- transaction.completed (when transaction is successful)
- transaction.failed (when transaction fails)
- account.balance_updated (when account balance changes)
```

---

## 🗂️ Topic Specifications

### 1. **transaction.created**
**Purpose**: New transaction initiated, triggers downstream processing
**Partition Key**: `fromAccountId` (ensures ordering per account)
**Replication Factor**: 3
**Retention**: 30 days
**Partition Count**: 10 (for parallelism)

**Event Schema**:
```json
{
  "transactionId": "uuid",
  "idempotencyKey": "unique-key",
  "fromAccountId": "uuid",
  "toAccountId": "uuid",
  "amount": 100.00,
  "currency": "USD",
  "transactionType": "TRANSFER",
  "description": "Payment for services",
  "timestamp": "2024-05-14T11:05:00Z",
  "initiatedBy": "user-id",
  "metadata": {
    "ipAddress": "192.168.1.1",
    "deviceId": "device-id",
    "channel": "WEB"
  }
}
```

**Subscribers**:
- Account Service (debit/credit accounts)
- Ledger Service (record transaction)
- Fraud Detection Service (analyze patterns)
- Notification Service (send confirmation)

---

### 2. **transaction.completed**
**Purpose**: Transaction successfully completed
**Partition Key**: `transactionId`
**Replication Factor**: 3
**Retention**: 90 days
**Partition Count**: 5

**Event Schema**:
```json
{
  "transactionId": "uuid",
  "status": "COMPLETED",
  "fromAccountId": "uuid",
  "toAccountId": "uuid",
  "amount": 100.00,
  "completedAt": "2024-05-14T11:05:15Z",
  "settlementTime": 15000,
  "fees": 0.00,
  "balanceFromAfter": 900.00,
  "balanceToAfter": 5100.00
}
```

**Subscribers**:
- Ledger Service
- Notification Service
- Analytics Service (optional)

---

### 3. **transaction.failed**
**Purpose**: Transaction failed or cancelled
**Partition Key**: `transactionId`
**Replication Factor**: 3
**Retention**: 90 days
**Partition Count**: 3

**Event Schema**:
```json
{
  "transactionId": "uuid",
  "status": "FAILED",
  "failureReason": "INSUFFICIENT_BALANCE",
  "failureMessage": "Account balance insufficient",
  "fromAccountId": "uuid",
  "amount": 100.00,
  "failedAt": "2024-05-14T11:05:05Z",
  "retryable": true,
  "nextRetryTime": "2024-05-14T11:06:05Z"
}
```

**Subscribers**:
- Notification Service (alert user)
- Ledger Service (log failure)
- Reconciliation Service (cleanup)

---

### 4. **account.created**
**Purpose**: New account created
**Partition Key**: `accountId`
**Replication Factor**: 3
**Retention**: 365 days (permanent)
**Partition Count**: 5

**Event Schema**:
```json
{
  "accountId": "uuid",
  "userId": "uuid",
  "accountNumber": "ACC-1234567890",
  "accountType": "SAVINGS",
  "currency": "USD",
  "initialBalance": 0.00,
  "email": "user@example.com",
  "phone": "+1234567890",
  "createdAt": "2024-05-14T10:35:00Z",
  "status": "ACTIVE",
  "kycVerified": false
}
```

**Subscribers**:
- Notification Service (welcome email)
- Ledger Service (create ledger)

---

### 5. **account.balance_updated**
**Purpose**: Account balance changes
**Partition Key**: `accountId`
**Replication Factor**: 3
**Retention**: 90 days
**Partition Count**: 10

**Event Schema**:
```json
{
  "accountId": "uuid",
  "previousBalance": 1000.00,
  "newBalance": 950.00,
  "change": -50.00,
  "transactionId": "uuid",
  "reason": "TRANSFER_OUT",
  "updatedAt": "2024-05-14T11:05:15Z",
  "updatedBy": "system"
}
```

**Subscribers**:
- Ledger Service
- Cache Invalidation Service

---

### 6. **account.frozen**
**Purpose**: Account frozen due to fraud/suspicious activity
**Partition Key**: `accountId`
**Replication Factor**: 3
**Retention**: 90 days
**Partition Count**: 1 (low traffic)

**Event Schema**:
```json
{
  "accountId": "uuid",
  "userId": "uuid",
  "reason": "FRAUD_DETECTED",
  "frozenAt": "2024-05-14T11:10:00Z",
  "frozenBy": "fraud-service",
  "riskScore": 92,
  "actionRequired": true
}
```

**Subscribers**:
- Notification Service (alert user)
- Admin Dashboard (monitoring)

---

### 7. **fraud.detected**
**Purpose**: Potential fraud identified
**Partition Key**: `userId`
**Replication Factor**: 3
**Retention**: 365 days (compliance)
**Partition Count**: 5

**Event Schema**:
```json
{
  "fraudAlertId": "uuid",
  "userId": "uuid",
  "accountId": "uuid",
  "transactionId": "uuid",
  "riskScore": 85,
  "riskLevel": "HIGH",
  "reasons": [
    "High transaction velocity (5 transactions in 2 minutes)",
    "Amount 300% above average",
    "New recipient"
  ],
  "transaction": {
    "amount": 5000.00,
    "from": "ACC-123",
    "to": "ACC-456",
    "timestamp": "2024-05-14T11:05:00Z"
  },
  "userBehaviorProfile": {
    "averageDailyAmount": 500.00,
    "usualTransactionTime": "09:00-17:00",
    "frequentRecipients": ["ACC-111", "ACC-222"]
  },
  "detectedAt": "2024-05-14T11:05:10Z",
  "action": "BLOCK"
}
```

**Subscribers**:
- Notification Service (alert user + admin)
- Admin Dashboard
- Ledger Service (compliance log)

---

### 8. **user.registered**
**Purpose**: New user registered
**Partition Key**: `userId`
**Replication Factor**: 3
**Retention**: 365 days
**Partition Count**: 3

**Event Schema**:
```json
{
  "userId": "uuid",
  "email": "user@example.com",
  "phone": "+1234567890",
  "fullName": "John Doe",
  "role": "CUSTOMER",
  "registeredAt": "2024-05-14T10:30:00Z",
  "ipAddress": "192.168.1.1",
  "channel": "WEB"
}
```

**Subscribers**:
- Notification Service (welcome email)
- Analytics Service

---

### 9. **notification.sent**
**Purpose**: Notification successfully sent
**Partition Key**: `userId`
**Replication Factor**: 2
**Retention**: 30 days
**Partition Count**: 5

**Event Schema**:
```json
{
  "notificationId": "uuid",
  "userId": "uuid",
  "type": "EMAIL",
  "recipient": "user@example.com",
  "templateId": "transaction-confirmation",
  "subject": "Transaction Confirmation",
  "sentAt": "2024-05-14T11:05:20Z",
  "deliveryStatus": "DELIVERED",
  "metadata": {
    "transactionId": "uuid",
    "amount": 100.00
  }
}
```

---

### 10. **notification.failed**
**Purpose**: Notification delivery failed (retry queue)
**Partition Key**: `userId`
**Replication Factor**: 3
**Retention**: 90 days
**Partition Count**: 3

**Event Schema**:
```json
{
  "notificationId": "uuid",
  "userId": "uuid",
  "type": "EMAIL",
  "recipient": "user@example.com",
  "failureReason": "DELIVERY_FAILED",
  "failureMessage": "Email service temporarily unavailable",
  "retryCount": 1,
  "maxRetries": 3,
  "nextRetryTime": "2024-05-14T11:10:00Z",
  "failedAt": "2024-05-14T11:05:25Z"
}
```

---

## 🗄️ Dead Letter Queue (DLQ)

### **dlq.failed-events**
**Purpose**: Events that failed after all retries
**Partition Key**: Topic name
**Replication Factor**: 3
**Retention**: 365 days (compliance)
**Partition Count**: 5

**Event Schema**:
```json
{
  "originalTopic": "transaction.created",
  "failedEventId": "uuid",
  "eventBody": { /* original event */ },
  "failureReason": "MAX_RETRIES_EXCEEDED",
  "lastError": "Consumer processing failed",
  "failureTimestamp": "2024-05-14T11:10:00Z",
  "retryCount": 5,
  "requiresManualIntervention": true
}
```

---

## 📊 Kafka Configuration

### **docker-compose.yml** (Local Development)
```yaml
version: '3.8'

services:
  zookeeper:
    image: confluentinc/cp-zookeeper:7.5.0
    environment:
      ZOOKEEPER_CLIENT_PORT: 2181
      ZOOKEEPER_TICK_TIME: 2000
    ports:
      - "2181:2181"

  kafka:
    image: confluentinc/cp-kafka:7.5.0
    depends_on:
      - zookeeper
    ports:
      - "9092:9092"
      - "29092:29092"
    environment:
      KAFKA_BROKER_ID: 1
      KAFKA_ZOOKEEPER_CONNECT: zookeeper:2181
      KAFKA_ADVERTISED_LISTENERS: PLAINTEXT://kafka:9092,PLAINTEXT_HOST://localhost:29092
      KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: PLAINTEXT:PLAINTEXT,PLAINTEXT_HOST:PLAINTEXT
      KAFKA_INTER_BROKER_LISTENER_NAME: PLAINTEXT
      KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR: 1
      KAFKA_AUTO_CREATE_TOPICS_ENABLE: "false"
      KAFKA_LOG_RETENTION_HOURS: 720 # 30 days
      KAFKA_LOG_SEGMENT_BYTES: 1073741824 # 1GB

  schema-registry:
    image: confluentinc/cp-schema-registry:7.5.0
    depends_on:
      - kafka
    ports:
      - "8081:8081"
    environment:
      SCHEMA_REGISTRY_HOST_NAME: schema-registry
      SCHEMA_REGISTRY_KAFKASTORE_BOOTSTRAP_SERVERS: kafka:9092
      SCHEMA_REGISTRY_LISTENERS: http://0.0.0.0:8081

  kafka-ui:
    image: provectuslabs/kafka-ui:latest
    depends_on:
      - kafka
    ports:
      - "8888:8080"
    environment:
      KAFKA_CLUSTERS_0_NAME: local
      KAFKA_CLUSTERS_0_BOOTSTRAPSERVERS: kafka:9092
      KAFKA_CLUSTERS_0_ZOOKEEPER: zookeeper:2181
```

---

## 🛠️ Kafka Topic Creation

### **Script: create-topics.sh**
```bash
#!/bin/bash

KAFKA_HOME=${KAFKA_HOME:-/opt/kafka}
BOOTSTRAP_SERVERS="localhost:9092"

# Create Topics
echo "Creating Kafka topics..."

# Transaction Topics
$KAFKA_HOME/bin/kafka-topics.sh --create \
  --bootstrap-server $BOOTSTRAP_SERVERS \
  --topic transaction.created \
  --partitions 10 \
  --replication-factor 3 \
  --config retention.ms=2592000000 \
  --config compression.type=snappy \
  --if-not-exists

$KAFKA_HOME/bin/kafka-topics.sh --create \
  --bootstrap-server $BOOTSTRAP_SERVERS \
  --topic transaction.completed \
  --partitions 5 \
  --replication-factor 3 \
  --config retention.ms=7776000000 \
  --if-not-exists

$KAFKA_HOME/bin/kafka-topics.sh --create \
  --bootstrap-server $BOOTSTRAP_SERVERS \
  --topic transaction.failed \
  --partitions 3 \
  --replication-factor 3 \
  --config retention.ms=7776000000 \
  --if-not-exists

# Account Topics
$KAFKA_HOME/bin/kafka-topics.sh --create \
  --bootstrap-server $BOOTSTRAP_SERVERS \
  --topic account.created \
  --partitions 5 \
  --replication-factor 3 \
  --config retention.ms=31536000000 \
  --if-not-exists

$KAFKA_HOME/bin/kafka-topics.sh --create \
  --bootstrap-server $BOOTSTRAP_SERVERS \
  --topic account.balance_updated \
  --partitions 10 \
  --replication-factor 3 \
  --config retention.ms=7776000000 \
  --if-not-exists

$KAFKA_HOME/bin/kafka-topics.sh --create \
  --bootstrap-server $BOOTSTRAP_SERVERS \
  --topic account.frozen \
  --partitions 1 \
  --replication-factor 3 \
  --config retention.ms=7776000000 \
  --if-not-exists

# Fraud Topics
$KAFKA_HOME/bin/kafka-topics.sh --create \
  --bootstrap-server $BOOTSTRAP_SERVERS \
  --topic fraud.detected \
  --partitions 5 \
  --replication-factor 3 \
  --config retention.ms=31536000000 \
  --if-not-exists

# User Topics
$KAFKA_HOME/bin/kafka-topics.sh --create \
  --bootstrap-server $BOOTSTRAP_SERVERS \
  --topic user.registered \
  --partitions 3 \
  --replication-factor 3 \
  --config retention.ms=31536000000 \
  --if-not-exists

# Notification Topics
$KAFKA_HOME/bin/kafka-topics.sh --create \
  --bootstrap-server $BOOTSTRAP_SERVERS \
  --topic notification.sent \
  --partitions 5 \
  --replication-factor 2 \
  --config retention.ms=2592000000 \
  --if-not-exists

$KAFKA_HOME/bin/kafka-topics.sh --create \
  --bootstrap-server $BOOTSTRAP_SERVERS \
  --topic notification.failed \
  --partitions 3 \
  --replication-factor 3 \
  --config retention.ms=7776000000 \
  --if-not-exists

# Dead Letter Queue
$KAFKA_HOME/bin/kafka-topics.sh --create \
  --bootstrap-server $BOOTSTRAP_SERVERS \
  --topic dlq.failed-events \
  --partitions 5 \
  --replication-factor 3 \
  --config retention.ms=31536000000 \
  --if-not-exists

echo "Kafka topics created successfully!"

# Verify topics
echo -e "\n\nVerifying topics:"
$KAFKA_HOME/bin/kafka-topics.sh --list --bootstrap-server $BOOTSTRAP_SERVERS
```

---

## 📤 Spring Boot Kafka Producer Configuration

### **application.yml**
```yaml
spring:
  kafka:
    bootstrap-servers: localhost:9092
    producer:
      acks: all # Wait for all replicas
      retries: 3
      compression-type: snappy
      properties:
        linger.ms: 10 # Batch delay
        batch.size: 16384
        enable.idempotence: true # Idempotent producer
        max.in.flight.requests.per.connection: 5
    consumer:
      bootstrap-servers: localhost:9092
      group-id: ${spring.application.name}
      auto-offset-reset: earliest
      max-poll-records: 500
      session-timeout-ms: 30000
      properties:
        isolation.level: read_committed
        max.poll.interval.ms: 600000
    admin:
      properties:
        bootstrap.servers: localhost:9092
```

---

## 📥 Consumer Group Management

### Consumer Groups
```
transaction-service (Transaction Service Consumers)
├─ transaction.created
├─ account.balance_updated
└─ user.registered

account-service (Account Service Consumers)
├─ transaction.created
├─ account.frozen
└─ account.created

ledger-service (Ledger Service Consumers)
├─ transaction.created
├─ transaction.completed
├─ transaction.failed
├─ account.balance_updated
└─ account.created

notification-service (Notification Service Consumers)
├─ transaction.created
├─ transaction.completed
├─ transaction.failed
├─ account.created
├─ fraud.detected
├─ user.registered
└─ notification.failed (for retry)

fraud-service (Fraud Service Consumers)
├─ transaction.created
├─ account.created
└─ user.registered

analytics-service (Analytics Service Consumers - optional)
├─ transaction.created
├─ transaction.completed
├─ user.registered
└─ fraud.detected
```

---

## 🔄 Consumer Implementation Pattern (Spring Boot)

```java
@Component
public class TransactionEventConsumer {

    @KafkaListener(
        topics = "transaction.created",
        groupId = "account-service",
        concurrency = "5"
    )
    public void consumeTransactionCreated(
        @Payload TransactionCreatedEvent event,
        @Header(KafkaHeaders.RECEIVED_PARTITION_ID) int partition,
        @Header(KafkaHeaders.OFFSET) long offset
    ) {
        try {
            log.info("Received transaction.created event: {} (partition: {}, offset: {})", 
                event.getTransactionId(), partition, offset);
            
            // Process event (debit/credit accounts)
            accountService.processTransaction(event);
            
        } catch (Exception e) {
            log.error("Failed to process transaction event", e);
            // Send to DLQ
            dlqPublisher.sendToDLQ(event, e);
            throw new KafkaException(e);
        }
    }

    // Retry logic for failed messages
    @KafkaListener(
        topics = "notification.failed",
        groupId = "notification-service",
        concurrency = "3"
    )
    public void retryFailedNotification(@Payload NotificationFailedEvent event) {
        if (event.getRetryCount() < event.getMaxRetries()) {
            notificationService.resendNotification(event);
        } else {
            dlqPublisher.sendToDLQ(event);
        }
    }
}
```

---

## 📊 Monitoring & Observability

### Prometheus Metrics
```properties
# Consumer lag
kafka.consumer.lag{topic="transaction.created",partition="0",group="account-service"}

# Producer metrics
kafka.producer.record-send-total{client-id="producer-1"}
kafka.producer.record-error-total{client-id="producer-1"}

# Processing time
kafka.consumer.record.lag-max{topic="transaction.created",group="account-service"}
```

### Alerts
```yaml
- alert: HighConsumerLag
  expr: kafka_consumergroup_lag > 10000
  for: 5m
  annotations:
    summary: "High Kafka consumer lag detected"

- alert: FailedToProcessEvents
  expr: rate(kafka.consumer.error-rate[5m]) > 0.01
  annotations:
    summary: "Kafka consumer error rate exceeding 1%"
```

