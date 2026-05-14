# API Endpoints Documentation

## 🔗 Base URLs
- **API Gateway**: `http://localhost:8080`
- **Auth Service**: `http://localhost:8001`
- **Account Service**: `http://localhost:8002`
- **Transaction Service**: `http://localhost:8003`
- **Ledger Service**: `http://localhost:8004`
- **Notification Service**: `http://localhost:8005`
- **Fraud Service**: `http://localhost:8006`

---

## 🔐 Authentication

### Request Header
```
Authorization: Bearer {JWT_TOKEN}
```

### JWT Token Structure
```json
{
  "sub": "user-id-uuid",
  "email": "user@example.com",
  "roles": ["CUSTOMER"],
  "iat": 1684756800,
  "exp": 1684760400
}
```

---

## 1️⃣ AUTH SERVICE (Port 8001)

### Register User
```http
POST /api/auth/register
Content-Type: application/json

{
  "email": "john@example.com",
  "password": "SecurePassword123!",
  "fullName": "John Doe",
  "phone": "+1234567890"
}
```

**Response** (201 Created):
```json
{
  "userId": "550e8400-e29b-41d4-a716-446655440000",
  "email": "john@example.com",
  "message": "User registered successfully",
  "createdAt": "2024-05-14T10:30:00Z"
}
```

---

### Login
```http
POST /api/auth/login
Content-Type: application/json

{
  "email": "john@example.com",
  "password": "SecurePassword123!"
}
```

**Response** (200 OK):
```json
{
  "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "expiresIn": 3600,
  "user": {
    "userId": "550e8400-e29b-41d4-a716-446655440000",
    "email": "john@example.com",
    "role": "CUSTOMER"
  }
}
```

---

### Refresh Token
```http
POST /api/auth/refresh
Content-Type: application/json

{
  "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
}
```

**Response** (200 OK):
```json
{
  "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "expiresIn": 3600
}
```

---

### Validate Token
```http
GET /api/auth/validate
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "valid": true,
  "userId": "550e8400-e29b-41d4-a716-446655440000",
  "email": "john@example.com",
  "role": "CUSTOMER"
}
```

---

## 2️⃣ ACCOUNT SERVICE (Port 8002)

### Create Account
```http
POST /api/accounts
Authorization: Bearer {JWT_TOKEN}
Content-Type: application/json

{
  "accountType": "SAVINGS",
  "initialDeposit": 1000.00,
  "currency": "USD"
}
```

**Response** (201 Created):
```json
{
  "accountId": "660e8400-e29b-41d4-a716-446655440000",
  "userId": "550e8400-e29b-41d4-a716-446655440000",
  "accountNumber": "ACC-1234567890",
  "accountType": "SAVINGS",
  "balance": 1000.00,
  "currency": "USD",
  "status": "ACTIVE",
  "createdAt": "2024-05-14T10:35:00Z"
}
```

---

### Get Account Details
```http
GET /api/accounts/{accountId}
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "accountId": "660e8400-e29b-41d4-a716-446655440000",
  "userId": "550e8400-e29b-41d4-a716-446655440000",
  "accountNumber": "ACC-1234567890",
  "accountType": "SAVINGS",
  "balance": 950.00,
  "currency": "USD",
  "status": "ACTIVE",
  "createdAt": "2024-05-14T10:35:00Z",
  "updatedAt": "2024-05-14T10:45:00Z",
  "kycVerified": true
}
```

---

### List All Accounts (for user)
```http
GET /api/accounts
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "accounts": [
    {
      "accountId": "660e8400-e29b-41d4-a716-446655440000",
      "accountNumber": "ACC-1234567890",
      "balance": 950.00,
      "status": "ACTIVE"
    },
    {
      "accountId": "770e8400-e29b-41d4-a716-446655440000",
      "accountNumber": "ACC-0987654321",
      "balance": 5000.00,
      "status": "ACTIVE"
    }
  ],
  "totalBalance": 5950.00
}
```

---

### Freeze Account
```http
PUT /api/accounts/{accountId}/freeze
Authorization: Bearer {JWT_TOKEN}
Content-Type: application/json

{
  "reason": "Suspicious activity detected"
}
```

**Response** (200 OK):
```json
{
  "accountId": "660e8400-e29b-41d4-a716-446655440000",
  "status": "FROZEN",
  "frozenAt": "2024-05-14T10:50:00Z",
  "reason": "Suspicious activity detected"
}
```

---

### Unfreeze Account
```http
PUT /api/accounts/{accountId}/unfreeze
Authorization: Bearer {JWT_TOKEN}
Content-Type: application/json

{
  "reason": "False alert - verified user"
}
```

