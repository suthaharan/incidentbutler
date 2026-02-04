const SlackNotifier = require('./agents/slack-notifier');
const config = require('./config');

/**
 * Test Slack Integration
 */

async function main() {
  console.log('🧪 Testing Slack Integration');
  console.log('');

  // Check configuration
  if (!config.integrations.slack.botToken) {
    console.error('❌ SLACK_BOT_TOKEN not configured');
    console.error('');
    console.error('Please add to .env file:');
    console.error('  SLACK_BOT_TOKEN=xoxb-your-token');
    console.error('  SLACK_CHANNEL=#incidents');
    process.exit(1);
  }

  const notifier = new SlackNotifier();

  // Test with sample incident data
  const testIncident = {
    incident_id: 'test-' + Date.now(),
    severity: 'high',
    summary: 'Test incident from Elastic Incident Butler',
    description: 'This is a test message to verify Slack integration is working correctly.',
    affected_services: ['api', 'web'],
    root_cause: 'Testing Slack notification system',
    incident_record_id: 'inc-test-001'
  };

  console.log('📤 Sending test notification...');
  console.log(`   Channel: ${config.integrations.slack.channel || '#incidents'}`);
  console.log('');

  try {
    const result = await notifier.notifyIncident(testIncident);

    if (result.success) {
      console.log('✅ Slack notification sent successfully!');
      console.log(`   Message ID: ${result.messageId}`);
      console.log(`   Channel: ${result.channel}`);
      console.log('');
      console.log('✅ Slack integration is working!');
    } else {
      console.error('❌ Failed to send notification');
      if (result.reason === 'not_configured') {
        console.error('   Slack token not configured');
      } else if (result.error === 'not_in_channel') {
        console.error(`   Error: ${result.error}`);
        console.error('');
        console.error('💡 The bot needs to be invited to the channel!');
        console.error('');
        console.error('Fix this by:');
        console.error('  1. Go to Slack channel:', config.integrations.slack.channel);
        console.error('  2. Type: /invite @your-bot-name');
        console.error('  3. Or go to channel settings → Integrations → Add apps');
        console.error('');
        console.error('Or run: ./scripts/fix-slack-channel.sh');
      } else {
        console.error(`   Error: ${result.error}`);
      }
      process.exit(1);
    }
  } catch (error) {
    console.error('❌ Error:', error.message);
    process.exit(1);
  }
}

if (require.main === module) {
  main().catch(console.error);
}

module.exports = { main };

