#!/bin/bash

# Verify Elasticsearch credentials before deployment
# This helps catch authentication issues early

ELASTICSEARCH_ENDPOINT="${ELASTICSEARCH_ENDPOINT:-http://localhost:9200}"
ELASTICSEARCH_USERNAME="${ELASTICSEARCH_USERNAME:-elastic}"
ELASTICSEARCH_PASSWORD="${ELASTICSEARCH_PASSWORD:-changeme}"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "🔐 Verifying Elasticsearch Credentials"
echo "📍 Endpoint: $ELASTICSEARCH_ENDPOINT"
echo "👤 Username: $ELASTICSEARCH_USERNAME"
echo ""

# Check if password is set (not default)
if [ "$ELASTICSEARCH_PASSWORD" = "changeme" ] && [[ "$ELASTICSEARCH_ENDPOINT" == *"cloud"* ]] || [[ "$ELASTICSEARCH_ENDPOINT" == *"elastic-cloud"* ]]; then
    echo -e "${YELLOW}⚠️  Warning: Using default password 'changeme'${NC}"
    echo "   This won't work for Elastic Cloud!"
    echo ""
    echo "   Set your cloud password:"
    echo "   export ELASTICSEARCH_PASSWORD='your-actual-password'"
    echo ""
    echo "   Or create a .env file with:"
    echo "   ELASTICSEARCH_PASSWORD=your-actual-password"
    echo ""
fi

# Test basic connection
echo "🔍 Testing authentication..."
response=$(curl -s -w "\n%{http_code}" -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
    "$ELASTICSEARCH_ENDPOINT/_cluster/health" 2>&1)

http_code=$(echo "$response" | tail -n1)
body=$(echo "$response" | sed '$d')

if [ "$http_code" -eq 200 ]; then
    echo -e "${GREEN}✅ Authentication successful!${NC}"
    if command -v jq > /dev/null 2>&1; then
        cluster_name=$(echo "$body" | jq -r '.cluster_name // "unknown"' 2>/dev/null)
        status=$(echo "$body" | jq -r '.status // "unknown"' 2>/dev/null)
        echo "   Cluster: $cluster_name"
        echo "   Status: $status"
    fi
    exit 0
elif [ "$http_code" -eq 401 ]; then
    echo -e "${RED}❌ Authentication failed (HTTP 401)${NC}"
    echo ""
    echo -e "${YELLOW}Possible issues:${NC}"
    echo "   1. Wrong password"
    echo "   2. Wrong username (should be 'elastic' for cloud)"
    echo "   3. Credentials not set in environment"
    echo ""
    echo -e "${BLUE}How to fix:${NC}"
    echo ""
    echo "   For Elastic Cloud:"
    echo "   1. Get your password from Elastic Cloud deployment page"
    echo "   2. Set it:"
    echo "      export ELASTICSEARCH_PASSWORD='your-password'"
    echo ""
    echo "   Or use .env file:"
    echo "   1. Create/edit .env file"
    echo "   2. Add: ELASTICSEARCH_PASSWORD=your-password"
    echo "   3. Run script again"
    echo ""
    
    # Check if it's a cloud endpoint
    if [[ "$ELASTICSEARCH_ENDPOINT" == *"cloud"* ]] || [[ "$ELASTICSEARCH_ENDPOINT" == *"elastic-cloud"* ]]; then
        echo -e "${BLUE}Cloud-specific tips:${NC}"
        echo "   - Username should be: elastic"
        echo "   - Password is shown once during deployment creation"
        echo "   - Find it in: Elastic Cloud → Your Deployment → Credentials"
        echo "   - Or reset it: Elastic Cloud → Your Deployment → Security → Reset password"
    fi
    
    exit 1
elif [ "$http_code" -eq 000 ] || [ -z "$http_code" ]; then
    echo -e "${RED}❌ Cannot connect to Elasticsearch${NC}"
    echo "   Check:"
    echo "   - Endpoint URL is correct"
    echo "   - Elasticsearch is running"
    echo "   - Network connectivity"
    exit 1
else
    echo -e "${RED}❌ Connection failed (HTTP $http_code)${NC}"
    if command -v jq > /dev/null 2>&1; then
        error=$(echo "$body" | jq -r '.error.reason // .error // "Unknown error"' 2>/dev/null)
        echo "   Error: $error"
    else
        echo "$body" | head -3
    fi
    exit 1
fi

