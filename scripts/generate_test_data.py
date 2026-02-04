#!/usr/bin/env python3
"""
Test Data Generation Script for Elastic Incident Butler
Generates realistic logs, metrics, traces, and incidents for testing
"""

import os
import sys
from datetime import datetime, timedelta
from elasticsearch import Elasticsearch
from dotenv import load_dotenv
import random
from faker import Faker

# Load environment variables
load_dotenv()

# Configuration
ES_ENDPOINT = os.getenv('ELASTICSEARCH_ENDPOINT', 'http://localhost:9200')
ES_USERNAME = os.getenv('ELASTICSEARCH_USERNAME', 'elastic')
ES_PASSWORD = os.getenv('ELASTICSEARCH_PASSWORD', 'changeme')
ES_SSL_ENABLED = os.getenv('ELASTICSEARCH_SSL_ENABLED', 'false') == 'true'

# Initialize
fake = Faker()

def get_elasticsearch_client():
    """Initialize and return Elasticsearch client"""
    # Determine scheme from endpoint
    if ES_ENDPOINT.startswith('https://'):
        scheme = 'https'
        verify_certs = ES_SSL_ENABLED
    else:
        scheme = 'http'
        verify_certs = False
    
    es_config = {
        'hosts': [ES_ENDPOINT],
        'basic_auth': (ES_USERNAME, ES_PASSWORD),
        'request_timeout': 30,
        'verify_certs': verify_certs
    }
    
    # Set API compatibility version for Elasticsearch 8.x
    es_config['headers'] = {
        'Accept': 'application/vnd.elasticsearch+json; compatible-with=8',
        'Content-Type': 'application/vnd.elasticsearch+json; compatible-with=8'
    }
    
    return Elasticsearch(**es_config)

def generate_logs(es, days=7, logs_per_day=10000, incident_day=None):
    """Generate logs for specified number of days"""
    services = ['api', 'web', 'database', 'cache']
    regions = ['us-east', 'us-west', 'eu-west']
    levels = ['INFO', 'WARN', 'ERROR']
    level_weights = [0.80, 0.15, 0.05]  # 80% INFO, 15% WARN, 5% ERROR
    
    base_time = datetime.now() - timedelta(days=days)
    total_logs = 0
    
    print(f"📝 Generating logs for {days} days ({logs_per_day} logs/day)...")
    
    for day in range(days):
        current_date = base_time + timedelta(days=day)
        index_name = f"logs-app-{current_date.strftime('%Y.%m.%d')}"
        
        # Check if this is the incident day
        is_incident_day = (incident_day is not None and day == incident_day)
        
        for i in range(logs_per_day):
            service = random.choice(services)
            region = random.choice(regions)
            
            # Adjust error rate for incident scenarios
            if is_incident_day and service == 'api' and region == 'us-east':
                # Create incident: 15% error rate instead of 5%
                if random.random() < 0.15:
                    level = 'ERROR'
                    error_type = random.choice(['timeout', 'connection', 'pool_exhausted'])
                    status_code = 500
                    latency_ms = random.uniform(1000, 5000)
                    message = f"Database {error_type}: {fake.sentence()}"
                else:
                    level = random.choices(levels[:2], weights=[0.85, 0.15])[0]  # INFO or WARN
                    status_code = random.choice([200, 201, 204])
                    latency_ms = random.uniform(20, 200)
                    message = f"Request processed: {fake.sentence()}"
            else:
                # Normal operation
                level = random.choices(levels, weights=level_weights)[0]
                if level == 'ERROR':
                    status_code = 500
                    latency_ms = random.uniform(500, 2000)
                    message = f"Error occurred: {fake.sentence()}"
                else:
                    status_code = random.choice([200, 201, 204]) if level != 'ERROR' else 500
                    latency_ms = random.uniform(20, 200)
                    message = f"Operation completed: {fake.sentence()}"
            
            log_entry = {
                "@timestamp": (current_date + timedelta(
                    seconds=random.randint(0, 86400)
                )).isoformat() + "Z",
                "service": service,
                "level": level,
                "message": message,
                "status_code": status_code,
                "latency_ms": round(latency_ms, 2),
                "region": region,
                "environment": "production",
                "error": level == "ERROR"
            }
            
            try:
                es.index(index=index_name, document=log_entry)
                total_logs += 1
                
                # Progress indicator
                if total_logs % 1000 == 0:
                    print(f"   Generated {total_logs} logs...", end='\r')
            except Exception as e:
                print(f"\n❌ Error indexing log: {e}")
        
        print(f"✅ Generated {logs_per_day} logs for {index_name}")
    
    print(f"\n✅ Total logs generated: {total_logs}")
    return total_logs

