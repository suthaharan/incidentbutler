#!/bin/bash

# Test Slack Integration
# Verifies Slack configuration and sends a test message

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
NC='\033[0m'

echo "🔍 Testing Slack Integration"
echo ""

# Check if Slack token is configured
if [ -z "$SLACK_BOT_TOKEN" ]; then
    echo -e "${RED}❌ SLACK_BOT_TOKEN not found in environment${NC}"
    echo ""
    echo "Please add to .env file:"
    echo "  SLACK_BOT_TOKEN=xoxb-your-token"
    echo "  SLACK_CHANNEL=#incidents"
    echo ""
    echo "To get a token:"
    echo "  1. Go to https://api.slack.com/apps"
    echo "  2. Create app or use existing"
    echo "  3. Add 'chat:write' scope"
    echo "  4. Install to workspace"
    echo "  5. Copy Bot User OAuth Token"
    exit 1
fi

if [ -z "$SLACK_CHANNEL" ]; then
    echo -e "${YELLOW}⚠️  SLACK_CHANNEL not set, using default: #incidents${NC}"
    SLACK_CHANNEL="#incidents"
fi

echo -e "${GREEN}✅ Slack token found${NC}"
echo -e "${BLUE}   Channel: $SLACK_CHANNEL${NC}"
echo ""

# Test Slack API connection
echo "🔍 Testing Slack API connection..."
response=$(curl -s -w "\n%{http_code}" \
    -X POST "https://slack.com/api/auth.test" \
    -H "Authorization: Bearer $SLACK_BOT_TOKEN" \
    -H "Content-Type: application/json")

http_code=$(echo "$response" | tail -n1)
body=$(echo "$response" | sed '$d')

if [ "$http_code" -eq 200 ]; then
    ok=$(echo "$body" | grep -o '"ok":true' || echo "")
    if [ -n "$ok" ]; then
        team=$(echo "$body" | grep -o '"team":"[^"]*"' | cut -d'"' -f4)
        user=$(echo "$body" | grep -o '"user":"[^"]*"' | cut -d'"' -f4)
        echo -e "${GREEN}✅ Slack API connection successful${NC}"
        echo -e "${BLUE}   Team: $team${NC}"
        echo -e "${BLUE}   Bot User: $user${NC}"
    else
        error=$(echo "$body" | grep -o '"error":"[^"]*"' | cut -d'"' -f4)
        echo -e "${RED}❌ Slack API error: $error${NC}"
        exit 1
    fi
else
    echo -e "${RED}❌ Failed to connect to Slack API${NC}"
    exit 1
fi

echo ""

# Send test message
echo "📤 Sending test message to $SLACK_CHANNEL..."
test_message=$(cat <<EOF
{
  "channel": "$SLACK_CHANNEL",
  "text": "🧪 Test message from Elastic Incident Butler",
  "blocks": [
    {
      "type": "header",
      "text": {
        "type": "plain_text",
        "text": "🧪 Test Message"
      }
    },
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "This is a test message from Elastic Incident Butler.\n\nIf you see this, Slack integration is working correctly! ✅"
      }
    },
    {
      "type": "section",
      "fields": [
        {
          "type": "mrkdwn",
          "text": "*Time:*\n$(date)"
        },
        {
          "type": "mrkdwn",
          "text": "*Status:*\n✅ Connected"
        }
      ]
    }
  ]
}
EOF
)

response=$(curl -s -w "\n%{http_code}" \
    -X POST "https://slack.com/api/chat.postMessage" \
    -H "Authorization: Bearer $SLACK_BOT_TOKEN" \
    -H "Content-Type: application/json" \
    -d "$test_message")

http_code=$(echo "$response" | tail -n1)
body=$(echo "$response" | sed '$d')

if [ "$http_code" -eq 200 ]; then
    ok=$(echo "$body" | grep -o '"ok":true' || echo "")
    if [ -n "$ok" ]; then
        ts=$(echo "$body" | grep -o '"ts":"[^"]*"' | cut -d'"' -f4)
        channel=$(echo "$body" | grep -o '"channel":"[^"]*"' | cut -d'"' -f4)
        echo -e "${GREEN}✅ Test message sent successfully!${NC}"
        echo -e "${BLUE}   Message ID: $ts${NC}"
        echo -e "${BLUE}   Channel: $channel${NC}"
        echo ""
        echo -e "${GREEN}✅ Slack integration is working!${NC}"
    else
        error=$(echo "$body" | grep -o '"error":"[^"]*"' | cut -d'"' -f4)
        echo -e "${RED}❌ Failed to send message: $error${NC}"
        echo ""
        
        if [ "$error" = "not_in_channel" ]; then
            echo -e "${YELLOW}💡 The bot needs to be invited to the channel!${NC}"
            echo ""
            echo "Quick fix:"
            echo "  1. Go to Slack channel: $SLACK_CHANNEL"
            echo "  2. Type: /invite @your-bot-name"
            echo "  3. Or run: ./scripts/fix-slack-channel.sh"
            echo ""
        else
            echo "Common issues:"
            echo "  - Bot not added to channel: Invite bot to $SLACK_CHANNEL"
            echo "  - Invalid channel name: Use format #channel-name"
            echo "  - Missing scope: Ensure 'chat:write' scope is added"
        fi
        exit 1
    fi
else
    echo -e "${RED}❌ Failed to send message (HTTP $http_code)${NC}"
    exit 1
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${GREEN}✅ Slack Integration Test Complete!${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

