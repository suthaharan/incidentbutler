"""
Configuration module for Elastic Incident Butler
Supports both local and cloud environments
"""
import os
from dotenv import load_dotenv

load_dotenv()

config = {
    'elasticsearch': {
        'endpoint': os.getenv('ELASTICSEARCH_ENDPOINT'),
        'username': os.getenv('ELASTICSEARCH_USERNAME'),
        'password': os.getenv('ELASTICSEARCH_PASSWORD'),
        'ssl_enabled': os.getenv('ELASTICSEARCH_SSL_ENABLED', 'false') == 'true'
    },
    'environment': os.getenv('ENVIRONMENT', 'local'),
    'log_level': os.getenv('LOG_LEVEL', 'info'),
    'test_mode': os.getenv('TEST_MODE', 'false') == 'true',
    'agent': {
        'temperature': float(os.getenv('AGENT_TEMPERATURE', '0.7')),
        'max_iterations': int(os.getenv('AGENT_MAX_ITERATIONS', '10')),
        'enable_auto_actions': os.getenv('ENABLE_AUTO_ACTIONS', 'false') == 'true'
    },
    'integrations': {
        'jira': {
            'domain': os.getenv('JIRA_DOMAIN'),
            'api_token': os.getenv('JIRA_API_TOKEN'),
            'project_key': os.getenv('JIRA_PROJECT_KEY', 'INCIDENT')
        },
        'slack': {
            'bot_token': os.getenv('SLACK_BOT_TOKEN'),
            'channel': os.getenv('SLACK_CHANNEL', '#incidents')
        }
    }
}

# Validate required configuration
if not config['elasticsearch']['endpoint']:
    raise ValueError('ELASTICSEARCH_ENDPOINT is required. Check your .env file.')

if not config['elasticsearch']['username'] or not config['elasticsearch']['password']:
    raise ValueError('Elasticsearch credentials are required. Check your .env file.')

