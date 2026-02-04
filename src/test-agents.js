const { processIncident } = require('./agents');
const config = require('./config');

/**
 * Test script for agent system
 */

async function main() {
  console.log('🧪 Testing Elastic Incident Butler Agents');
  console.log(`📍 Environment: ${config.environment}`);
  console.log('');

  // Sample alert
  const testAlert = {
    service: 'api',
    region: 'us-east',
    error_count: 150,
    threshold: 100,
    timestamp: new Date().toISOString(),
    message: 'High error rate detected'
  };

  try {
    const result = await processIncident(testAlert);
    
    console.log('');
    console.log('📊 Test Results:');
    console.log(JSON.stringify(result, null, 2));
    
  } catch (error) {
    console.error('❌ Test failed:', error);
    process.exit(1);
  }
}

if (require.main === module) {
  main().catch(console.error);
}

module.exports = { main };

