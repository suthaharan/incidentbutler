"""
Elastic Incident Butler - Main Application
Multi-step AI agent for automated incident triage and response
"""
from elasticsearch import Elasticsearch
from config import config

def main():
    print('🚀 Elastic Incident Butler')
    print(f'📍 Environment: {config["environment"]}')
    print(f'🔗 Elasticsearch: {config["elasticsearch"]["endpoint"]}')
    print('')

    # Initialize Elasticsearch client
    endpoint = config['elasticsearch']['endpoint']
    
    # Determine SSL settings from endpoint URL
    if endpoint.startswith('https://'):
        verify_certs = config['elasticsearch']['ssl_enabled']
    else:
        verify_certs = False
    
    es_config = {
        'hosts': [endpoint],
        'basic_auth': (
            config['elasticsearch']['username'],
            config['elasticsearch']['password']
        ),
        'request_timeout': 30,
        'verify_certs': verify_certs
    }
    
    # Set API compatibility version for Elasticsearch 8.x
    es_config['headers'] = {
        'Accept': 'application/vnd.elasticsearch+json; compatible-with=8',
        'Content-Type': 'application/vnd.elasticsearch+json; compatible-with=8'
    }

    client = Elasticsearch(**es_config)

    try:
        # Test connection
        print('🔍 Testing Elasticsearch connection...')
        info = client.info()
        print(f'✅ Connected to Elasticsearch cluster: {info["cluster_name"]}')
        print(f'   Version: {info["version"]["number"]}')
        print('')

        # Check cluster health
        health = client.cluster.health()
        print(f'📊 Cluster Health: {health["status"]}')
        print(f'   Nodes: {health["number_of_nodes"]}')
        print(f'   Data nodes: {health["number_of_data_nodes"]}')
        print('')

        print('✅ Setup complete! Ready to build agents.')
        print('')
        print('Next steps:')
        print('  1. Set up index templates (see projectdocs/11-hybrid-setup-guide.md)')
        print('  2. Generate test data (see projectdocs/03-test-data-generation.md)')
        print('  3. Configure agents (see projectdocs/04-agent-configuration.md)')

    except Exception as error:
        print(f'❌ Error connecting to Elasticsearch: {error}')
        if config['environment'] == 'local':
            print('')
            print('💡 Make sure local Elasticsearch is running:')
            print('   docker-compose -f docker-compose.local.yml up -d')
        else:
            print('')
            print('💡 Check your cloud credentials in .env.cloud')
        exit(1)

if __name__ == '__main__':
    main()

