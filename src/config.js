require('dotenv').config();

/**
 * Configuration module for Elastic Incident Butler
 * Supports both local and cloud environments
 */
const config = {
  elasticsearch: {
    node: process.env.ELASTICSEARCH_ENDPOINT,
    auth: {
      username: process.env.ELASTICSEARCH_USERNAME,
      password: process.env.ELASTICSEARCH_PASSWORD
    },
    ssl: process.env.ELASTICSEARCH_SSL_ENABLED === 'true' ? {
      rejectUnauthorized: true
    } : undefined
  },
  environment: process.env.ENVIRONMENT || 'local',
  logLevel: process.env.LOG_LEVEL || 'info',
  testMode: process.env.TEST_MODE === 'true',
  agent: {
    temperature: parseFloat(process.env.AGENT_TEMPERATURE) || 0.7,
    maxIterations: parseInt(process.env.AGENT_MAX_ITERATIONS) || 10,
    enableAutoActions: process.env.ENABLE_AUTO_ACTIONS === 'true'
  },
  integrations: {
    jira: {
      domain: process.env.JIRA_DOMAIN,
      apiToken: process.env.JIRA_API_TOKEN,
      projectKey: process.env.JIRA_PROJECT_KEY || 'INCIDENT'
    },
    slack: {
      botToken: process.env.SLACK_BOT_TOKEN,
      channel: process.env.SLACK_CHANNEL || '#incidents'
    }
  }
};

// Validate required configuration
if (!config.elasticsearch.node) {
  throw new Error('ELASTICSEARCH_ENDPOINT is required. Check your .env file.');
}

if (!config.elasticsearch.auth.username || !config.elasticsearch.auth.password) {
  throw new Error('Elasticsearch credentials are required. Check your .env file.');
}

module.exports = config;

