#!/bin/bash

# Diagnose Agent Builder API format issues
# Shows exact error messages to help fix agent configuration

ELASTICSEARCH_ENDPOINT="${ELASTICSEARCH_ENDPOINT:-http://localhost:9200}"
ELASTICSEARCH_USERNAME="${ELASTICSEARCH_USERNAME:-elastic}"
ELASTICSEARCH_PASSWORD="${ELASTICSEARCH_PASSWORD:-changeme}"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "🔍 Diagnosing Agent Builder API Format Issues"
echo "📍 Elasticsearch: $ELASTICSEARCH_ENDPOINT"
echo ""

# Test with planner agent
if [ ! -f "agents/planner.json" ]; then
    echo -e "${RED}❌ agents/planner.json not found${NC}"
    exit 1
fi

echo "📋 Testing planner agent deployment..."
echo ""

# Try to deploy and capture full error
response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    -X PUT "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/planner-diagnostic" \
    -H "Content-Type: application/json" \
    -d @agents/planner.json 2>&1)

http_code=$(echo "$response" | tail -n1)
body=$(echo "$response" | sed '$d')

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 Response Analysis:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if [ "$http_code" -eq 200 ] || [ "$http_code" -eq 201 ]; then
    echo -e "${GREEN}✅ Success! Agent format is correct${NC}"
    # Clean up
    curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
        -X DELETE "$ELASTICSEARCH_ENDPOINT/.elastic-agent-builder/agents/planner-diagnostic" > /dev/null
else
    echo -e "${RED}❌ Failed (HTTP $http_code)${NC}"
    echo ""
    echo -e "${YELLOW}Full Error Response:${NC}"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    if command -v jq > /dev/null 2>&1; then
        echo "$body" | jq '.' 2>/dev/null || echo "$body"
    else
        echo "$body"
    fi
    
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo -e "${BLUE}💡 What to look for:${NC}"
    echo ""
    echo "Common format issues:"
    echo "  1. Model format:"
    echo "     - Wrong: {\"provider\": \"elastic\", \"model\": \"gpt-4\"}"
    echo "     - Right: Check error for expected format"
    echo ""
    echo "  2. Tools array:"
    echo "     - Tools must match exact Agent Builder tool names"
    echo "     - Check error for unsupported tools"
    echo ""
    echo "  3. Required fields:"
    echo "     - Missing required fields"
    echo "     - Invalid field types"
    echo ""
    echo "  4. Output schema:"
    echo "     - May not be supported"
    echo "     - Format might be different"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo -e "${YELLOW}Current agent config structure:${NC}"
    if command -v jq > /dev/null 2>&1; then
        echo ""
        echo "Fields in planner.json:"
        jq 'keys' agents/planner.json 2>/dev/null
        echo ""
        echo "Model config:"
        jq '.model' agents/planner.json 2>/dev/null
        echo ""
        echo "Tools:"
        jq '.tools' agents/planner.json 2>/dev/null
    else
        echo "  (Install 'jq' for detailed analysis)"
    fi
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📝 Next Steps:"
echo "  1. Review the error message above"
echo "  2. Compare with Agent Builder documentation"
echo "  3. Adjust agent configuration format"
echo "  4. Try deploying via Kibana UI to see validation"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

