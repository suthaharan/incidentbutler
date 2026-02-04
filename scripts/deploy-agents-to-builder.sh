#!/bin/bash

# Deploy Agents to Elastic Agent Builder API
# This deploys agents to the .elastic-agent-builder system index
# so they appear in the Agent Builder UI

ELASTICSEARCH_ENDPOINT="${ELASTICSEARCH_ENDPOINT:-http://localhost:9200}"
ELASTICSEARCH_USERNAME="${ELASTICSEARCH_USERNAME:-elastic}"
ELASTICSEARCH_PASSWORD="${ELASTICSEARCH_PASSWORD:-changeme}"

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo "🚀 Deploying Agents to Elastic Agent Builder"
echo "📍 Elasticsearch: $ELASTICSEARCH_ENDPOINT"
echo ""

# Check connection and authentication
echo "🔍 Testing Elasticsearch connection and authentication..."
response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    "$ELASTICSEARCH_ENDPOINT/_cluster/health" 2>&1)
http_code=$(echo "$response" | tail -n1)

if [ "$http_code" -eq 200 ]; then
    echo -e "${GREEN}✅ Connected and authenticated${NC}"
elif [ "$http_code" -eq 401 ]; then
    echo -e "${RED}❌ Authentication failed (HTTP 401)${NC}"
    echo ""
    echo -e "${YELLOW}Credentials issue detected!${NC}"
    echo ""
    echo "Run credential verification:"
    echo "  ./scripts/verify-credentials.sh"
    echo ""
    echo "Or set credentials:"
    echo "  export ELASTICSEARCH_PASSWORD='your-password'"
    echo ""
    exit 1
else
    echo -e "${RED}❌ Cannot connect to Elasticsearch (HTTP $http_code)${NC}"
    echo "   Make sure Elasticsearch is running and endpoint is correct."
    exit 1
fi
echo ""

# Check if Agent Builder API is available
echo "🔍 Checking Agent Builder API availability..."
response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    -X PUT "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/_test" \
    -H "Content-Type: application/json" \
    -d '{"name":"test"}' 2>&1)

http_code=$(echo "$response" | tail -n1)
body=$(echo "$response" | sed '$d')

# Check for "no handler found" error
if echo "$body" | grep -q "no handler found"; then
    echo -e "${RED}❌ Agent Builder API is NOT available on this instance${NC}"
    echo ""
    if [[ "$ELASTICSEARCH_ENDPOINT" == *"localhost"* ]] || [[ "$ELASTICSEARCH_ENDPOINT" == *"127.0.0.1"* ]]; then
        echo -e "${YELLOW}⚠️  Local Docker Elasticsearch doesn't include Agent Builder${NC}"
        echo ""
        echo "Agent Builder is only available on:"
        echo "  ✅ Elastic Cloud deployments with Agent Builder enabled"
        echo "  ❌ Local Docker instances (not included)"
        echo ""
        echo "For local development, use:"
        echo "  ./scripts/deploy-agents.sh"
        echo ""
        echo "This stores agents in standard indices (not visible in Agent Builder UI"
        echo "but fully functional via API)."
    else
        echo -e "${YELLOW}⚠️  Agent Builder may not be enabled on this Elastic Cloud deployment${NC}"
        echo ""
        echo "To enable Agent Builder:"
        echo "  1. Go to Elastic Cloud → Your Deployment"
        echo "  2. Check if Agent Builder is available in Kibana"
        echo "  3. Contact Elastic support to enable Agent Builder"
        echo ""
        echo "Alternative: Use standard index storage:"
        echo "  ./scripts/deploy-agents.sh"
    fi
    exit 1
elif [ "$http_code" -eq "200" ] || [ "$http_code" -eq "201" ] || [ "$http_code" -eq "400" ]; then
    # 400 might mean format issue, but API exists
    echo -e "${GREEN}✅ Agent Builder API is available${NC}"
    # Clean up test
    curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
        -X DELETE "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/_test" > /dev/null 2>&1
    echo ""
