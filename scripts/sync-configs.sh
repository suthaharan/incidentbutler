#!/bin/bash

# Configuration sync script for Hybrid Setup (Option 3)
# Syncs index templates and configurations from local to cloud

echo "🔄 Syncing configurations from local to cloud..."

# Create config directory if it doesn't exist
mkdir -p config/templates

# Check if local Elasticsearch is running
if ! curl -s -u elastic:changeme http://localhost:9200/_cluster/health > /dev/null 2>&1; then
    echo "❌ Local Elasticsearch is not running!"
    echo "   Start it with: docker-compose -f docker-compose.local.yml up -d"
    exit 1
fi

# Export local index templates
echo "📥 Exporting index templates from local..."
curl -s -u elastic:changeme http://localhost:9200/_index_template/logs-template > config/templates/logs-template.json
curl -s -u elastic:changeme http://localhost:9200/_index_template/incidents-template > config/templates/incidents-template.json

if [ -s config/templates/logs-template.json ] && [ -s config/templates/incidents-template.json ]; then
    echo "✅ Templates exported successfully"
    echo ""
    echo "📤 To sync to cloud, update this script with your cloud credentials and run:"
    echo "   # Import to cloud (uncomment and update credentials)"
    echo "   # curl -u elastic:[cloud-password] -X PUT \"https://[cloud-endpoint]/_index_template/logs-template\" \\"
    echo "   #   -H \"Content-Type: application/json\" \\"
    echo "   #   -d @config/templates/logs-template.json"
else
    echo "❌ Failed to export templates. Make sure templates exist in local Elasticsearch."
    exit 1
fi

echo ""
echo "✅ Configuration sync complete!"
echo "   Templates saved to: config/templates/"

