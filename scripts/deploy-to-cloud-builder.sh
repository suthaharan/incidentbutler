#!/bin/bash

# Deploy Agents to Elastic Cloud Agent Builder
# This script helps deploy agents to Agent Builder UI on cloud

# Load .env if it exists
if [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
fi

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "☁️  Deploying Agents to Elastic Cloud Agent Builder"
echo ""

# Check if cloud endpoint is set
if [ -z "$ELASTICSEARCH_ENDPOINT" ] || [[ "$ELASTICSEARCH_ENDPOINT" != *"cloud"* ]] && [[ "$ELASTICSEARCH_ENDPOINT" != *"elastic-cloud"* ]]; then
    echo -e "${YELLOW}⚠️  Cloud endpoint not detected${NC}"
    echo ""
    echo "Set your cloud credentials:"
    echo ""
    echo "  export ELASTICSEARCH_ENDPOINT='https://incident-butler-dev-fd404f.es.us-east-2.aws.elastic-cloud.com:9243'"
    echo "  export ELASTICSEARCH_USERNAME='elastic'"
    echo "  export ELASTICSEARCH_PASSWORD='your-password'"
    echo ""
    echo "Or create a .env file with:"
    echo "  ELASTICSEARCH_ENDPOINT=https://incident-butler-dev-fd404f.es.us-east-2.aws.elastic-cloud.com:9243"
    echo "  ELASTICSEARCH_USERNAME=elastic"
    echo "  ELASTICSEARCH_PASSWORD=your-password"
    echo ""
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

ELASTICSEARCH_ENDPOINT="${ELASTICSEARCH_ENDPOINT:-https://incident-butler-dev-fd404f.es.us-east-2.aws.elastic-cloud.com:9243}"
ELASTICSEARCH_USERNAME="${ELASTICSEARCH_USERNAME:-elastic}"
ELASTICSEARCH_PASSWORD="${ELASTICSEARCH_PASSWORD}"

if [ -z "$ELASTICSEARCH_PASSWORD" ]; then
    echo -e "${RED}❌ ELASTICSEARCH_PASSWORD is required!${NC}"
    echo ""
    echo "Set it:"
    echo "  export ELASTICSEARCH_PASSWORD='your-password'"
    echo ""
    echo "Or add to .env file:"
    echo "  ELASTICSEARCH_PASSWORD=your-password"
    exit 1
fi

echo "📍 Endpoint: $ELASTICSEARCH_ENDPOINT"
echo "👤 Username: $ELASTICSEARCH_USERNAME"
echo ""

# Verify credentials first
echo "🔐 Verifying credentials..."
response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    "$ELASTICSEARCH_ENDPOINT/_cluster/health" 2>&1)
http_code=$(echo "$response" | tail -n1)

if [ "$http_code" -ne 200 ]; then
    echo -e "${RED}❌ Authentication failed (HTTP $http_code)${NC}"
    echo ""
    echo "Run credential verification:"
    echo "  ./scripts/verify-credentials.sh"
    exit 1
fi

echo -e "${GREEN}✅ Credentials verified${NC}"
echo ""

# Check Agent Builder API
echo "🔍 Checking Agent Builder API..."
echo "   (UI is accessible, checking API endpoint...)"

# Try different API endpoint patterns
KIBANA_URL=$(echo "$ELASTICSEARCH_ENDPOINT" | sed 's|:9243||' | sed 's|\.es\.|.kb.|')

# Try Elasticsearch API endpoint
test_response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    -X PUT "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/_test" \
    -H "Content-Type: application/json" \
    -d '{"name":"test"}' 2>&1)

test_code=$(echo "$test_response" | tail -n1)
test_body=$(echo "$test_response" | sed '$d')

# Clean up test
curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    -X DELETE "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/_test" > /dev/null 2>&1

if echo "$test_body" | grep -q "no handler found"; then
    echo -e "${YELLOW}⚠️  Elasticsearch API endpoint not found${NC}"
    echo ""
    echo "Since you can see the Agent Builder UI, Agent Builder IS enabled."
    echo "The API might use a different endpoint or authentication method."
    echo ""
    echo -e "${BLUE}💡 Trying alternative approaches...${NC}"
    echo ""
    echo "Option 1: Deploy via Kibana API (if available)"
    echo "Option 2: Use standard index storage (always works)"
    echo ""
    read -p "Continue with standard index storage? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo ""
        echo "You can also try deploying manually via Kibana Dev Tools:"
        echo "  1. Open: $KIBANA_URL/app/dev_tools"
        echo "  2. Run: PUT /.elastic-agent-builder/agents/planner"
        echo "  3. Paste agent JSON"
        exit 1
    fi
    echo ""
    echo -e "${YELLOW}Using standard index storage instead...${NC}"
    echo "Agents will work but won't appear in Agent Builder UI."
    echo ""
    USE_STANDARD_STORAGE=true
elif [ "$test_code" -eq 200 ] || [ "$test_code" -eq 201 ] || [ "$test_code" -eq 400 ]; then
    echo -e "${GREEN}✅ Agent Builder API is available${NC}"
    USE_STANDARD_STORAGE=false
