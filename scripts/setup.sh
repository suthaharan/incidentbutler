#!/bin/bash

# Setup script for Elastic Incident Butler - Hybrid Setup (Option 3)

echo "🚀 Setting up Elastic Incident Butler (Hybrid Setup)"
echo ""

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed. Please install Docker first."
    exit 1
fi

# Check if Docker Compose is installed
if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose is not installed. Please install Docker Compose first."
    exit 1
fi

# Create .env.local if it doesn't exist
if [ ! -f .env.local ]; then
    echo "📝 Creating .env.local..."
    cat > .env.local << EOF
# Local Elasticsearch Configuration
ELASTICSEARCH_ENDPOINT=http://localhost:9200
ELASTICSEARCH_USERNAME=elastic
ELASTICSEARCH_PASSWORD=changeme
ELASTICSEARCH_SSL_ENABLED=false

# Environment
ENVIRONMENT=local
LOG_LEVEL=debug
TEST_MODE=true

# Agent Configuration
AGENT_TEMPERATURE=0.7
AGENT_MAX_ITERATIONS=10
ENABLE_AUTO_ACTIONS=false
EOF
    echo "✅ Created .env.local"
fi

# Create .env.cloud template if it doesn't exist
if [ ! -f .env.cloud ]; then
    echo "📝 Creating .env.cloud template..."
    cat > .env.cloud << EOF
# Cloud Elasticsearch Configuration
# Update these values with your Elastic Cloud deployment credentials
ELASTICSEARCH_ENDPOINT=https://[your-deployment].cloud.es.io:9243
ELASTICSEARCH_USERNAME=elastic
ELASTICSEARCH_PASSWORD=[your-cloud-password]
ELASTICSEARCH_SSL_ENABLED=true

# Environment
ENVIRONMENT=cloud
LOG_LEVEL=info
TEST_MODE=false

# Agent Configuration
AGENT_TEMPERATURE=0.7
AGENT_MAX_ITERATIONS=10
ENABLE_AUTO_ACTIONS=true
EOF
    echo "✅ Created .env.cloud (update with your cloud credentials)"
fi

# Set initial environment to local
./scripts/switch-env.sh local

# Create necessary directories
echo "📁 Creating project directories..."
mkdir -p src/agents src/workflows src/esql scripts config/templates
echo "✅ Directories created"

# Install Node.js dependencies if package.json exists
if [ -f package.json ]; then
    if command -v npm &> /dev/null; then
        echo "📦 Installing Node.js dependencies..."
        npm install
        echo "✅ Dependencies installed"
    fi
fi

# Install Python dependencies if requirements.txt exists
if [ -f requirements.txt ]; then
    if command -v pip3 &> /dev/null; then
        echo "📦 Installing Python dependencies..."
        pip3 install -r requirements.txt
        echo "✅ Dependencies installed"
    fi
fi

echo ""
echo "✅ Setup complete!"
echo ""
echo "Next steps:"
echo "  1. Start local Elasticsearch:"
echo "     docker-compose -f docker-compose.local.yml up -d"
echo ""
echo "  2. Verify connection:"
echo "     npm start"
echo "     # or"
echo "     python src/index.py"
echo ""
echo "  3. Set up Elastic Cloud (see projectdocs/11-hybrid-setup-guide.md)"
echo ""
echo "  4. Switch environments:"
echo "     ./scripts/switch-env.sh local   # for local development"
echo "     ./scripts/switch-env.sh cloud   # for cloud testing"

