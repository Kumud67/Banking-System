#!/bin/bash

# Kafka Topic Creation Script for Banking Microservices Platform
# This script creates all required Kafka topics with proper configurations

KAFKA_HOME=${KAFKA_HOME:-/opt/kafka}
BOOTSTRAP_SERVERS="${BOOTSTRAP_SERVERS:-localhost:9092}"
REPLICATION_FACTOR="${REPLICATION_FACTOR:-1}"  # Change to 3 for production

echo "=========================================="
echo "Creating Kafka Topics"
echo "Bootstrap Servers: $BOOTSTRAP_SERVERS"
echo "Replication Factor: $REPLICATION_FACTOR"
echo "=========================================="

# Function to create topic
create_topic() {
    local topic_name=$1
    local partitions=$2
    local retention=$3
    
    echo "Creating topic: $topic_name (partitions: $partitions, retention: $retention)"
    
    kafka-topics.sh --create \
        --bootstrap-server $BOOTSTRAP_SERVERS \
        --topic $topic_name \
        --partitions $partitions \
        --replication-factor $REPLICATION_FACTOR \
        --config retention.ms=$retention \
        --config compression.type=snappy \
        --if-not-exists
    
    if [ $? -eq 0 ]; then
        echo "✅ Topic '$topic_name' created successfully"
    else
        echo "⚠️ Topic '$topic_name' already exists or error occurred"
    fi
}

echo ""
echo "Creating Transaction Topics..."
create_topic "transaction.created" 10 2592000000        # 30 days
create_topic "transaction.completed" 5 7776000000       # 90 days
create_topic "transaction.failed" 3 7776000000          # 90 days

echo ""
echo "Creating Account Topics..."
create_topic "account.created" 5 31536000000            # 365 days
create_topic "account.balance_updated" 10 7776000000    # 90 days
create_topic "account.frozen" 1 7776000000              # 90 days
create_topic "account.unfrozen" 1 7776000000            # 90 days

echo ""
echo "Creating Fraud Topics..."
create_topic "fraud.detected" 5 31536000000             # 365 days
create_topic "fraud.alert.resolved" 3 31536000000       # 365 days

echo ""
echo "Creating User Topics..."
create_topic "user.registered" 3 31536000000            # 365 days
create_topic "user.updated" 3 31536000000               # 365 days

echo ""
echo "Creating Notification Topics..."
create_topic "notification.sent" 5 2592000000           # 30 days
create_topic "notification.failed" 3 7776000000         # 90 days
create_topic "notification.retry" 3 7776000000          # 90 days

echo ""
echo "Creating Dead Letter Queue..."
create_topic "dlq.failed-events" 5 31536000000          # 365 days (compliance)
create_topic "dlq.processing-errors" 3 31536000000      # 365 days

echo ""
echo "Creating Analytics Topics..."
create_topic "analytics.transactions" 5 31536000000     # 365 days
create_topic "analytics.users" 3 31536000000            # 365 days

echo ""
echo "=========================================="
echo "✅ All topics created successfully!"
echo "=========================================="

echo ""
echo "Verifying topics..."
kafka-topics.sh --list --bootstrap-server $BOOTSTRAP_SERVERS

echo ""
echo "Topic Details:"
kafka-topics.sh --describe --bootstrap-server $BOOTSTRAP_SERVERS

echo ""
echo "✅ Kafka setup complete!"
