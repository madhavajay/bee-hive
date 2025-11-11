#!/bin/bash
set -e

echo "🔄 Resetting Bee-Hive Test Environment"
echo ""

# Stop all running nodes
echo "🛑 Stopping all running nodes..."
pkill -f "python.*heavy_node" 2>/dev/null || true
pkill -f "python.*light_node" 2>/dev/null || true
sleep 2

# Stop and remove Docker container + data
echo "🐳 Stopping NATS container and removing data..."
docker-compose down 2>/dev/null || true
rm -rf ./nats-data

# Remove sandbox directory
echo "🗑️  Removing sandbox directory..."
rm -rf ./sandbox
rm -f values.json

# Remove home directory bee-hive data (safety cleanup)
echo "🗑️  Removing ~/.bee-hive directory..."
rm -rf ~/.bee-hive

echo ""
echo "✅ Reset complete!"
echo ""