else
    echo -e "${YELLOW}⚠️  Could not verify Agent Builder API (HTTP $http_code)${NC}"
    echo "   Continuing anyway..."
    echo ""
fi

# Deploy each agent
AGENTS_DIR="agents"
DEPLOYED=0
FAILED=0

for agent_file in "$AGENTS_DIR"/*.json; do
    if [ -f "$agent_file" ]; then
        agent_name=$(basename "$agent_file" .json)
        echo "📦 Deploying agent: $agent_name"
        
        # Deploy to Agent Builder API
        response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
            -X PUT "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/$agent_name" \
            -H "Content-Type: application/json" \
            -d @"$agent_file" 2>&1)
        
        http_code=$(echo "$response" | tail -n1)
        body=$(echo "$response" | sed '$d')
        
        if [ "$http_code" -eq 200 ] || [ "$http_code" -eq 201 ]; then
            echo -e "${GREEN}   ✅ Agent deployed to Agent Builder${NC}"
            DEPLOYED=$((DEPLOYED + 1))
        else
            echo -e "${RED}   ❌ Failed to deploy agent (HTTP $http_code)${NC}"
            if echo "$body" | grep -q "no handler found"; then
                echo -e "${YELLOW}   ⚠️  Agent Builder API not available on this instance${NC}"
                echo "   Use: ./scripts/deploy-agents.sh (stores in standard index)"
            elif [ "$http_code" -eq 400 ]; then
                echo -e "${YELLOW}   ⚠️  Bad Request - Format issue${NC}"
                echo -e "${BLUE}   Error details:${NC}"
                # Pretty print JSON error if possible
                if command -v jq > /dev/null 2>&1; then
                    echo "$body" | jq '.' 2>/dev/null | head -20 || echo "$body" | head -20
                else
                    echo "$body" | head -20
                fi
                echo ""
                echo -e "${BLUE}   💡 This is a format issue, not API availability${NC}"
                echo "   - Agent config format may not match Agent Builder requirements"
                echo "   - Model provider/configuration might be invalid"
                echo "   - Tools list might contain unsupported tools"
                echo "   - Check error message above for specific field issues"
            else
                echo -e "${YELLOW}   Error details:${NC}"
                if command -v jq > /dev/null 2>&1; then
                    echo "$body" | jq '.' 2>/dev/null | head -20 || echo "$body" | head -20
                else
                    echo "$body" | head -20
                fi
            fi
            FAILED=$((FAILED + 1))
        fi
        echo ""
    fi
done

# Deploy orchestrator
echo "📋 Deploying orchestrator configuration..."
if [ -f "orchestrator.json" ]; then
    response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
        -X PUT "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/orchestrators/incident-butler" \
        -H "Content-Type: application/json" \
        -d @orchestrator.json 2>&1)
    
    http_code=$(echo "$response" | tail -n1)
    body=$(echo "$response" | sed '$d')
    
    if [ "$http_code" -eq 200 ] || [ "$http_code" -eq 201 ]; then
        echo -e "${GREEN}✅ Orchestrator deployed to Agent Builder${NC}"
    else
        echo -e "${RED}❌ Failed to deploy orchestrator (HTTP $http_code)${NC}"
        if echo "$body" | grep -q "no handler found"; then
            echo -e "${YELLOW}   ⚠️  Agent Builder API not available${NC}"
        else
            echo "   Response: $body"
        fi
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

if [ $FAILED -eq 0 ] && [ $DEPLOYED -gt 0 ]; then
    echo -e "${GREEN}✅ All agents deployed to Agent Builder!${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Open Agent Builder UI in Kibana"
    echo "  2. You should see your agents listed"
    echo "  3. Test agents: npm run test:agents"
else
    if [ $FAILED -gt 0 ]; then
        echo -e "${YELLOW}⚠️  Some agents failed to deploy${NC}"
        echo ""
        echo "If Agent Builder API is not available, use:"
        echo "  ./scripts/deploy-agents.sh (stores in standard index)"
        echo ""
        echo "Agents stored in standard indices won't appear in Agent Builder UI,"
        echo "but can be viewed in Kibana Discover or Dev Tools."
    fi
fi

