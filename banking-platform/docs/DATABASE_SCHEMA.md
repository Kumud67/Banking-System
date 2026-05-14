# Database Schema Design

## Overview
Each microservice has its own database following the "Database per Service" pattern.

---

## 1️⃣ Auth Service Database (PostgreSQL)

```sql
-- Schema: auth_db

-- Users Table
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20) UNIQUE,
    full_name VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'CUSTOMER', -- CUSTOMER, ADMIN
    status VARCHAR(50) NOT NULL DEFAULT 'ACTIVE', -- ACTIVE, INACTIVE, BANNED
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT email_valid CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}$')
);

-- JWT Refresh Tokens Table
CREATE TABLE refresh_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token VARCHAR(500) NOT NULL UNIQUE,
    expires_at TIMESTAMP NOT NULL,
    revoked BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_user_id (user_id),
    INDEX idx_expires_at (expires_at)
);

-- Audit Log Table
CREATE TABLE audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id),
    action VARCHAR(100) NOT NULL,
    details JSONB,
    ip_address INET,
    user_agent TEXT,
    timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_user_id (user_id),
    INDEX idx_timestamp (timestamp)
);

-- Create indexes
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_status ON users(status);
CREATE INDEX idx_users_role ON users(role);
```

---

## 2️⃣ Account Service Database (PostgreSQL)

```sql
-- Schema: account_db

-- Accounts Table
CREATE TABLE accounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE, -- Foreign reference to Auth Service
    account_number VARCHAR(50) NOT NULL UNIQUE,
    account_type VARCHAR(50) NOT NULL DEFAULT 'SAVINGS', -- SAVINGS, CHECKING, BUSINESS
    balance DECIMAL(18, 2) NOT NULL DEFAULT 0.00,
    currency VARCHAR(3) NOT NULL DEFAULT 'USD',
    status VARCHAR(50) NOT NULL DEFAULT 'ACTIVE', -- ACTIVE, FROZEN, CLOSED
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 1, -- For optimistic locking
    CONSTRAINT balance_non_negative CHECK (balance >= 0),
    INDEX idx_user_id (user_id),
    INDEX idx_account_number (account_number),
    INDEX idx_status (status)
);

-- Account Balance History (for audit trail)
CREATE TABLE account_balance_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    previous_balance DECIMAL(18, 2) NOT NULL,
    new_balance DECIMAL(18, 2) NOT NULL,
    reason VARCHAR(100) NOT NULL, -- TRANSFER, DEPOSIT, WITHDRAWAL
    changed_by VARCHAR(100), -- system or user
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_account_id (changed_at)
);

-- Account Freeze Events
CREATE TABLE account_freeze_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    reason VARCHAR(255) NOT NULL,
    frozen_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    unfrozen_at TIMESTAMP,
    unfrozen_reason VARCHAR(255),
    INDEX idx_account_id (account_id),
    INDEX idx_frozen_at (frozen_at)
);

-- KYC (Know Your Customer) Information
CREATE TABLE kyc_info (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id UUID NOT NULL UNIQUE REFERENCES accounts(id) ON DELETE CASCADE,
    ssn_encrypted VARCHAR(255), -- Encrypted
    date_of_birth DATE,
    address TEXT,
    verified BOOLEAN DEFAULT FALSE,
    verified_at TIMESTAMP,
    kyc_document_id VARCHAR(100),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes
CREATE INDEX idx_accounts_user_id ON accounts(user_id);
CREATE INDEX idx_accounts_status ON accounts(status);
CREATE INDEX idx_accounts_created_at ON accounts(created_at);
```

---

## 3️⃣ Transaction Service Database (PostgreSQL)

