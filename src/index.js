const { Client } = require('@elastic/elasticsearch');
const config = require('./config');

/**
 * Elastic Incident Butler - Main Application
 * Multi-step AI agent for automated incident triage and response
 */

async function main() {
  console.log('🚀 Elastic Incident Butler');
  console.log(`📍 Environment: ${config.environment}`);
  console.log(`🔗 Elasticsearch: ${config.elasticsearch.node}`);
  console.log('');

  // Initialize Elasticsearch client
  const client = new Client({
    node: config.elasticsearch.node,
    auth: config.elasticsearch.auth,
    ssl: config.elasticsearch.ssl
  });

  try {
    // Test connection
    console.log('🔍 Testing Elasticsearch connection...');
    const info = await client.info();
    console.log(`✅ Connected to Elasticsearch cluster: ${info.cluster_name}`);
    console.log(`   Version: ${info.version.number}`);
    console.log('');

    // Check cluster health
    const health = await client.cluster.health();
    console.log(`📊 Cluster Health: ${health.status}`);
    console.log(`   Nodes: ${health.number_of_nodes}`);
    console.log(`   Data nodes: ${health.number_of_data_nodes}`);
    console.log('');

    console.log('✅ Setup complete! Ready to build agents.');
    console.log('');
    console.log('Next steps:');
    console.log('  1. Set up index templates (see projectdocs/11-hybrid-setup-guide.md)');
    console.log('  2. Generate test data (see projectdocs/03-test-data-generation.md)');
    console.log('  3. Configure agents (see projectdocs/04-agent-configuration.md)');

  } catch (error) {
    console.error('❌ Error connecting to Elasticsearch:', error.message);
    if (config.environment === 'local') {
      console.error('');
      console.error('💡 Make sure local Elasticsearch is running:');
      console.error('   docker-compose -f docker-compose.local.yml up -d');
    } else {
      console.error('');
      console.error('💡 Check your cloud credentials in .env.cloud');
    }
    process.exit(1);
  }
}

// Run if called directly
if (require.main === module) {
  main().catch(console.error);
}

module.exports = { main };

