#!/bin/bash

# Check Agent Deployment and Status
# Comprehensive check of agents, workflows, and integrations

ELASTICSEARCH_ENDPOINT="${ELASTICSEARCH_ENDPOINT:-http://localhost:9200}"
ELASTICSEARCH_USERNAME="${ELASTICSEARCH_USERNAME:-elastic}"
ELASTICSEARCH_PASSWORD="${ELASTICSEARCH_PASSWORD:-changeme}"

# Load environment variables
if [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
fi

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

echo "🔍 Elastic Incident Butler - System Check"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# 1. Check Elasticsearch Connection
echo "1️⃣  Elasticsearch Connection"
echo -n "   Testing connection... "
if curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" "$ELASTICSEARCH_ENDPOINT/_cluster/health" > /dev/null 2>&1; then
    health=$(curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" "$ELASTICSEARCH_ENDPOINT/_cluster/health" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)
    echo -e "${GREEN}✅ Connected${NC} (Status: $health)"
else
    echo -e "${RED}❌ Failed${NC}"
    exit 1
fi
echo ""

# 2. Check Agent Configurations
echo "2️⃣  Agent Configurations"
AGENTS=("planner" "investigator" "decision" "action" "reviewer")
AGENTS_FOUND=0
AGENTS_MISSING=0

for agent in "${AGENTS[@]}"; do
    echo -n "   $agent... "
    
    # Check if agent file exists locally
    if [ -f "agents/$agent.json" ]; then
        echo -n "[local ✅] "
    else
        echo -n "[local ❌] "
    fi
    
    # Check if deployed to Elasticsearch
    response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
        "$ELASTICSEARCH_ENDPOINT/agent-configs/_doc/$agent")
    
    http_code=$(echo "$response" | tail -n1)
    if [ "$http_code" -eq 200 ]; then
        echo -e "[deployed ${GREEN}✅${NC}]"
        AGENTS_FOUND=$((AGENTS_FOUND + 1))
    else
        echo -e "[deployed ${RED}❌${NC}]"
        AGENTS_MISSING=$((AGENTS_MISSING + 1))
    fi
done

echo ""
if [ $AGENTS_FOUND -eq 5 ]; then
    echo -e "   ${GREEN}✅ All agents deployed (5/5)${NC}"
else
    echo -e "   ${YELLOW}⚠️  $AGENTS_FOUND/5 agents deployed${NC}"
    if [ $AGENTS_MISSING -gt 0 ]; then
        echo "   Run: ./scripts/deploy-agents.sh"
    fi
fi
echo ""

# 3. Check Workflows
echo "3️⃣  Workflows"
WORKFLOWS=("create_incident_record" "notify_slack")
WORKFLOWS_FOUND=0

for workflow in "${WORKFLOWS[@]}"; do
    echo -n "   $workflow... "
    
    if [ -f "workflows/$workflow.yaml" ]; then
        echo -n "[local ✅] "
    else
        echo -n "[local ❌] "
    fi
    
    response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
        "$ELASTICSEARCH_ENDPOINT/workflow-configs/_doc/$workflow")
    
    http_code=$(echo "$response" | tail -n1)
    if [ "$http_code" -eq 200 ]; then
        echo -e "[deployed ${GREEN}✅${NC}]"
        WORKFLOWS_FOUND=$((WORKFLOWS_FOUND + 1))
    else
        echo -e "[deployed ${RED}❌${NC}]"
    fi
done

echo ""
if [ $WORKFLOWS_FOUND -eq 2 ]; then
    echo -e "   ${GREEN}✅ All workflows deployed (2/2)${NC}"
else
    echo -e "   ${YELLOW}⚠️  $WORKFLOWS_FOUND/2 workflows deployed${NC}"
    echo "   Run: ./scripts/deploy-workflows.sh"
fi
echo ""

# 4. Check Orchestrator
echo "4️⃣  Orchestrator"
echo -n "   orchestrator.json... "
if [ -f "orchestrator.json" ]; then
    echo -n "[local ✅] "
else
    echo -n "[local ❌] "
fi

response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    "$ELASTICSEARCH_ENDPOINT/agent-configs/_doc/orchestrator")

http_code=$(echo "$response" | tail -n1)
if [ "$http_code" -eq 200 ]; then
    echo -e "[deployed ${GREEN}✅${NC}]"
else
    echo -e "[deployed ${RED}❌${NC}]"
fi
echo ""

# 5. Check Index Templates
echo "5️⃣  Index Templates"
TEMPLATES=("logs-template" "incidents-template" "metrics-template" "traces-template")
TEMPLATES_FOUND=0

