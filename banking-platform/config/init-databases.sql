-- ==================== AUTH DATABASE ====================
CREATE DATABASE auth_db;
\c auth_db;

-- Users table
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20) UNIQUE,
    full_name VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'CUSTOMER' CHECK (role IN ('CUSTOMER', 'ADMIN')),
    status VARCHAR(50) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'INACTIVE', 'BANNED')),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT email_valid CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}$')
);

CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_status ON users(status);
CREATE INDEX idx_users_role ON users(role);
CREATE INDEX idx_users_created_at ON users(created_at);

-- Refresh tokens table
CREATE TABLE refresh_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token VARCHAR(500) NOT NULL UNIQUE,
    expires_at TIMESTAMP NOT NULL,
    revoked BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_refresh_tokens_user_id ON refresh_tokens(user_id);
CREATE INDEX idx_refresh_tokens_expires_at ON refresh_tokens(expires_at);

-- Audit logs table
CREATE TABLE audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id),
    action VARCHAR(100) NOT NULL,
    details JSONB,
    ip_address INET,
    user_agent TEXT,
    timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_audit_logs_user_id ON audit_logs(user_id);
CREATE INDEX idx_audit_logs_timestamp ON audit_logs(timestamp);

-- ==================== ACCOUNT DATABASE ====================
CREATE DATABASE account_db;
\c account_db;

-- Accounts table
CREATE TABLE accounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE,
    account_number VARCHAR(50) NOT NULL UNIQUE,
    account_type VARCHAR(50) NOT NULL DEFAULT 'SAVINGS' CHECK (account_type IN ('SAVINGS', 'CHECKING', 'BUSINESS')),
    balance DECIMAL(18, 2) NOT NULL DEFAULT 0.00,
    currency VARCHAR(3) NOT NULL DEFAULT 'USD',
    status VARCHAR(50) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'FROZEN', 'CLOSED')),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 1,
    CONSTRAINT balance_non_negative CHECK (balance >= 0)
);

CREATE INDEX idx_accounts_user_id ON accounts(user_id);
CREATE INDEX idx_accounts_account_number ON accounts(account_number);
CREATE INDEX idx_accounts_status ON accounts(status);
CREATE INDEX idx_accounts_created_at ON accounts(created_at);

-- Account balance history
CREATE TABLE account_balance_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    previous_balance DECIMAL(18, 2) NOT NULL,
    new_balance DECIMAL(18, 2) NOT NULL,
    reason VARCHAR(100) NOT NULL,
    changed_by VARCHAR(100),
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_account_balance_history_account_id ON account_balance_history(account_id);
CREATE INDEX idx_account_balance_history_changed_at ON account_balance_history(changed_at);

-- Account freeze events
CREATE TABLE account_freeze_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    reason VARCHAR(255) NOT NULL,
    frozen_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    unfrozen_at TIMESTAMP,
    unfrozen_reason VARCHAR(255)
);

CREATE INDEX idx_account_freeze_events_account_id ON account_freeze_events(account_id);
CREATE INDEX idx_account_freeze_events_frozen_at ON account_freeze_events(frozen_at);

-- KYC Information
CREATE TABLE kyc_info (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id UUID NOT NULL UNIQUE REFERENCES accounts(id) ON DELETE CASCADE,
    ssn_encrypted VARCHAR(255),
    date_of_birth DATE,
    address TEXT,
    verified BOOLEAN DEFAULT FALSE,
    verified_at TIMESTAMP,
    kyc_document_id VARCHAR(100),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_kyc_info_account_id ON kyc_info(account_id);

-- ==================== TRANSACTION DATABASE ====================
CREATE DATABASE transaction_db;
\c transaction_db;

-- Transactions table
CREATE TABLE transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    idempotency_key VARCHAR(255) NOT NULL UNIQUE,
    from_account_id UUID NOT NULL,
    to_account_id UUID NOT NULL,
    amount DECIMAL(18, 2) NOT NULL,
    currency VARCHAR(3) NOT NULL DEFAULT 'USD',
    transaction_type VARCHAR(50) NOT NULL CHECK (transaction_type IN ('TRANSFER', 'DEPOSIT', 'WITHDRAWAL')),
    status VARCHAR(50) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'COMPLETED', 'FAILED', 'CANCELLED')),
    description TEXT,
    reason_code VARCHAR(50),
    failure_reason TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    retry_count INT DEFAULT 0,
    CONSTRAINT amount_positive CHECK (amount > 0)
);

CREATE INDEX idx_transactions_from_account_id ON transactions(from_account_id);
CREATE INDEX idx_transactions_to_account_id ON transactions(to_account_id);
CREATE INDEX idx_transactions_status ON transactions(status);
CREATE INDEX idx_transactions_created_at ON transactions(created_at);
CREATE INDEX idx_transactions_idempotency_key ON transactions(idempotency_key);

-- Idempotency store
CREATE TABLE idempotency_store (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    idempotency_key VARCHAR(255) NOT NULL UNIQUE,
    request_body JSONB NOT NULL,
    response_body JSONB NOT NULL,
    status_code INT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NOT NULL
);

