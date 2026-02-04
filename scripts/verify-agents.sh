#!/bin/bash

# Verify Agent Deployment
# Checks if agents are properly deployed and accessible

ELASTICSEARCH_ENDPOINT="${ELASTICSEARCH_ENDPOINT:-http://localhost:9200}"
ELASTICSEARCH_USERNAME="${ELASTICSEARCH_USERNAME:-elastic}"
ELASTICSEARCH_PASSWORD="${ELASTICSEARCH_PASSWORD:-changeme}"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "🔍 Verifying Agent Deployment"
echo "📍 Elasticsearch: $ELASTICSEARCH_ENDPOINT"
echo ""

# Check connection
if ! curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" "$ELASTICSEARCH_ENDPOINT/_cluster/health" > /dev/null 2>&1; then
    echo -e "${RED}❌ Cannot connect to Elasticsearch!${NC}"
    exit 1
fi

# Check agent-configs index
echo "📋 Checking agent storage..."
response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    "$ELASTICSEARCH_ENDPOINT/agent-configs/_count")

http_code=$(echo "$response" | tail -n1)
if [ "$http_code" -eq 200 ]; then
    echo -e "${GREEN}✅ Agent storage index available${NC}"
else
    echo -e "${YELLOW}⚠️  Agent storage index not found, will create during deployment${NC}"
fi
echo ""

# Verify each agent
echo "🔍 Verifying agents..."
AGENTS=("planner" "investigator" "decision" "action" "reviewer")
VERIFIED=0
MISSING=0

for agent in "${AGENTS[@]}"; do
    echo -n "   Checking $agent... "
    
    response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
        "$ELASTICSEARCH_ENDPOINT/agent-configs/_doc/$agent")
    
    http_code=$(echo "$response" | tail -n1)
    
    if [ "$http_code" -eq 200 ]; then
        echo -e "${GREEN}✅ Found${NC}"
        VERIFIED=$((VERIFIED + 1))
    else
        echo -e "${RED}❌ Not found${NC}"
        MISSING=$((MISSING + 1))
    fi
done

echo ""

# Verify orchestrator
echo "🔍 Verifying orchestrator..."
response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    "$ELASTICSEARCH_ENDPOINT/agent-configs/_doc/orchestrator")

http_code=$(echo "$response" | tail -n1)
if [ "$http_code" -eq 200 ]; then
    echo -e "${GREEN}✅ Orchestrator found${NC}"
else
    echo -e "${RED}❌ Orchestrator not found${NC}"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 Verification Summary:"
echo -e "   ${GREEN}✅ Verified: $VERIFIED/5 agents${NC}"
if [ $MISSING -gt 0 ]; then
    echo -e "   ${RED}❌ Missing: $MISSING agents${NC}"
    echo ""
    echo "   To deploy missing agents, run:"
    echo "   ./scripts/deploy-agents.sh"
fi
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

