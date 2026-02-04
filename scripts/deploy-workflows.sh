#!/bin/bash

# Deploy Workflows to Elasticsearch
# This script uploads workflow definitions to Elastic Workflows

ELASTICSEARCH_ENDPOINT="${ELASTICSEARCH_ENDPOINT:-http://localhost:9200}"
ELASTICSEARCH_USERNAME="${ELASTICSEARCH_USERNAME:-elastic}"
ELASTICSEARCH_PASSWORD="${ELASTICSEARCH_PASSWORD:-changeme}"

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "🔄 Deploying Elastic Workflows"
echo "📍 Elasticsearch: $ELASTICSEARCH_ENDPOINT"
echo ""

# Check connection
echo "🔍 Testing Elasticsearch connection..."
if ! curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" "$ELASTICSEARCH_ENDPOINT/_cluster/health" > /dev/null 2>&1; then
    echo -e "${RED}❌ Cannot connect to Elasticsearch!${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Connected to Elasticsearch${NC}"
echo ""

# Deploy each workflow
WORKFLOWS_DIR="workflows"
DEPLOYED=0
FAILED=0

for workflow_file in "$WORKFLOWS_DIR"/*.yaml; do
    if [ -f "$workflow_file" ]; then
        workflow_name=$(basename "$workflow_file" .yaml)
        echo "📦 Deploying workflow: $workflow_name"
        
        # Create workflow-configs index if it doesn't exist
        curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
            -X PUT "$ELASTICSEARCH_ENDPOINT/workflow-configs" \
            -H "Content-Type: application/json" \
            -d '{
              "mappings": {
                "properties": {
                  "name": {"type": "keyword"},
                  "content": {"type": "text"},
                  "yaml_content": {"type": "text"}
                }
              }
            }' > /dev/null 2>&1
        
        # Store workflow as document (YAML content as text)
        workflow_content=$(cat "$workflow_file")
        workflow_json=$(cat <<EOF
{
  "@timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "name": "$workflow_name",
  "yaml_content": $(python3 -c "import json; print(json.dumps('''$workflow_content'''))" 2>/dev/null || echo "\"$workflow_content\"")
}
EOF
)
        
        response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
            -X PUT "$ELASTICSEARCH_ENDPOINT/workflow-configs/_doc/$workflow_name" \
            -H "Content-Type: application/json" \
            -d "$workflow_json")
        
        http_code=$(echo "$response" | tail -n1)
        
        if [ "$http_code" -eq 200 ] || [ "$http_code" -eq 201 ]; then
            echo -e "${GREEN}   ✅ Workflow configuration stored${NC}"
            DEPLOYED=$((DEPLOYED + 1))
        else
            echo -e "${RED}   ❌ Failed to store workflow (HTTP $http_code)${NC}"
            FAILED=$((FAILED + 1))
        fi
        echo ""
    fi
done

# Summary
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 Deployment Summary:"
echo -e "   ${GREEN}✅ Deployed: $DEPLOYED workflows${NC}"
if [ $FAILED -gt 0 ]; then
    echo -e "   ${RED}❌ Failed: $FAILED workflows${NC}"
fi
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

