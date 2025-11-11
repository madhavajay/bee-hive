#!/bin/bash
set -e

# Use local sandbox directory for test data
export BEE_HIVE_DIR="./sandbox"

# Kill any running nodes FIRST (before starting NATS)
echo "🛑 Stopping any running nodes..."
pkill -f "python.*heavy_node" 2>/dev/null || true
pkill -f "python.*light_node" 2>/dev/null || true
sleep 2

# Clean sandbox to ensure fresh start
echo "🧹 Cleaning sandbox directory..."
rm -rf ./sandbox
rm -f values.json

# Start NATS server fresh
./server.sh

echo "📁 Using local storage: $BEE_HIVE_DIR"

# Create values.json for per-node computation values
cat > values.json << 'EOF'
{
  "dave": 42,
  "eve": 58
}
EOF

echo "📝 Created values.json with participant values:"
cat values.json
echo ""

echo "🐝 Creating 3 heavy nodes..."
echo ""

echo "📝 Registering alice (heavy)..."
uv run bee-hive register \
  --alias alice \
  --email alice@example.com \
  --node-type heavy \
  --password password123

echo ""
echo "📝 Registering bob (heavy)..."
uv run bee-hive register \
  --alias bob \
  --email bob@example.com \
  --node-type heavy \
  --password password123

echo ""
echo "📝 Registering charlie (heavy)..."
uv run bee-hive register \
  --alias charlie \
  --email charlie@example.com \
  --node-type heavy \
  --password password123

echo ""
echo "🪶 Creating 2 light nodes..."
echo ""

echo "📝 Registering dave (light)..."
uv run bee-hive register \
  --alias dave \
  --email dave@example.com \
  --node-type light \
  --password password123

echo ""
echo "📝 Registering eve (light)..."
uv run bee-hive register \
  --alias eve \
  --email eve@example.com \
  --node-type light \
  --password password123

echo ""
echo "⏳ Waiting for nodes to fully initialize and exchange keys..."
echo "   (Peer refresh happens every 5s)"
sleep 8

echo ""
echo "📋 Listing all registered nodes..."
uv run bee-hive list

echo ""
echo "🚀 Submitting computation #1: Per-node values from values.json"
echo "   dave=42, eve=58 → expected sum=100"
echo "   Proposer: dave | Aggregators: alice, bob, charlie (3 heavy nodes)"
echo "   Each target splits their value into 3 shares"
echo ""

uv run bee-hive submit "values.get(node_id, 0)" \
  --proposer dave \
  --aggregators alice,bob,charlie \
  --targets dave,eve \
  --deadline 5

echo ""
echo "⏳ Waiting for first computation to complete..."
sleep 6

echo ""
echo "🚀 Submitting computation #2: Fixed value test with 3 aggregators"
echo "   Each target returns 50 → expected sum=100"
echo "   Proposer: eve | Aggregators: alice, bob, charlie"
echo "   Demonstrates secret sharing: 50 split into 3 random-looking shares"
echo ""

uv run bee-hive submit "50" \
  --proposer eve \
  --aggregators alice,bob,charlie \
  --targets dave,eve \
  --deadline 5

echo ""
echo "⏳ Waiting for second computation to complete..."
sleep 6

echo ""
echo "🚀 Submitting computation #3: Random values with 3 aggregators"
echo "   Each target generates random number 10-50"
echo "   Proposer: dave | Aggregators: alice, bob, charlie"
echo "   Each aggregator gets 1 share per target, dave sums all results"
echo ""

uv run bee-hive submit "random.randint(10, 50)" \
  --proposer dave \
  --aggregators alice,bob,charlie \
  --targets dave,eve \
  --deadline 5

echo ""
echo "⏳ Waiting for third computation to complete..."
sleep 6

echo ""
echo "✅ Test setup complete!"
echo ""
echo "📊 View results:"
echo "  cat ./sandbox/alice/data/final_*.json"
echo ""
echo "🔍 Useful commands:"
echo "  • View logs: BEE_HIVE_DIR=./sandbox uv run bee-hive logs <alias>"
echo "  • List nodes: BEE_HIVE_DIR=./sandbox uv run bee-hive list"
echo "  • Check peers: BEE_HIVE_DIR=./sandbox uv run bee-hive peers <alias>"
echo ""
echo "📁 Data locations (local sandbox):"
echo "  • ./sandbox/alice/data/ (aggregator - only sees random shares)"
echo "  • ./sandbox/bob/data/ (aggregator - only sees random shares)"
echo "  • ./sandbox/charlie/data/ (aggregator - only sees random shares)"
echo "  • ./sandbox/dave/data/ (participant - computes + receives final results)"
echo "  • ./sandbox/eve/data/ (participant - computes + receives final results)"
echo ""
echo "💡 To modify values: edit values.json and rerun computations"
echo ""
echo "📝 Expected results:"
echo "  • Computation #1: 42 + 58 = 100 (in ./sandbox/dave/data/final_*.json)"
echo "  • Computation #2: 50 + 50 = 100 (in ./sandbox/eve/data/final_*.json)"
echo "  • Computation #3: Random 20-100 (in ./sandbox/dave/data/final_*.json)"
echo ""
echo "🔐 Privacy guarantee:"
echo "  With 3 aggregators, each participant's value is split into 3 shares."
echo "  No single aggregator (alice, bob, charlie) can determine individual values!"
echo "  Requires ALL 3 aggregators to collude to break privacy."
