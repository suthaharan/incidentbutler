#!/bin/bash

# Deploy Agent Configurations to Elasticsearch
# This script uploads agent configurations to Elasticsearch for use with Elastic Agent Builder

ELASTICSEARCH_ENDPOINT="${ELASTICSEARCH_ENDPOINT:-http://localhost:9200}"
ELASTICSEARCH_USERNAME="${ELASTICSEARCH_USERNAME:-elastic}"
ELASTICSEARCH_PASSWORD="${ELASTICSEARCH_PASSWORD:-changeme}"

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "🚀 Deploying Elastic Incident Butler Agents"
echo "📍 Elasticsearch: $ELASTICSEARCH_ENDPOINT"
echo ""

# Check connection
echo "🔍 Testing Elasticsearch connection..."
if ! curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" "$ELASTICSEARCH_ENDPOINT/_cluster/health" > /dev/null 2>&1; then
    echo -e "${RED}❌ Cannot connect to Elasticsearch!${NC}"
    echo "   Make sure Elasticsearch is running and credentials are correct."
    exit 1
fi
echo -e "${GREEN}✅ Connected to Elasticsearch${NC}"
echo ""

# Deploy each agent
AGENTS_DIR="agents"
DEPLOYED=0
FAILED=0

for agent_file in "$AGENTS_DIR"/*.json; do
    if [ -f "$agent_file" ]; then
        agent_name=$(basename "$agent_file" .json)
        echo "📦 Deploying agent: $agent_name"
        
        # Create index if it doesn't exist
        curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
            -X PUT "$ELASTICSEARCH_ENDPOINT/agent-configs" \
            -H "Content-Type: application/json" \
            -d '{
              "mappings": {
                "properties": {
                  "name": {"type": "keyword"},
                  "description": {"type": "text"},
                  "model": {"type": "object"},
                  "tools": {"type": "keyword"},
                  "system_prompt": {"type": "text"},
                  "max_iterations": {"type": "integer"},
                  "temperature": {"type": "float"}
                }
              }
            }' > /dev/null 2>&1
        
        # Store agent configuration in index
        agent_config=$(cat "$agent_file")
        agent_json=$(cat <<EOF
{
  "@timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "name": "$agent_name",
  "config": $agent_config
}
EOF
)
        
        response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
            -X PUT "$ELASTICSEARCH_ENDPOINT/agent-configs/_doc/$agent_name" \
            -H "Content-Type: application/json" \
            -d "$agent_json")
        
        http_code=$(echo "$response" | tail -n1)
        body=$(echo "$response" | sed '$d')
        
        if [ "$http_code" -eq 200 ] || [ "$http_code" -eq 201 ]; then
            echo -e "${GREEN}   ✅ Agent configuration stored${NC}"
            DEPLOYED=$((DEPLOYED + 1))
        else
            echo -e "${RED}   ❌ Failed to deploy agent (HTTP $http_code)${NC}"
            echo "   Response: $body"
            FAILED=$((FAILED + 1))
        fi
        echo ""
    fi
done

# Deploy orchestrator
echo "📋 Deploying orchestrator configuration..."
if [ -f "orchestrator.json" ]; then
    orchestrator_config=$(cat orchestrator.json)
    orchestrator_json=$(cat <<EOF
{
  "@timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "name": "incident-butler",
  "type": "orchestrator",
  "config": $orchestrator_config
}
EOF
)
    
    response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
        -X PUT "$ELASTICSEARCH_ENDPOINT/agent-configs/_doc/orchestrator" \
        -H "Content-Type: application/json" \
        -d "$orchestrator_json")
    
    http_code=$(echo "$response" | tail -n1)
    if [ "$http_code" -eq 200 ] || [ "$http_code" -eq 201 ]; then
        echo -e "${GREEN}✅ Orchestrator configuration stored${NC}"
    else
        echo -e "${RED}❌ Failed to store orchestrator${NC}"
    fi
    echo ""
fi

# Summary
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 Deployment Summary:"
echo -e "   ${GREEN}✅ Deployed: $DEPLOYED agents${NC}"
if [ $FAILED -gt 0 ]; then
    echo -e "   ${RED}❌ Failed: $FAILED agents${NC}"
fi
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✅ All agents deployed successfully!${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Verify deployment: ./scripts/verify-agents.sh"
    echo "  2. Test agents: npm run test:agents"
    echo "  3. Deploy workflows: ./scripts/deploy-workflows.sh"
else
    echo -e "${YELLOW}⚠️  Some agents failed to deploy${NC}"
    echo "   Check the errors above and verify:"
    echo "   - Elasticsearch is running"
    echo "   - Credentials are correct"
    echo "   - Agent Builder is available (or using alternative storage)"
fi