**Response** (200 OK):
```json
{
  "accountId": "660e8400-e29b-41d4-a716-446655440000",
  "status": "ACTIVE",
  "unfrozenAt": "2024-05-14T11:00:00Z"
}
```

---

## 3️⃣ TRANSACTION SERVICE (Port 8003)

### Transfer Money
```http
POST /api/transactions/transfer
Authorization: Bearer {JWT_TOKEN}
Content-Type: application/json

{
  "idempotencyKey": "transfer-2024-05-14-001",
  "fromAccountId": "660e8400-e29b-41d4-a716-446655440000",
  "toAccountId": "770e8400-e29b-41d4-a716-446655440000",
  "amount": 50.00,
  "currency": "USD",
  "description": "Payment for services"
}
```

**Response** (202 Accepted):
```json
{
  "transactionId": "880e8400-e29b-41d4-a716-446655440000",
  "idempotencyKey": "transfer-2024-05-14-001",
  "status": "PENDING",
  "fromAccountId": "660e8400-e29b-41d4-a716-446655440000",
  "toAccountId": "770e8400-e29b-41d4-a716-446655440000",
  "amount": 50.00,
  "createdAt": "2024-05-14T11:05:00Z",
  "message": "Transaction initiated. Check status using transactionId"
}
```

---

### Deposit Money
```http
POST /api/transactions/deposit
Authorization: Bearer {JWT_TOKEN}
Content-Type: application/json

{
  "accountId": "660e8400-e29b-41d4-a716-446655440000",
  "amount": 200.00,
  "currency": "USD",
  "description": "Salary deposit",
  "reference": "SAL-2024-05"
}
```

**Response** (202 Accepted):
```json
{
  "transactionId": "990e8400-e29b-41d4-a716-446655440000",
  "accountId": "660e8400-e29b-41d4-a716-446655440000",
  "type": "DEPOSIT",
  "status": "COMPLETED",
  "amount": 200.00,
  "newBalance": 1150.00,
  "createdAt": "2024-05-14T11:10:00Z"
}
```

---

### Withdraw Money
```http
POST /api/transactions/withdraw
Authorization: Bearer {JWT_TOKEN}
Content-Type: application/json

{
  "accountId": "660e8400-e29b-41d4-a716-446655440000",
  "amount": 100.00,
  "currency": "USD",
  "description": "ATM withdrawal"
}
```

**Response** (202 Accepted):
```json
{
  "transactionId": "aa0e8400-e29b-41d4-a716-446655440000",
  "accountId": "660e8400-e29b-41d4-a716-446655440000",
  "type": "WITHDRAWAL",
  "status": "PENDING",
  "amount": 100.00,
  "createdAt": "2024-05-14T11:15:00Z"
}
```

---

### Get Transaction Status
```http
GET /api/transactions/{transactionId}
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "transactionId": "880e8400-e29b-41d4-a716-446655440000",
  "type": "TRANSFER",
  "status": "COMPLETED",
  "fromAccountId": "660e8400-e29b-41d4-a716-446655440000",
  "toAccountId": "770e8400-e29b-41d4-a716-446655440000",
  "amount": 50.00,
  "createdAt": "2024-05-14T11:05:00Z",
  "completedAt": "2024-05-14T11:05:15Z",
  "timestamp": "2024-05-14T11:05:15Z"
}
```

---

### Get Transaction History
```http
GET /api/transactions/history?page=0&size=10&sort=createdAt,desc
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "transactions": [
    {
      "transactionId": "880e8400-e29b-41d4-a716-446655440000",
      "type": "TRANSFER",
      "status": "COMPLETED",
      "amount": 50.00,
      "counterparty": "John Smith",
      "createdAt": "2024-05-14T11:05:00Z",
      "description": "Payment for services"
    },
    {
      "transactionId": "990e8400-e29b-41d4-a716-446655440000",
      "type": "DEPOSIT",
      "status": "COMPLETED",
      "amount": 200.00,
      "createdAt": "2024-05-14T10:55:00Z"
    }
  ],
  "totalCount": 25,
  "page": 0,
  "totalPages": 3
}
```

---

### Get Account Transaction History
```http
GET /api/transactions/account/{accountId}/history?startDate=2024-05-01&endDate=2024-05-14
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "accountId": "660e8400-e29b-41d4-a716-446655440000",
  "transactions": [
    {
      "transactionId": "880e8400-e29b-41d4-a716-446655440000",
      "type": "TRANSFER",
      "status": "COMPLETED",
      "amount": 50.00,
      "direction": "OUTGOING",
      "counterparty": "ACC-0987654321",
      "createdAt": "2024-05-14T11:05:00Z"
    }
  ],
  "periodStartDate": "2024-05-01",
  "periodEndDate": "2024-05-14",
  "totalIncoming": 200.00,
  "totalOutgoing": 50.00
}
```

