#!/bin/bash

# Environment switcher script for Hybrid Setup (Option 3)
# Usage: ./scripts/switch-env.sh [local|cloud]

if [ "$1" == "local" ]; then
  cp .env.local .env
  echo "✅ Switched to LOCAL environment"
  echo "   Elasticsearch: http://localhost:9200"
elif [ "$1" == "cloud" ]; then
  cp .env.cloud .env
  echo "✅ Switched to CLOUD environment"
  echo "   Make sure .env.cloud has your cloud credentials configured!"
else
  echo "❌ Usage: ./scripts/switch-env.sh [local|cloud]"
  echo ""
  echo "Available environments:"
  echo "  local  - Use local Docker Elasticsearch"
  echo "  cloud  - Use Elastic Cloud deployment"
  exit 1
fi