def generate_incidents(es, count=5):
    """Generate sample incident records"""
    print(f"\n📝 Generating {count} incident records...")
    
    severities = ['low', 'medium', 'high', 'critical']
    services = ['api', 'web', 'database']
    statuses = ['open', 'investigating', 'resolved']
    
    base_time = datetime.now() - timedelta(days=7)
    
    for i in range(count):
        incident_time = base_time + timedelta(days=random.randint(0, 6), hours=random.randint(0, 23))
        severity = random.choice(severities)
        service = random.choice(services)
        status = random.choice(statuses)
        
        incident = {
            "@timestamp": incident_time.isoformat() + "Z",
            "incident_id": f"inc-2024-{str(i+1).zfill(3)}",
            "severity": severity,
            "status": status,
            "service": service,
            "root_cause": fake.sentence(),
            "affected_regions": random.sample(['us-east', 'us-west', 'eu-west'], random.randint(1, 2)),
            "error_count": random.randint(10, 500),
            "error_rate": round(random.uniform(5.0, 60.0), 2),
            "detected_at": incident_time.isoformat() + "Z",
            "resolved_at": (incident_time + timedelta(hours=random.randint(1, 24))).isoformat() + "Z" if status == 'resolved' else None
        }
        
        try:
            es.index(index="incidents-2024", document=incident)
            print(f"✅ Created incident: {incident['incident_id']} ({severity})")
        except Exception as e:
            print(f"❌ Error creating incident: {e}")
    
    print(f"✅ Generated {count} incidents")

def generate_metrics(es, days=7, metrics_per_day=1440):
    """Generate metrics data (1 per minute)"""
    print(f"\n📝 Generating metrics for {days} days...")
    
    services = ['api', 'web', 'database', 'cache']
    regions = ['us-east', 'us-west', 'eu-west']
    metric_names = ['cpu_usage', 'memory_usage', 'request_rate', 'error_rate']
    
    base_time = datetime.now() - timedelta(days=days)
    total_metrics = 0
    
    for day in range(days):
        current_date = base_time + timedelta(days=day)
        index_name = f"metrics-{current_date.strftime('%Y.%m.%d')}"
        
        for minute in range(metrics_per_day):
            timestamp = current_date + timedelta(minutes=minute)
            service = random.choice(services)
            region = random.choice(regions)
            metric_name = random.choice(metric_names)
            
            # Generate realistic metric values
            if metric_name == 'cpu_usage':
                metric_value = random.uniform(20.0, 80.0)
            elif metric_name == 'memory_usage':
                metric_value = random.uniform(40.0, 90.0)
            elif metric_name == 'request_rate':
                metric_value = random.uniform(100.0, 1000.0)
            else:  # error_rate
                metric_value = random.uniform(0.1, 5.0)
            
            metric_entry = {
                "@timestamp": timestamp.isoformat() + "Z",
                "service": service,
                "metric_name": metric_name,
                "metric_value": round(metric_value, 2),
                "region": region,
                "environment": "production"
            }
            
            try:
                es.index(index=index_name, document=metric_entry)
                total_metrics += 1
            except Exception as e:
                print(f"❌ Error indexing metric: {e}")
        
        print(f"✅ Generated {metrics_per_day} metrics for {index_name}")
    
    print(f"✅ Total metrics generated: {total_metrics}")

def main():
    """Main function"""
    print("🚀 Elastic Incident Butler - Test Data Generator")
    print(f"📍 Elasticsearch: {ES_ENDPOINT}")
    print(f"👤 Username: {ES_USERNAME}")
    print("")
    
    # Initialize Elasticsearch client
    try:
        es = get_elasticsearch_client()
        
        # Test connection
        print("🔍 Testing Elasticsearch connection...")
        info = es.info()
        print(f"✅ Connected to cluster: {info['cluster_name']}")
        print(f"   Version: {info['version']['number']}")
        print("")
    except Exception as e:
        print(f"❌ Cannot connect to Elasticsearch: {e}")
        print("")
        print("💡 Make sure:")
        print("   1. Elasticsearch is running")
        print("   2. Credentials are correct in .env file")
        print("   3. For local: docker-compose -f docker-compose.local.yml up -d")
        sys.exit(1)
    
    # Parse command line arguments
    days = 7
    logs_per_day = 1000  # Reduced for faster generation
    include_incident = True
    
    if len(sys.argv) > 1:
        days = int(sys.argv[1])
    if len(sys.argv) > 2:
        logs_per_day = int(sys.argv[2])
    
    print(f"📊 Configuration:")
    print(f"   Days: {days}")
    print(f"   Logs per day: {logs_per_day}")
    print(f"   Include incident scenario: {include_incident}")
    print("")
    
    # Generate data
    try:
        # Generate logs
        incident_day = days - 1 if include_incident else None  # Incident on last day
        generate_logs(es, days=days, logs_per_day=logs_per_day, incident_day=incident_day)
        
        # Generate incidents
        generate_incidents(es, count=5)
        
        # Generate metrics (optional, can be slow)
        generate_metrics_choice = input("\nGenerate metrics data? (y/n, default: n): ").strip().lower()
        if generate_metrics_choice == 'y':
            generate_metrics(es, days=days)
        
        print("")
        print("✅ Test data generation complete!")
        print("")
        print("Next steps:")
        print("  1. Verify data in Kibana: http://localhost:5601")
        print("  2. Test ES|QL queries in Dev Tools")
        print("  3. Start building your agents!")
        
    except KeyboardInterrupt:
        print("\n\n⚠️  Generation interrupted by user")
        sys.exit(1)
    except Exception as e:
        print(f"\n❌ Error during generation: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)

if __name__ == '__main__':
    main()