---

## 4️⃣ LEDGER SERVICE (Port 8004)

### Get Ledger History
```http
GET /api/ledger/{accountId}/history?startDate=2024-05-01&endDate=2024-05-14
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "accountId": "660e8400-e29b-41d4-a716-446655440000",
  "entries": [
    {
      "entryId": "bb0e8400-e29b-41d4-a716-446655440000",
      "transactionId": "880e8400-e29b-41d4-a716-446655440000",
      "debit": 50.00,
      "credit": null,
      "balanceAfter": 900.00,
      "description": "Transfer to John Smith",
      "postingDate": "2024-05-14",
      "valueDate": "2024-05-14",
      "createdAt": "2024-05-14T11:05:15Z"
    },
    {
      "entryId": "cc0e8400-e29b-41d4-a716-446655440000",
      "transactionId": "990e8400-e29b-41d4-a716-446655440000",
      "debit": null,
      "credit": 200.00,
      "balanceAfter": 1150.00,
      "description": "Salary deposit",
      "postingDate": "2024-05-14",
      "valueDate": "2024-05-14",
      "createdAt": "2024-05-14T10:55:15Z"
    }
  ],
  "totalEntries": 15
}
```

---

### Get Monthly Statement
```http
GET /api/ledger/{accountId}/statement?month=2024-05
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "accountId": "660e8400-e29b-41d4-a716-446655440000",
  "statementMonth": "2024-05-01",
  "openingBalance": 1000.00,
  "closingBalance": 1150.00,
  "totalDebits": 100.00,
  "totalCredits": 250.00,
  "transactionCount": 5,
  "generatedAt": "2024-05-15T00:00:00Z",
  "entries": [
    {
      "date": "2024-05-14",
      "description": "Transfer to John Smith",
      "debit": 50.00,
      "credit": null,
      "balance": 900.00
    }
  ]
}
```

---

### Download Statement (PDF)
```http
GET /api/ledger/{accountId}/statement/download?month=2024-05&format=pdf
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK) - PDF file

---

## 5️⃣ NOTIFICATION SERVICE (Port 8005)

### Get Notification History
```http
GET /api/notifications/history?page=0&size=20
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "notifications": [
    {
      "notificationId": "dd0e8400-e29b-41d4-a716-446655440000",
      "type": "EMAIL",
      "subject": "Transaction Confirmation",
      "body": "Your transfer of $50 to John Smith was successful",
      "status": "SENT",
      "sentAt": "2024-05-14T11:05:20Z",
      "createdAt": "2024-05-14T11:05:15Z"
    },
    {
      "notificationId": "ee0e8400-e29b-41d4-a716-446655440000",
      "type": "EMAIL",
      "subject": "Account Created Successfully",
      "body": "Your account ACC-1234567890 has been created",
      "status": "SENT",
      "sentAt": "2024-05-14T10:35:10Z",
      "createdAt": "2024-05-14T10:35:00Z"
    }
  ],
  "totalCount": 50,
  "page": 0
}
```

---

### Get Unread Notifications Count
```http
GET /api/notifications/unread/count
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "unreadCount": 2,
  "timestamp": "2024-05-14T11:20:00Z"
}
```

---

## 6️⃣ FRAUD SERVICE (Port 8006)

### Get Fraud Alerts
```http
GET /api/fraud/alerts?status=OPEN&riskLevel=HIGH
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "alerts": [
    {
      "alertId": "ff0e8400-e29b-41d4-a716-446655440000",
      "userId": "550e8400-e29b-41d4-a716-446655440000",
      "transactionId": "880e8400-e29b-41d4-a716-446655440000",
      "riskScore": 85,
      "riskLevel": "HIGH",
      "reasons": [
        "High transaction velocity",
        "Amount exceeds user average by 300%"
      ],
      "status": "OPEN",
      "createdAt": "2024-05-14T11:05:15Z",
      "actionTaken": "NONE"
    }
  ],
  "totalCount": 3
}
```

---

### Get Transaction Risk Score
```http
GET /api/fraud/risk-score/{transactionId}
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "transactionId": "880e8400-e29b-41d4-a716-446655440000",
  "riskScore": 85,
  "riskLevel": "HIGH",
  "factors": {
    "velocityScore": 90,
    "amountAnomaly": 80,
    "recipientNewness": 75,
    "geographicAnomaly": 0,
    "timeAnomaly": 60
  },
  "recommendation": "MANUAL_REVIEW",
  "analyzedAt": "2024-05-14T11:05:15Z"
}
```

---

### Resolve Fraud Alert (Admin Only)
```http
PUT /api/fraud/alerts/{alertId}/resolve
Authorization: Bearer {JWT_TOKEN}
Content-Type: application/json