CREATE INDEX idx_idempotency_store_expires_at ON idempotency_store(expires_at);

-- Transaction events (event sourcing)
CREATE TABLE transaction_events (
    id BIGSERIAL PRIMARY KEY,
    transaction_id UUID NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
    event_type VARCHAR(100) NOT NULL,
    event_data JSONB,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_transaction_events_transaction_id ON transaction_events(transaction_id);
CREATE INDEX idx_transaction_events_event_type ON transaction_events(event_type);
CREATE INDEX idx_transaction_events_created_at ON transaction_events(created_at);

-- Saga state
CREATE TABLE saga_state (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    transaction_id UUID NOT NULL UNIQUE REFERENCES transactions(id) ON DELETE CASCADE,
    saga_status VARCHAR(50) NOT NULL,
    step_index INT DEFAULT 0,
    compensation_data JSONB,
    last_updated TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_saga_state_transaction_id ON saga_state(transaction_id);
CREATE INDEX idx_saga_state_saga_status ON saga_state(saga_status);

-- ==================== LEDGER DATABASE ====================
CREATE DATABASE ledger_db;
\c ledger_db;

-- Immutable ledger entries (append-only)
CREATE TABLE ledger_entries (
    id BIGSERIAL PRIMARY KEY,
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
    transaction_hash VARCHAR(256),
    previous_entry_hash VARCHAR(256),
    CONSTRAINT check_debit_or_credit CHECK ((debit IS NULL) OR (credit IS NULL))
);

CREATE INDEX idx_ledger_entries_account_id ON ledger_entries(account_id);
CREATE INDEX idx_ledger_entries_posting_date ON ledger_entries(posting_date);
CREATE INDEX idx_ledger_entries_created_at ON ledger_entries(created_at);
CREATE INDEX idx_ledger_entries_transaction_id ON ledger_entries(transaction_id);
CREATE INDEX idx_ledger_entries_account_posting_date ON ledger_entries(account_id, posting_date);

-- Monthly statements
CREATE TABLE monthly_statements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id UUID NOT NULL,
    statement_month DATE NOT NULL,
    opening_balance DECIMAL(18, 2) NOT NULL,
    closing_balance DECIMAL(18, 2) NOT NULL,
    total_debits DECIMAL(18, 2) NOT NULL DEFAULT 0,
    total_credits DECIMAL(18, 2) NOT NULL DEFAULT 0,
    transaction_count INT NOT NULL DEFAULT 0,
    generated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(account_id, statement_month)
);

CREATE INDEX idx_monthly_statements_account_id ON monthly_statements(account_id);
CREATE INDEX idx_monthly_statements_statement_month ON monthly_statements(statement_month);

-- Audit trail
CREATE TABLE audit_trail (
    id BIGSERIAL PRIMARY KEY,
    entity_type VARCHAR(50) NOT NULL,
    entity_id UUID NOT NULL,
    action VARCHAR(50) NOT NULL,
    user_id UUID,
    ip_address INET,
    timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    changes JSONB
);

CREATE INDEX idx_audit_trail_entity_id ON audit_trail(entity_id);
CREATE INDEX idx_audit_trail_timestamp ON audit_trail(timestamp);

-- ==================== GRANT PERMISSIONS ====================
-- Create application user for auth_db
CREATE USER auth_user WITH PASSWORD 'auth_password';
GRANT CONNECT ON DATABASE auth_db TO auth_user;
GRANT USAGE ON SCHEMA public TO auth_user;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO auth_user;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO auth_user;

-- Create application user for account_db
CREATE USER account_user WITH PASSWORD 'account_password';
GRANT CONNECT ON DATABASE account_db TO account_user;
GRANT USAGE ON SCHEMA public TO account_user;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO account_user;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO account_user;

-- Create application user for transaction_db
CREATE USER transaction_user WITH PASSWORD 'transaction_password';
GRANT CONNECT ON DATABASE transaction_db TO transaction_user;
GRANT USAGE ON SCHEMA public TO transaction_user;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO transaction_user;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO transaction_user;

-- Create application user for ledger_db
CREATE USER ledger_user WITH PASSWORD 'ledger_password';
GRANT CONNECT ON DATABASE ledger_db TO ledger_user;
GRANT USAGE ON SCHEMA public TO ledger_user;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO ledger_user;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO ledger_user;

-- Create read-only user for analytics
CREATE USER analytics_user WITH PASSWORD 'analytics_password';
GRANT CONNECT ON DATABASE auth_db TO analytics_user;
GRANT CONNECT ON DATABASE account_db TO analytics_user;
GRANT CONNECT ON DATABASE transaction_db TO analytics_user;
GRANT CONNECT ON DATABASE ledger_db TO analytics_user;
GRANT USAGE ON SCHEMA public TO analytics_user;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO analytics_user;

-- Enable extensions
\c auth_db
CREATE EXTENSION IF NOT EXISTS pgcrypto;

\c account_db
CREATE EXTENSION IF NOT EXISTS pgcrypto;

\c transaction_db
CREATE EXTENSION IF NOT EXISTS pgcrypto;

\c ledger_db
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Print confirmation
\echo '✅ All databases initialized successfully!'
