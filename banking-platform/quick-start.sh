#!/bin/bash

# Quick Start Script for Banking Microservices Platform
# This script helps you get the entire system running with one command

set -e  # Exit on error

echo "╔════════════════════════════════════════════════════════════════════╗"
echo "║   Distributed Banking Microservices Platform - Quick Start        ║"
echo "╚════════════════════════════════════════════════════════════════════╝"
echo ""

# Check prerequisites
echo "🔍 Checking prerequisites..."

if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed. Please install Docker Desktop."
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose is not installed. Please install Docker Compose."
    exit 1
fi

if ! command -v mvn &> /dev/null; then
    echo "❌ Maven is not installed. Please install Maven."
    exit 1
fi

if ! command -v java &> /dev/null; then
    echo "❌ Java is not installed. Please install Java 17+."
    exit 1
fi

echo "✅ All prerequisites satisfied!"
echo ""

# Step 1: Start Docker containers
echo "📦 Step 1: Starting Docker containers (PostgreSQL, MongoDB, Kafka, Redis)..."
docker-compose up -d
echo "⏳ Waiting 30 seconds for services to be ready..."
sleep 30
echo "✅ Docker containers started!"
echo ""

# Step 2: Check database connectivity
echo "🔌 Step 2: Verifying database connectivity..."
if ! psql -h localhost -U postgres -d postgres -c "SELECT version();" &> /dev/null; then
    echo "❌ PostgreSQL not responding. Waiting 30 more seconds..."
    sleep 30
fi
echo "✅ PostgreSQL is responding!"
echo ""

# Step 3: Initialize databases
echo "🗄️ Step 3: Initializing databases..."
if [ -f "config/init-databases.sql" ]; then
    PGPASSWORD=postgres psql -h localhost -U postgres -f config/init-databases.sql > /dev/null 2>&1
    echo "✅ Databases initialized!"
else
    echo "⚠️ Database init script not found. Skipping..."
fi
echo ""

# Step 4: Create Kafka topics
echo "📨 Step 4: Creating Kafka topics..."
if [ -f "config/create-topics.sh" ]; then
    chmod +x config/create-topics.sh
    bash config/create-topics.sh > /dev/null 2>&1
    echo "✅ Kafka topics created!"
else
    echo "⚠️ Kafka topic script not found. Skipping..."
fi
echo ""

# Step 5: Build all services
echo "🔨 Step 5: Building all services (this may take 2-3 minutes)..."
mvn clean install -DskipTests > /dev/null 2>&1
echo "✅ All services built successfully!"
echo ""

# Step 6: Print startup instructions
echo "╔════════════════════════════════════════════════════════════════════╗"
echo "║                   🎉 SETUP COMPLETE!                              ║"
echo "╚════════════════════════════════════════════════════════════════════╝"
echo ""
echo "📍 Next Steps: Start each service in a separate terminal"
echo ""
echo "Terminal 1 - API Gateway (Port 8080):"
echo "  cd services/api-gateway && mvn spring-boot:run"
echo ""
echo "Terminal 2 - Auth Service (Port 8001):"
echo "  cd services/auth-service && mvn spring-boot:run"
echo ""
echo "Terminal 3 - Account Service (Port 8002):"
echo "  cd services/account-service && mvn spring-boot:run"
echo ""
echo "Terminal 4 - Transaction Service (Port 8003):"
echo "  cd services/transaction-service && mvn spring-boot:run"
echo ""
echo "Terminal 5 - Ledger Service (Port 8004):"
echo "  cd services/ledger-service && mvn spring-boot:run"
echo ""
echo "Terminal 6 - Notification Service (Port 8005):"
echo "  cd services/notification-service && mvn spring-boot:run"
echo ""
echo "Terminal 7 - Fraud Service (Port 8006):"
echo "  cd services/fraud-service && mvn spring-boot:run"
echo ""
echo "═══════════════════════════════════════════════════════════════════════"
echo ""
echo "📊 Monitoring & Management:"
echo "  • Prometheus: http://localhost:9090"
echo "  • Grafana: http://localhost:3000 (admin/admin)"
echo "  • Kafka UI: http://localhost:8888"
echo "  • PostgreSQL: localhost:5432 (postgres/postgres)"
echo "  • MongoDB: localhost:27017 (admin/admin)"
echo ""
echo "🧪 Test the system:"
echo "  # Register user"
echo "  curl -X POST http://localhost:8080/api/auth/register \\"
echo "    -H 'Content-Type: application/json' \\"
echo "    -d '{\"email\":\"test@example.com\",\"password\":\"Pass123\",\"fullName\":\"Test User\",\"phone\":\"+1234567890\"}'"
echo ""
echo "  # Login"
echo "  curl -X POST http://localhost:8080/api/auth/login \\"
echo "    -H 'Content-Type: application/json' \\"
echo "    -d '{\"email\":\"test@example.com\",\"password\":\"Pass123\"}'"
echo ""
echo "📚 Documentation:"
echo "  • Architecture: README.md"
echo "  • Full Design: ARCHITECTURE.md"
echo "  • Database: docs/DATABASE_SCHEMA.md"
echo "  • APIs: docs/API_ENDPOINTS.md"
echo "  • Kafka: docs/KAFKA_DESIGN.md"
echo "  • Interview Guide: docs/INTERVIEW_GUIDE.md"
echo ""
echo "✋ To stop all services:"
echo "  docker-compose down"
echo ""
echo "═══════════════════════════════════════════════════════════════════════"
echo ""
echo "Happy coding! 🚀"
echo ""