{
  "resolution": "FALSE_POSITIVE",
  "comment": "User confirmed the transaction",
  "action": "NONE"
}
```

**Response** (200 OK):
```json
{
  "alertId": "ff0e8400-e29b-41d4-a716-446655440000",
  "status": "RESOLVED",
  "resolution": "FALSE_POSITIVE",
  "reviewedBy": "admin@example.com",
  "reviewedAt": "2024-05-14T11:25:00Z"
}
```

---

### Get User Risk Profile
```http
GET /api/fraud/risk-profile/{userId}
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "userId": "550e8400-e29b-41d4-a716-446655440000",
  "overallRiskLevel": "LOW",
  "transactionPatterns": {
    "averageDailyAmount": 250.00,
    "averageTransactionSize": 50.00,
    "usualTransactionTime": "09:00-17:00",
    "frequentRecipients": [
      "ACC-0987654321",
      "ACC-1111111111"
    ]
  },
  "anomalies": [],
  "analysisDate": "2024-05-14T11:30:00Z"
}
```

---

## 🔑 ADMIN ENDPOINTS

### Get All Users (Admin Only)
```http
GET /api/admin/users?page=0&size=20&role=CUSTOMER
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "users": [
    {
      "userId": "550e8400-e29b-41d4-a716-446655440000",
      "email": "john@example.com",
      "role": "CUSTOMER",
      "status": "ACTIVE",
      "accountsCount": 2,
      "totalBalance": 5950.00,
      "createdAt": "2024-05-14T10:30:00Z"
    }
  ],
  "totalCount": 500,
  "page": 0
}
```

---

### Block User (Admin Only)
```http
PUT /api/admin/users/{userId}/block
Authorization: Bearer {JWT_TOKEN}
Content-Type: application/json

{
  "reason": "Suspicious activity"
}
```

**Response** (200 OK):
```json
{
  "userId": "550e8400-e29b-41d4-a716-446655440000",
  "status": "BLOCKED",
  "blockedAt": "2024-05-14T11:35:00Z"
}
```

---

### View System Audit Log (Admin Only)
```http
GET /api/admin/audit-logs?startDate=2024-05-01&endDate=2024-05-14&action=LOGIN
Authorization: Bearer {JWT_TOKEN}
```

**Response** (200 OK):
```json
{
  "logs": [
    {
      "logId": "gg0e8400-e29b-41d4-a716-446655440000",
      "userId": "550e8400-e29b-41d4-a716-446655440000",
      "action": "LOGIN",
      "ipAddress": "192.168.1.1",
      "timestamp": "2024-05-14T11:00:00Z"
    }
  ],
  "totalCount": 150
}
```

---

## ❌ Error Response Format

### Example Error (400 Bad Request)
```json
{
  "timestamp": "2024-05-14T11:40:00Z",
  "status": 400,
  "error": "Bad Request",
  "message": "Invalid amount. Must be greater than 0",
  "path": "/api/transactions/transfer",
  "traceId": "abc123def456"
}
```

### Example Error (401 Unauthorized)
```json
{
  "timestamp": "2024-05-14T11:40:00Z",
  "status": 401,
  "error": "Unauthorized",
  "message": "JWT token expired",
  "path": "/api/accounts",
  "traceId": "xyz789uvw012"
}
```

### Example Error (403 Forbidden)
```json
{
  "timestamp": "2024-05-14T11:40:00Z",
  "status": 403,
  "error": "Forbidden",
  "message": "Insufficient permissions. Admin role required",
  "path": "/api/admin/users",
  "traceId": "pqr345stu678"
}
```

### Example Error (422 Unprocessable Entity)
```json
{
  "timestamp": "2024-05-14T11:40:00Z",
  "status": 422,
  "error": "Unprocessable Entity",
  "message": "Insufficient balance. Required: $100, Available: $50",
  "path": "/api/transactions/transfer",
  "traceId": "lmn901opq234"
}
```

---

## 📝 Common Response Headers

```
Content-Type: application/json
X-Request-ID: {unique-request-id}
X-RateLimit-Limit: 1000
X-RateLimit-Remaining: 999
X-RateLimit-Reset: 1684843200
```

---

## 🔄 Pagination

All list endpoints support pagination:
```
GET /api/transactions/history?page=0&size=10&sort=createdAt,desc
```

**Query Parameters**:
- `page`: 0-indexed page number (default: 0)
- `size`: Page size (default: 20, max: 100)
- `sort`: Sort field and direction (default: id,asc)