```sql
-- Schema: transaction_db

-- Transactions Table (Core)
CREATE TABLE transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    idempotency_key VARCHAR(255) NOT NULL UNIQUE, -- Prevents double spending
    from_account_id UUID NOT NULL,
    to_account_id UUID NOT NULL,
    amount DECIMAL(18, 2) NOT NULL,
    currency VARCHAR(3) NOT NULL DEFAULT 'USD',
    transaction_type VARCHAR(50) NOT NULL, -- TRANSFER, DEPOSIT, WITHDRAWAL
    status VARCHAR(50) NOT NULL DEFAULT 'PENDING', -- PENDING, COMPLETED, FAILED, CANCELLED
    description TEXT,
    reason_code VARCHAR(50), -- For failed transactions
    failure_reason TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    retry_count INT DEFAULT 0,
    CONSTRAINT amount_positive CHECK (amount > 0),
    INDEX idx_from_account_id (from_account_id),
    INDEX idx_to_account_id (to_account_id),
    INDEX idx_status (status),
    INDEX idx_created_at (created_at),
    INDEX idx_idempotency_key (idempotency_key)
);

-- Idempotency Store (Cache)
CREATE TABLE idempotency_store (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    idempotency_key VARCHAR(255) NOT NULL UNIQUE,
    request_body JSONB NOT NULL,
    response_body JSONB NOT NULL,
    status_code INT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NOT NULL, -- TTL: 24 hours
    INDEX idx_expires_at (expires_at)
);

-- Transaction Events (Event Sourcing)
CREATE TABLE transaction_events (
    id BIGSERIAL PRIMARY KEY,
    transaction_id UUID NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
    event_type VARCHAR(100) NOT NULL, -- CREATED, DEBIT_INITIATED, CREDIT_INITIATED, COMPLETED, FAILED
    event_data JSONB,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_transaction_id (transaction_id),
    INDEX idx_event_type (event_type),
    INDEX idx_created_at (created_at)
);

-- Saga State (Distributed Transaction Coordinator)
CREATE TABLE saga_state (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    transaction_id UUID NOT NULL UNIQUE REFERENCES transactions(id) ON DELETE CASCADE,
    saga_status VARCHAR(50) NOT NULL, -- STARTED, DEBIT_PENDING, CREDIT_PENDING, COMPLETED, COMPENSATING, COMPENSATED
    step_index INT DEFAULT 0,
    compensation_data JSONB, -- For rollback
    last_updated TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_transaction_id (transaction_id),
    INDEX idx_saga_status (saga_status)
);

-- Create indexes
CREATE INDEX idx_transactions_from_account ON transactions(from_account_id);
CREATE INDEX idx_transactions_to_account ON transactions(to_account_id);
CREATE INDEX idx_transactions_status ON transactions(status);
CREATE INDEX idx_transactions_created_at ON transactions(created_at);
```

---

## 4️⃣ Ledger Service Database (PostgreSQL - Append Only)

```sql
-- Schema: ledger_db
-- NOTE: Append-only database. Never update or delete records.

-- Immutable Ledger Entries
CREATE TABLE ledger_entries (
    id BIGSERIAL PRIMARY KEY, -- Sequential for ordering
    entry_id UUID NOT NULL UNIQUE DEFAULT gen_random_uuid(),
    transaction_id UUID NOT NULL,
    account_id UUID NOT NULL,
    debit DECIMAL(18, 2),
    credit DECIMAL(18, 2),
    balance_after DECIMAL(18, 2) NOT NULL,
    currency VARCHAR(3) NOT NULL DEFAULT 'USD',
    description TEXT,
    counterparty_account_id UUID,
    posting_date DATE NOT NULL,
    value_date DATE NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    transaction_hash VARCHAR(256), -- SHA256 of all fields (for integrity)
    previous_entry_hash VARCHAR(256), -- Blockchain-like integrity check
    CONSTRAINT check_debit_or_credit CHECK ((debit IS NULL) OR (credit IS NULL)),
    INDEX idx_account_id (account_id),
    INDEX idx_posting_date (posting_date),
    INDEX idx_created_at (created_at),
    INDEX idx_transaction_id (transaction_id)
);

-- Monthly Statement Summary
CREATE TABLE monthly_statements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id UUID NOT NULL,
    statement_month DATE NOT NULL, -- First day of month
    opening_balance DECIMAL(18, 2) NOT NULL,
    closing_balance DECIMAL(18, 2) NOT NULL,
    total_debits DECIMAL(18, 2) NOT NULL DEFAULT 0,
    total_credits DECIMAL(18, 2) NOT NULL DEFAULT 0,
    transaction_count INT NOT NULL DEFAULT 0,
    generated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(account_id, statement_month),
    INDEX idx_account_id (account_id),
    INDEX idx_statement_month (statement_month)
);

-- Audit Trail
CREATE TABLE audit_trail (
    id BIGSERIAL PRIMARY KEY,
    entity_type VARCHAR(50) NOT NULL, -- LEDGER, ACCOUNT, etc.
    entity_id UUID NOT NULL,
    action VARCHAR(50) NOT NULL, -- READ, WRITE, DELETE (should not be delete)
    user_id UUID,
    ip_address INET,
    timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    changes JSONB,
    INDEX idx_entity_id (entity_id),
    INDEX idx_timestamp (timestamp)
);

-- Create indexes
CREATE INDEX idx_ledger_account_posting_date ON ledger_entries(account_id, posting_date);
CREATE INDEX idx_ledger_created_at ON ledger_entries(created_at);
```

