#!/bin/bash

# Setup Kibana Data Views for Agents and Workflows
# This makes agents visible in Kibana Discover

ELASTICSEARCH_ENDPOINT="${ELASTICSEARCH_ENDPOINT:-http://localhost:9200}"
ELASTICSEARCH_USERNAME="${ELASTICSEARCH_USERNAME:-elastic}"
ELASTICSEARCH_PASSWORD="${ELASTICSEARCH_PASSWORD:-changeme}"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "📊 Setting up Kibana Data Views"
echo "📍 Elasticsearch: $ELASTICSEARCH_ENDPOINT"
echo ""

# Get Kibana URL (assumes same base as Elasticsearch)
KIBANA_URL=$(echo "$ELASTICSEARCH_ENDPOINT" | sed 's/:9200/:5601/' | sed 's/:9243/:5601/')

echo "🔍 Note: Data views need to be created manually in Kibana"
echo ""
echo "To view agents in Kibana:"
echo ""
echo "1. Open Kibana: $KIBANA_URL"
echo "2. Go to: Stack Management → Data Views"
echo "3. Create data views for:"
echo ""
echo -e "${BLUE}   Agent Configurations:${NC}"
echo "   - Index pattern: agent-configs"
echo "   - Time field: @timestamp"
echo ""
echo -e "${BLUE}   Workflow Configurations:${NC}"
echo "   - Index pattern: workflow-configs"
echo "   - Time field: @timestamp"
echo ""
echo -e "${BLUE}   Incident Actions:${NC}"
echo "   - Index pattern: incidents-actions"
echo "   - Time field: @timestamp"
echo ""
echo "4. Then go to: Analytics → Discover"
echo "   Select the data view you want to view"
echo ""

# Alternative: Use API to create data views (if available)
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📋 Quick Access URLs (after creating data views):"
echo ""
echo "   Agents: $KIBANA_URL/app/discover#/?_g=(time:(from:now-7d,to:now))&_a=(index:'agent-configs')"
echo "   Workflows: $KIBANA_URL/app/discover#/?_g=(time:(from:now-7d,to:now))&_a=(index:'workflow-configs')"
echo "   Actions: $KIBANA_URL/app/discover#/?_g=(time:(from:now-7d,to:now))&_a=(index:'incidents-actions')"
echo ""

# Check if indices exist
echo "🔍 Checking indices..."
for index in "agent-configs" "workflow-configs" "incidents-actions"; do
    count=$(curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
        "$ELASTICSEARCH_ENDPOINT/$index/_count" | grep -o '"count":[0-9]*' | cut -d':' -f2)
    
    if [ -n "$count" ] && [ "$count" -gt 0 ]; then
        echo -e "   ${GREEN}✅ $index: $count documents${NC}"
    else
        echo -e "   ${YELLOW}⚠️  $index: No documents${NC}"
    fi
done

echo ""
echo "💡 Tip: Use Dev Tools to query agents directly:"
echo "   $KIBANA_URL/app/dev_tools"
echo ""
echo "   GET agent-configs/_search"
echo "   GET workflow-configs/_search"