for template in "${TEMPLATES[@]}"; do
    echo -n "   $template... "
    response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
        "$ELASTICSEARCH_ENDPOINT/_index_template/$template")
    
    http_code=$(echo "$response" | tail -n1)
    if [ "$http_code" -eq 200 ]; then
        echo -e "${GREEN}✅${NC}"
        TEMPLATES_FOUND=$((TEMPLATES_FOUND + 1))
    else
        echo -e "${RED}❌${NC}"
    fi
done

echo ""
if [ $TEMPLATES_FOUND -eq 4 ]; then
    echo -e "   ${GREEN}✅ All templates found (4/4)${NC}"
else
    echo -e "   ${YELLOW}⚠️  $TEMPLATES_FOUND/4 templates found${NC}"
    echo "   Run: ./scripts/setup-index-templates.sh"
fi
echo ""

# 6. Check Slack Integration
echo "6️⃣  Slack Integration"
if [ -z "$SLACK_BOT_TOKEN" ]; then
    echo -e "   ${RED}❌ SLACK_BOT_TOKEN not configured${NC}"
    echo "   Add to .env: SLACK_BOT_TOKEN=xoxb-..."
else
    echo -e "   ${GREEN}✅ Token configured${NC}"
    echo -n "   Testing connection... "
    
    response=$(curl -s -X POST "https://slack.com/api/auth.test" \
        -H "Authorization: Bearer $SLACK_BOT_TOKEN" \
        -H "Content-Type: application/json")
    
    ok=$(echo "$response" | grep -o '"ok":true' || echo "")
    if [ -n "$ok" ]; then
        echo -e "${GREEN}✅ Connected${NC}"
        if [ -n "$SLACK_CHANNEL" ]; then
            echo -e "   ${BLUE}   Channel: $SLACK_CHANNEL${NC}"
        else
            echo -e "   ${YELLOW}   ⚠️  SLACK_CHANNEL not set (using default: #incidents)${NC}"
        fi
    else
        error=$(echo "$response" | grep -o '"error":"[^"]*"' | cut -d'"' -f4)
        echo -e "${RED}❌ Failed: $error${NC}"
    fi
fi
echo ""

# 7. Check Test Data
echo "7️⃣  Test Data"
log_count=$(curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    "$ELASTICSEARCH_ENDPOINT/logs-*/_count" | grep -o '"count":[0-9]*' | cut -d':' -f2)

incident_count=$(curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    "$ELASTICSEARCH_ENDPOINT/incidents-*/_count" | grep -o '"count":[0-9]*' | cut -d':' -f2)

if [ -n "$log_count" ] && [ "$log_count" -gt 0 ]; then
    echo -e "   ${GREEN}✅ Logs: $log_count documents${NC}"
else
    echo -e "   ${YELLOW}⚠️  No log data found${NC}"
    echo "   Run: python scripts/generate_test_data.py"
fi

if [ -n "$incident_count" ] && [ "$incident_count" -gt 0 ]; then
    echo -e "   ${GREEN}✅ Incidents: $incident_count documents${NC}"
else
    echo -e "   ${YELLOW}⚠️  No incident data found${NC}"
fi
echo ""

# Summary
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 Summary:"
echo -e "   Agents: ${GREEN}$AGENTS_FOUND/5${NC}"
echo -e "   Workflows: ${GREEN}$WORKFLOWS_FOUND/2${NC}"
echo -e "   Templates: ${GREEN}$TEMPLATES_FOUND/4${NC}"
echo -e "   Slack: $([ -n "$SLACK_BOT_TOKEN" ] && echo -e "${GREEN}✅${NC}" || echo -e "${RED}❌${NC}")"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if [ $AGENTS_FOUND -eq 5 ] && [ $WORKFLOWS_FOUND -eq 2 ] && [ $TEMPLATES_FOUND -eq 4 ]; then
    echo -e "${GREEN}✅ System is ready!${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Test agents: npm run test:agents"
    echo "  2. Test Slack: ./scripts/test-slack.sh"
    echo "  3. Process real incident: node src/test-agents.js"
else
    echo -e "${YELLOW}⚠️  Some components need setup${NC}"
    echo ""
    echo "Run setup commands:"
    [ $TEMPLATES_FOUND -lt 4 ] && echo "  ./scripts/setup-index-templates.sh"
    [ $AGENTS_FOUND -lt 5 ] && echo "  ./scripts/deploy-agents.sh"
    [ $WORKFLOWS_FOUND -lt 2 ] && echo "  ./scripts/deploy-workflows.sh"
fi

