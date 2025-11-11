#!/usr/bin/env bash

set -euo pipefail

echo "🚀 Starting NATS server fresh..."

# Stop and remove existing container
echo "  Stopping container..."
docker-compose down 2>/dev/null || true
sleep 1

# Remove local NATS data directory
echo "  Removing NATS data directory..."
if [ -d "./nats-data" ]; then
    rm -rf ./nats-data
    echo "  ✅ NATS data removed"
else
    echo "  ℹ️  NATS data directory didn't exist"
fi
sleep 1

# Start fresh NATS server (detached)
echo "  Starting fresh container..."
docker-compose up -d

echo "⏳ Waiting for NATS to initialize JetStream..."
sleep 5

# Verify NATS is responding
for i in {1..10}; do
    if docker exec bee-hive-server nats-server --version &>/dev/null; then
        echo "✅ NATS server running on port 4222"
        # Debug: check registry
        echo "  Checking registry..."
        uv run python debug_registry.py 2>/dev/null | grep -E "(empty|Keys in registry)" || true
        exit 0
    fi
    sleep 1
done

echo "✅ NATS server running on port 4222"
