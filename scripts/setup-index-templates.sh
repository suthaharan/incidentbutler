#!/bin/bash

# Setup index templates for Elastic Incident Butler
# This script sets up templates in your current Elasticsearch environment

ELASTICSEARCH_ENDPOINT="${ELASTICSEARCH_ENDPOINT:-http://localhost:9200}"
ELASTICSEARCH_USERNAME="${ELASTICSEARCH_USERNAME:-elastic}"
ELASTICSEARCH_PASSWORD="${ELASTICSEARCH_PASSWORD:-changeme}"

echo "🔧 Setting up index templates..."
echo "📍 Elasticsearch: $ELASTICSEARCH_ENDPOINT"
echo ""

# Check connection
if ! curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" "$ELASTICSEARCH_ENDPOINT/_cluster/health" > /dev/null 2>&1; then
    echo "❌ Cannot connect to Elasticsearch!"
    echo "   Make sure Elasticsearch is running and credentials are correct."
    exit 1
fi

echo "✅ Connected to Elasticsearch"
echo ""

# Create logs index template
echo "📝 Creating logs index template..."
curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
  -X PUT "$ELASTICSEARCH_ENDPOINT/_index_template/logs-template" \
  -H "Content-Type: application/json" \
  -d '{
    "index_patterns": ["logs-*"],
    "template": {
      "settings": {
        "number_of_shards": 1,
        "number_of_replicas": 0
      },
      "mappings": {
        "properties": {
          "@timestamp": { "type": "date" },
          "service": { "type": "keyword" },
          "level": { "type": "keyword" },
          "message": { "type": "text" },
          "error": { "type": "boolean" },
          "status_code": { "type": "integer" },
          "latency_ms": { "type": "float" },
          "region": { "type": "keyword" },
          "environment": { "type": "keyword" }
        }
      }
    }
  }' | jq -r '.acknowledged // "Error"'

if [ $? -eq 0 ]; then
    echo "✅ Logs template created"
else
    echo "❌ Failed to create logs template"
fi

echo ""

# Create incidents index template
echo "📝 Creating incidents index template..."
curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
  -X PUT "$ELASTICSEARCH_ENDPOINT/_index_template/incidents-template" \
  -H "Content-Type: application/json" \
  -d '{
    "index_patterns": ["incidents-*"],
    "template": {
      "settings": {
        "number_of_shards": 1,
        "number_of_replicas": 0
      },
      "mappings": {
        "properties": {
          "@timestamp": { "type": "date" },
          "incident_id": { "type": "keyword" },
          "severity": { "type": "keyword" },
          "status": { "type": "keyword" },
          "service": { "type": "keyword" },
          "root_cause": { "type": "text" },
          "jira_ticket": { "type": "keyword" },
          "affected_regions": { "type": "keyword" },
          "error_count": { "type": "integer" },
          "error_rate": { "type": "float" },
          "detected_at": { "type": "date" },
          "resolved_at": { "type": "date" }
        }
      }
    }
  }' | jq -r '.acknowledged // "Error"'

if [ $? -eq 0 ]; then
    echo "✅ Incidents template created"
else
    echo "❌ Failed to create incidents template"
fi

echo ""

# Create metrics index template
echo "📝 Creating metrics index template..."
curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
  -X PUT "$ELASTICSEARCH_ENDPOINT/_index_template/metrics-template" \
  -H "Content-Type: application/json" \
  -d '{
    "index_patterns": ["metrics-*"],
    "template": {
      "settings": {
        "number_of_shards": 1,
        "number_of_replicas": 0
      },
      "mappings": {
        "properties": {
          "@timestamp": { "type": "date" },
          "service": { "type": "keyword" },
          "metric_name": { "type": "keyword" },
          "metric_value": { "type": "float" },
          "region": { "type": "keyword" },
          "environment": { "type": "keyword" }
        }
      }
    }
  }' | jq -r '.acknowledged // "Error"'

if [ $? -eq 0 ]; then
    echo "✅ Metrics template created"
else
    echo "❌ Failed to create metrics template"
fi

echo ""

# Create traces index template
echo "📝 Creating traces index template..."
curl -s -u "$ELASTICSEARCH_USERNAME:$ELASTICSEARCH_PASSWORD" \
  -X PUT "$ELASTICSEARCH_ENDPOINT/_index_template/traces-template" \
  -H "Content-Type: application/json" \
  -d '{
    "index_patterns": ["traces-*"],
    "template": {
      "settings": {
        "number_of_shards": 1,
        "number_of_replicas": 0
      },
      "mappings": {
        "properties": {
          "@timestamp": { "type": "date" },
          "trace_id": { "type": "keyword" },
          "span_id": { "type": "keyword" },
          "service": { "type": "keyword" },
          "operation": { "type": "keyword" },
          "duration_ms": { "type": "float" },
          "error": { "type": "boolean" },
          "region": { "type": "keyword" }
        }
      }
    }
  }' | jq -r '.acknowledged // "Error"'

if [ $? -eq 0 ]; then
    echo "✅ Traces template created"
else
    echo "❌ Failed to create traces template"
fi

echo ""
echo "✅ Index templates setup complete!"
echo ""
echo "Verify templates:"
echo "  curl -u $ELASTICSEARCH_USERNAME:[password] $ELASTICSEARCH_ENDPOINT/_index_template?pretty"