---

## 5️⃣ Notification Service Database (MongoDB)

```javascript
// Database: notifications_db

// Notifications Collection
db.createCollection("notifications", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["userId", "type", "status", "createdAt"],
      properties: {
        _id: { bsonType: "objectId" },
        userId: { bsonType: "string", description: "User ID from Auth Service" },
        type: { 
          enum: ["EMAIL", "SMS", "PUSH"],
          description: "Type of notification"
        },
        channel: { bsonType: "string" }, // email address or phone
        templateId: { bsonType: "string" },
        subject: { bsonType: "string" },
        body: { bsonType: "string" },
        metadata: {
          bsonType: "object",
          properties: {
            transactionId: { bsonType: "string" },
            amount: { bsonType: "decimal" },
            recipientName: { bsonType: "string" }
          }
        },
        status: { 
          enum: ["PENDING", "SENT", "FAILED", "BOUNCED"],
          description: "Notification status"
        },
        sentAt: { bsonType: "date" },
        failureReason: { bsonType: "string" },
        retryCount: { bsonType: "int", default: 0 },
        maxRetries: { bsonType: "int", default: 3 },
        nextRetryAt: { bsonType: "date" },
        createdAt: { bsonType: "date" },
        updatedAt: { bsonType: "date" }
      }
    }
  }
});

// Indexes
db.notifications.createIndex({ userId: 1, createdAt: -1 });
db.notifications.createIndex({ status: 1 });
db.notifications.createIndex({ nextRetryAt: 1 });
db.notifications.createIndex({ createdAt: 1 }, { expireAfterSeconds: 2592000 }); // 30-day TTL

// Notification Templates Collection
db.createCollection("notification_templates", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["name", "type", "subject", "body"],
      properties: {
        _id: { bsonType: "objectId" },
        name: { bsonType: "string" },
        type: { enum: ["EMAIL", "SMS", "PUSH"] },
        subject: { bsonType: "string" },
        body: { bsonType: "string" },
        variables: { 
          bsonType: "array",
          items: { bsonType: "string" } 
        }, // {{userName}}, {{amount}}, etc.
        active: { bsonType: "bool", default: true },
        createdAt: { bsonType: "date" },
        updatedAt: { bsonType: "date" }
      }
    }
  }
});

// Indexes
db.notification_templates.createIndex({ type: 1, active: 1 });

// Notification History Collection
db.createCollection("notification_history", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      properties: {
        _id: { bsonType: "objectId" },
        userId: { bsonType: "string" },
        notifications: {
          bsonType: "array",
          items: {
            bsonType: "object",
            properties: {
              notificationId: { bsonType: "objectId" },
              type: { bsonType: "string" },
              sentAt: { bsonType: "date" },
              status: { bsonType: "string" }
            }
          }
        },
        createdAt: { bsonType: "date" },
        updatedAt: { bsonType: "date" }
      }
    }
  }
});

// Indexes
db.notification_history.createIndex({ userId: 1 });
```

---

## 6️⃣ Fraud Detection Service Database (MongoDB)

