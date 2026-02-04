#!/bin/bash

# Fix Slack "not_in_channel" Error
# Provides instructions to invite bot to channel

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

echo "🔧 Fixing Slack 'not_in_channel' Error"
echo ""

if [ -z "$SLACK_CHANNEL" ]; then
    SLACK_CHANNEL="#incidents"
fi

echo "The error 'not_in_channel' means the bot needs to be invited to the channel."
echo ""
echo -e "${BLUE}Solution:${NC}"
echo ""
echo "1. Open Slack and go to channel: $SLACK_CHANNEL"
echo ""
echo "2. Invite the bot using one of these methods:"
echo ""
echo -e "${GREEN}   Method A: Using /invite command${NC}"
echo "   Type in the channel:"
echo "   /invite @your-bot-name"
echo ""
echo -e "${GREEN}   Method B: Via channel settings${NC}"
echo "   1. Click channel name → Settings"
echo "   2. Go to 'Integrations' tab"
echo "   3. Click 'Add apps'"
echo "   4. Find your bot and add it"
echo ""
echo -e "${GREEN}   Method C: Use a public channel${NC}"
echo "   Bots can post to public channels automatically"
echo "   Make sure $SLACK_CHANNEL is a public channel"
echo ""
echo "3. After inviting, test again:"
echo "   ./scripts/test-slack.sh"
echo ""

# Get bot name from token (if possible)
if [ -n "$SLACK_BOT_TOKEN" ]; then
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "🔍 Getting bot information..."
    
    response=$(curl -s -X POST "https://slack.com/api/auth.test" \
        -H "Authorization: Bearer $SLACK_BOT_TOKEN" \
        -H "Content-Type: application/json")
    
    ok=$(echo "$response" | grep -o '"ok":true' || echo "")
    if [ -n "$ok" ]; then
        user=$(echo "$response" | grep -o '"user":"[^"]*"' | cut -d'"' -f4)
        team=$(echo "$response" | grep -o '"team":"[^"]*"' | cut -d'"' -f4)
        
        echo -e "${GREEN}✅ Bot found:${NC}"
        echo "   Bot User ID: $user"
        echo "   Team: $team"
        echo ""
        echo "To invite, use: /invite @$user"
        echo "Or search for your bot name in Slack"
    else
        echo -e "${YELLOW}⚠️  Could not get bot info${NC}"
    fi
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📝 Quick Fix Steps:"
echo ""
echo "1. Go to Slack channel: $SLACK_CHANNEL"
echo "2. Type: /invite @your-bot-name"
echo "3. Run: ./scripts/test-slack.sh"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

