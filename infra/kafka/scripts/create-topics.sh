#!/bin/bash

echo "Creating Kafka topics for LLM workflows..."

KAFKA_CONTAINER="kafka-broker"
BOOTSTRAP_SERVER="localhost:9092"

# Wait for Kafka to be ready
echo "Waiting for Kafka to be ready..."
sleep 30

# Create LLM workflow topics
topics=(
  "llm-requests:3:1"
  "llm-responses:3:1" 
  "llm-rag-requests:3:1"
  "llm-rag-responses:3:1"
  "llm-function-requests:3:1"
  "llm-function-responses:3:1"
  "llm-stream-requests:3:1"
  "llm-stream-responses:3:1"
  "llm-errors:1:1"
  "llm-metrics:1:1"
  "llm-audit:1:1"
)

for topic_config in "${topics[@]}"; do
  IFS=':' read -r topic partitions replication <<< "$topic_config"
  
  echo "Creating topic: $topic (partitions: $partitions, replication: $replication)"
  
  docker exec $KAFKA_CONTAINER kafka-topics \
    --create \
    --bootstrap-server $BOOTSTRAP_SERVER \
    --topic $topic \
    --partitions $partitions \
    --replication-factor $replication \
    --if-not-exists
done

# Set topic configurations
echo "Configuring topic retention policies..."

# Set retention for request/response topics (1 day)
for topic in "llm-requests" "llm-responses" "llm-rag-requests" "llm-rag-responses"; do
  docker exec $KAFKA_CONTAINER kafka-configs \
    --bootstrap-server $BOOTSTRAP_SERVER \
    --entity-type topics \
    --entity-name $topic \
    --alter \
    --add-config retention.ms=86400000
done

# Set retention for error/audit topics (7 days)
for topic in "llm-errors" "llm-audit"; do
  docker exec $KAFKA_CONTAINER kafka-configs \
    --bootstrap-server $BOOTSTRAP_SERVER \
    --entity-type topics \
    --entity-name $topic \
    --alter \
    --add-config retention.ms=604800000
done

# Set retention for metrics (3 days)
docker exec $KAFKA_CONTAINER kafka-configs \
  --bootstrap-server $BOOTSTRAP_SERVER \
  --entity-type topics \
  --entity-name llm-metrics \
  --alter \
  --add-config retention.ms=259200000

echo "✅ Kafka topics created successfully!"

# List all topics
echo "📋 Available topics:"
docker exec $KAFKA_CONTAINER kafka-topics \
  --list \
  --bootstrap-server $BOOTSTRAP_SERVER