#!/bin/bash

# Test Agent Builder API to understand expected format
# This helps diagnose deployment issues

ELASTICSEARCH_ENDPOINT="${ELASTICSEARCH_ENDPOINT:-http://localhost:9200}"
ELASTICSEARCH_USERNAME="${ELASTICSEARCH_USERNAME:-elastic}"
ELASTICSEARCH_PASSWORD="${ELASTICSEARCH_PASSWORD:-changeme}"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "🔍 Testing Agent Builder API"
echo "📍 Elasticsearch: $ELASTICSEARCH_ENDPOINT"
echo ""

# Check connection and authentication first
echo "🔍 Testing Elasticsearch connection and authentication..."
response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    "$ELASTICSEARCH_ENDPOINT/_cluster/health" 2>&1)
http_code=$(echo "$response" | tail -n1)

if [ "$http_code" -eq 200 ]; then
    echo -e "${GREEN}✅ Connected and authenticated${NC}"
elif [ "$http_code" -eq 401 ]; then
    echo -e "${RED}❌ Authentication failed (HTTP 401)${NC}"
    echo ""
    echo -e "${YELLOW}⚠️  Credentials issue!${NC}"
    echo ""
    echo "Run credential verification:"
    echo "  ./scripts/verify-credentials.sh"
    echo ""
    echo "Or set your password:"
    echo "  export ELASTICSEARCH_PASSWORD='your-actual-password'"
    echo ""
    exit 1
else
    echo -e "${RED}❌ Cannot connect to Elasticsearch (HTTP $http_code)${NC}"
    exit 1
fi
echo ""

# Test 1: Check if API exists
echo "1️⃣  Checking Agent Builder API availability..."
response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    -X GET "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder" 2>&1)
http_code=$(echo "$response" | tail -n1)
if [ "$http_code" -eq "404" ] || [ "$http_code" -eq "200" ]; then
    echo -e "${GREEN}   ✅ API endpoint exists${NC}"
else
    echo -e "${RED}   ❌ API endpoint not found (HTTP $http_code)${NC}"
fi
echo ""

# Test 2: Try to get list of agents (if any exist)
echo "2️⃣  Checking existing agents..."
response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    -X GET "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/_search?size=1" 2>&1)
http_code=$(echo "$response" | tail -n1)
body=$(echo "$response" | sed '$d')
if [ "$http_code" -eq "200" ]; then
    echo -e "${GREEN}   ✅ Can query agents${NC}"
    if command -v jq > /dev/null 2>&1; then
        count=$(echo "$body" | jq '.hits.total.value // 0' 2>/dev/null)
        echo "   Found $count agent(s)"
    fi
else
    echo -e "${YELLOW}   ⚠️  Query failed (HTTP $http_code)${NC}"
    echo "$body" | head -5
fi
echo ""

# Test 3: Try minimal agent config to see what format is expected
echo "3️⃣  Testing minimal agent configuration..."
minimal_agent='{
  "name": "test-agent",
  "description": "Test agent",
  "model": {
    "provider": "elastic"
  },
  "system_prompt": "You are a test agent"
}'

response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    -X PUT "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/test-agent" \
    -H "Content-Type: application/json" \
    -d "$minimal_agent" 2>&1)

http_code=$(echo "$response" | tail -n1)
body=$(echo "$response" | sed '$d')

if [ "$http_code" -eq 200 ] || [ "$http_code" -eq 201 ]; then
    echo -e "${GREEN}   ✅ Minimal config accepted${NC}"
    # Clean up test agent
    curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
        -X DELETE "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/test-agent" > /dev/null
else
    echo -e "${RED}   ❌ Minimal config rejected (HTTP $http_code)${NC}"
    echo -e "${YELLOW}   Error response:${NC}"
    if command -v jq > /dev/null 2>&1; then
        echo "$body" | jq '.' 2>/dev/null || echo "$body"
    else
        echo "$body"
    fi
fi
echo ""

# Test 4: Check actual agent config format
echo "4️⃣  Analyzing planner agent configuration..."
if [ -f "agents/planner.json" ]; then
    echo "   Agent config structure:"
    if command -v jq > /dev/null 2>&1; then
        echo "   - Name: $(jq -r '.name' agents/planner.json)"
        echo "   - Model provider: $(jq -r '.model.provider // "not set"' agents/planner.json)"
        echo "   - Model name: $(jq -r '.model.model // .model.name // "not set"' agents/planner.json)"
        echo "   - Tools: $(jq -r '.tools | length' agents/planner.json) tool(s)"
        echo "   - Has output_schema: $(jq -r 'if .output_schema then "yes" else "no" end' agents/planner.json)"
    else
        echo "   (Install 'jq' for detailed analysis)"
    fi
fi
echo ""

# Test 5: Try deploying with actual config and capture full error
echo "5️⃣  Testing actual agent deployment with error capture..."
if [ -f "agents/planner.json" ]; then
    response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
        -X PUT "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/planner-test" \
        -H "Content-Type: application/json" \
        -d @agents/planner.json 2>&1)
    
    http_code=$(echo "$response" | tail -n1)
    body=$(echo "$response" | sed '$d')
    
    if [ "$http_code" -eq 200 ] || [ "$http_code" -eq 201 ]; then
        echo -e "${GREEN}   ✅ Actual config accepted!${NC}"
        # Clean up
        curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
            -X DELETE "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/planner-test" > /dev/null
    else
        echo -e "${RED}   ❌ Actual config rejected (HTTP $http_code)${NC}"
        echo -e "${YELLOW}   Full error response:${NC}"
        if command -v jq > /dev/null 2>&1; then
            echo "$body" | jq '.' 2>/dev/null || echo "$body"
        else
            echo "$body"
        fi
        echo ""
        echo -e "${BLUE}   💡 This error shows what Agent Builder expects${NC}"
    fi
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📋 Summary:"
echo "   Use this output to understand Agent Builder API requirements"
echo "   Check the error messages above for format issues"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