else
    echo -e "${YELLOW}⚠️  Unexpected response (HTTP $test_code)${NC}"
    echo "   Continuing anyway..."
    USE_STANDARD_STORAGE=false
fi
echo ""

# Deploy agents
if [ "$USE_STANDARD_STORAGE" = true ]; then
    echo "📦 Deploying to standard index storage..."
    echo ""
    # Use the standard deployment script logic
    AGENTS_DIR="agents"
    DEPLOYED=0
    FAILED=0
    
    for agent_file in "$AGENTS_DIR"/*.json; do
        if [ -f "$agent_file" ]; then
            agent_name=$(basename "$agent_file" .json)
            echo "📦 Deploying: $agent_name"
            
            # Create index if needed
            curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
                -X PUT "$ELASTICSEARCH_ENDPOINT/agent-configs" \
                -H "Content-Type: application/json" \
                -d '{"mappings":{"properties":{"name":{"type":"keyword"},"config":{"type":"object"}}}}' > /dev/null 2>&1
            
            # Store agent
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
                -d "$agent_json" 2>&1)
            
            http_code=$(echo "$response" | tail -n1)
            if [ "$http_code" -eq 200 ] || [ "$http_code" -eq 201 ]; then
                echo -e "${GREEN}   ✅ Deployed to standard index${NC}"
                DEPLOYED=$((DEPLOYED + 1))
            else
                echo -e "${RED}   ❌ Failed (HTTP $http_code)${NC}"
                FAILED=$((FAILED + 1))
            fi
            echo ""
        fi
    done
else
    echo "🚀 Deploying agents to Agent Builder..."
    echo ""
    
    AGENTS_DIR="agents"
    DEPLOYED=0
    FAILED=0
    
    for agent_file in "$AGENTS_DIR"/*.json; do
        if [ -f "$agent_file" ]; then
            agent_name=$(basename "$agent_file" .json)
            echo "📦 Deploying: $agent_name"
            
            response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
                -X PUT "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/$agent_name" \
                -H "Content-Type: application/json" \
                -d @"$agent_file" 2>&1)
            
            http_code=$(echo "$response" | tail -n1)
            body=$(echo "$response" | sed '$d')
            
            if [ "$http_code" -eq 200 ] || [ "$http_code" -eq 201 ]; then
                echo -e "${GREEN}   ✅ Deployed successfully${NC}"
                DEPLOYED=$((DEPLOYED + 1))
            else
                echo -e "${RED}   ❌ Failed (HTTP $http_code)${NC}"
                if [ "$http_code" -eq 400 ]; then
                    echo -e "${YELLOW}   Format issue - showing error:${NC}"
                    if command -v jq > /dev/null 2>&1; then
                        echo "$body" | jq '.' 2>/dev/null | head -10 || echo "$body" | head -10
                    else
                        echo "$body" | head -10
                    fi
                fi
                FAILED=$((FAILED + 1))
            fi
            echo ""
        fi
    done
fi

# Deploy orchestrator
if [ -f "orchestrator.json" ]; then
    echo "📋 Deploying orchestrator..."
    response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
        -X PUT "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/orchestrators/incident-butler" \
        -H "Content-Type: application/json" \
        -d @orchestrator.json 2>&1)
    
    http_code=$(echo "$response" | tail -n1)
    if [ "$http_code" -eq 200 ] || [ "$http_code" -eq 201 ]; then
        echo -e "${GREEN}✅ Orchestrator deployed${NC}"
    else
        echo -e "${RED}❌ Orchestrator failed (HTTP $http_code)${NC}"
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
    if [ "$USE_STANDARD_STORAGE" = true ]; then
        echo -e "${GREEN}✅ All agents deployed to standard index!${NC}"
        echo ""
        echo "📱 View in Kibana Discover:"
        echo "   1. Create data view for 'agent-configs'"
        echo "   2. Or use Dev Tools: GET agent-configs/_search"
        echo ""
        echo "Note: Agents won't appear in Agent Builder UI with standard storage."
        echo "To use Agent Builder UI, deploy via Kibana Dev Tools:"
        echo "   See: scripts/deploy-via-kibana-dev-tools.md"
    else
        echo -e "${GREEN}✅ All agents deployed to Agent Builder!${NC}"
        echo ""
        echo "📱 View in Agent Builder UI:"
        echo "   https://incident-butler-dev-fd404f.kb.us-east-2.aws.elastic-cloud.com/app/agent_builder"
        echo ""
        echo "Next steps:"
        echo "  1. Open Agent Builder UI (link above)"
        echo "  2. You should see all deployed agents"
        echo "  3. Test agents in the UI"
    fi
else
    if [ $FAILED -gt 0 ]; then
        echo -e "${YELLOW}⚠️  Some agents failed to deploy${NC}"
        echo ""
        echo "If you see format errors, the agent configuration may need adjustment."
        echo "Check the error messages above for details."
        echo ""
        echo "Alternative: Deploy via Kibana Dev Tools:"
        echo "  1. Open: https://incident-butler-dev-fd404f.kb.us-east-2.aws.elastic-cloud.com/app/dev_tools"
        echo "  2. See: scripts/deploy-via-kibana-dev-tools.md for instructions"
    fi
fi