```javascript
// Database: fraud_logs_db

// Fraud Alerts Collection
db.createCollection("fraud_alerts", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["userId", "transactionId", "riskScore", "createdAt"],
      properties: {
        _id: { bsonType: "objectId" },
        userId: { bsonType: "string" },
        transactionId: { bsonType: "string" },
        accountId: { bsonType: "string" },
        riskScore: { bsonType: "double", minimum: 0, maximum: 100 },
        riskLevel: { enum: ["LOW", "MEDIUM", "HIGH", "CRITICAL"] },
        reasons: {
          bsonType: "array",
          items: { bsonType: "string" }
        },
        transactionDetails: {
          bsonType: "object",
          properties: {
            amount: { bsonType: "decimal" },
            from: { bsonType: "string" },
            to: { bsonType: "string" },
            timestamp: { bsonType: "date" }
          }
        },
        status: { 
          enum: ["OPEN", "UNDER_REVIEW", "FALSE_POSITIVE", "CONFIRMED", "RESOLVED"],
          default: "OPEN"
        },
        reviewedBy: { bsonType: "string" }, // Admin user ID
        reviewedAt: { bsonType: "date" },
        reviewComment: { bsonType: "string" },
        action: { bsonType: "string" }, // NONE, BLOCK, FREEZE
        actionTaken: { bsonType: "string" }, // Description of action
        createdAt: { bsonType: "date" },
        updatedAt: { bsonType: "date" }
      }
    }
  }
});

// Indexes
db.fraud_alerts.createIndex({ userId: 1, createdAt: -1 });
db.fraud_alerts.createIndex({ riskScore: -1 });
db.fraud_alerts.createIndex({ status: 1 });
db.fraud_alerts.createIndex({ createdAt: 1 }, { expireAfterSeconds: 7776000 }); // 90-day retention

// Transaction Patterns Collection
db.createCollection("transaction_patterns", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["userId", "periodStartDate"],
      properties: {
        _id: { bsonType: "objectId" },
        userId: { bsonType: "string" },
        periodStartDate: { bsonType: "date" }, // 24-hour window
        transactionCount: { bsonType: "int" },
        totalAmount: { bsonType: "decimal" },
        averageAmount: { bsonType: "decimal" },
        uniqueRecipients: { bsonType: "int" },
        averageTimeGap: { bsonType: "int" }, // in minutes
        peakHourTransactions: { bsonType: "int" },
        locations: { bsonType: "array", items: { bsonType: "string" } },
        createdAt: { bsonType: "date" },
        updatedAt: { bsonType: "date" }
      }
    }
  }
});

// Indexes
db.transaction_patterns.createIndex({ userId: 1, periodStartDate: -1 });

// Blacklist / Whitelist Collection
db.createCollection("account_whitelists", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      properties: {
        _id: { bsonType: "objectId" },
        userId: { bsonType: "string" },
        whitelistedAccounts: {
          bsonType: "array",
          items: {
            bsonType: "object",
            properties: {
              accountId: { bsonType: "string" },
              accountHolder: { bsonType: "string" },
              addedAt: { bsonType: "date" }
            }
          }
        },
        createdAt: { bsonType: "date" },
        updatedAt: { bsonType: "date" }
      }
    }
  }
});

// Indexes
db.account_whitelists.createIndex({ userId: 1 });
```

---

## 🔐 Database Security Best Practices

### PostgreSQL
```sql
-- Create read-only user for analytics
CREATE ROLE analytics_user WITH LOGIN PASSWORD 'strong_password';
GRANT CONNECT ON DATABASE auth_db TO analytics_user;
GRANT USAGE ON SCHEMA public TO analytics_user;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO analytics_user;

-- Row-level security for sensitive data
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
CREATE POLICY users_policy ON users
  USING (id = current_user_id);

-- Encrypt sensitive columns
ALTER TABLE users ADD COLUMN ssn_encrypted VARCHAR(255);
-- Use pgcrypto extension
CREATE EXTENSION IF NOT EXISTS pgcrypto;
```

### MongoDB
```javascript
// Enable authentication
db.createUser({
  user: "admin_user",
  pwd: "strong_password",
  roles: ["root"]
});

// Create application user with limited privileges
db.createUser({
  user: "app_user",
  pwd: "app_password",
  roles: [
    { role: "readWrite", db: "fraud_logs_db" }
  ]
});

// Enable encryption at rest
// Configure in MongoDB config file: security.encryption.keyFile
```

---

## 📈 Scaling Considerations

### Database Sharding Strategy
```
For accounts with billions of transactions:

Hash-based sharding by userId:
  - Shard key: userId % 1000 (1000 shards)
  - Each shard handles accounts for 1M users
  - Load balances read/write operations

Directory-based sharding:
  - Metadata table tracks userId → shard mapping
  - Allows dynamic rebalancing
```

### Read Replicas
```
Master-Slave Replication:
  - Master (Write): Primary database
  - Slaves (Read): Transaction Service, Ledger Service
  - Async replication lag: <100ms
```

### Backup & Recovery
```sql
-- Daily incremental backups
SELECT pg_start_backup('label');
-- ... copy data ...
SELECT pg_stop_backup();

-- Point-in-time recovery
-- Maintain 30-day WAL (Write-Ahead Logs) archive
```

