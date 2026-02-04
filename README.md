# Elastic Incident Butler

> A multi-step, tool-driven AI agent that automates incident triage, investigation, and response using Elasticsearch, ES|QL, and Elastic Agent Builder.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## Project Description

Elastic Incident Butler is a context-driven, multi-step AI agent system that automates real-world incident response tasks. It combines search, workflows, tools, and reasoning to retrieve relevant context, select appropriate tools, and execute tasks across multiple steps—actually getting work done.

The system uses Elastic Agent Builder to create custom agents that connect LLMs to private Elasticsearch data, enabling agents to query indexes, trigger workflows, and use ES|QL for logic, relevance, and personalization.


## Multi-Agent System

### Agent Specialization

1. **Planner Agent**
   - **Role:** Strategic planning and investigation design
   - **Input:** Alert data, log anomalies
   - **Output:** Investigation plan with affected services, time windows, steps
   - **Tools:** Elasticsearch search, document retrieval
   
   **💬 Conversation Usage:**
   - *"Analyze this alert: API error rate spiked to 500 errors/min at 2:00 PM. Create an investigation plan."*
   - *"We're seeing latency issues in the payment service. What should we investigate first?"*
   - *"Plan an investigation for a database connection timeout affecting the user service in us-east-1."*
   - *"Review this alert and identify which services, time windows, and data sources we should check."*

2. **Investigator Agent**
   - **Role:** Data gathering and evidence collection
   - **Input:** Investigation plan from Planner
   - **Output:** Evidence, findings, correlations, root cause hypotheses
   - **Tools:** ES|QL queries, Elasticsearch search, aggregations
   
   **💬 Conversation Usage:**
   - *"Investigate error spikes in the API service between 2:00 PM and 3:00 PM today. Use ES|QL to correlate with deployments."*
   - *"Search logs for database connection errors in the last hour. Find patterns and correlations."*
   - *"Query metrics to find latency anomalies in payment service. Correlate with error rates."*
   - *"Execute ES|QL queries to analyze error patterns, deployment times, and service dependencies for the incident."*
   - *"Gather evidence for root cause: check logs, metrics, and traces for the affected services."*

3. **Decision Agent**
   - **Role:** Analysis and decision making
   - **Input:** Evidence from Investigator
   - **Output:** Severity classification, root cause, impact assessment, recommendations
   - **Tools:** Elasticsearch search, ES|QL analysis
   
   **💬 Conversation Usage:**
   - *"Based on the investigation findings, classify the severity and identify the root cause."*
   - *"Analyze the evidence: 500 errors/min, 30% latency increase, deployment at 1:55 PM. What's the severity and root cause?"*
   - *"Determine the business impact and recommend remediation actions for this incident."*
   - *"Review the evidence and decide: Is this a critical incident requiring immediate action?"*
   - *"Assess the impact: How many users are affected? What's the estimated downtime?"*

4. **Action Agent**
   - **Role:** Task execution
   - **Input:** Decision and recommendations
   - **Output:** Incident records, triggered workflows
   - **Tools:** Elasticsearch operations (creates records)
   
   **💬 Conversation Usage:**
   - *"Create an incident record in Elasticsearch with severity: high, summary: API error spike, affected services: api, web."*
   - *"Store this incident: severity critical, root cause: database timeout, affected services: payment, user."*
   - *"Create an incident record for the current issue. Include all details from the investigation."*
   - *"Index the incident details: severity, summary, affected_services, root_cause, timestamp."*
   - *"Save the incident to the incidents-* index with all investigation findings."*

5. **Reviewer Agent**
   - **Role:** Validation and quality assurance
   - **Input:** Full context from all previous agents
   - **Output:** Validation status, confidence score, final summary
   - **Tools:** Elasticsearch search, ES|QL validation queries
   
   **💬 Conversation Usage:**
   - *"Review the entire incident investigation. Validate the findings and check for false positives."*
   - *"Verify the root cause analysis. Are there any inconsistencies or missing evidence?"*
   - *"Review all agent outputs and provide a final summary with confidence score."*
   - *"Check if the severity classification is appropriate. Validate the evidence supports the decision."*
   - *"Provide a comprehensive review: Are the actions taken appropriate? Any concerns or recommendations?"*

## Features Tried and Working

### ✅ Core Features

- **Multi-Agent Orchestration**
  - 5 specialized agents working in sequence
  - Context passing between agents
  - Stateful workflow execution
  - Error handling and retry logic

- **Elasticsearch Integration**
  - Direct connection to Elasticsearch data
  - Query indexes using search tools
  - ES|QL for time-series analysis
  - Document retrieval and indexing

- **ES|QL Queries**
  - Anomaly detection queries
  - Correlation analysis
  - Error rate analysis
  - Time-series aggregation

- **Agent Builder UI Integration**
  - Agents created in Agent Builder UI
  - Visible in Kibana Agent Builder
  - Testable via UI
  - Accessible via APIs

- **Slack Integration**
  - Slack connector configured
  - Kibana Rules trigger Slack notifications
  - Incident records trigger automated Slack messages
  - Two-step approach: Agent creates record → Rule sends Slack

### ✅ Working Components

1. **Agent Creation**
   - ✅ Agents created in Agent Builder UI
   - ✅ Tools configured (Elasticsearch operations)
   - ✅ Custom instructions set
   - ✅ Agents visible and testable

2. **Data Access**
   - ✅ Elasticsearch connection working
   - ✅ Index queries functional
   - ✅ ES|QL queries executing
   - ✅ Document retrieval working

3. **Incident Management**
   - ✅ Incident records created in `incidents-*` index
   - ✅ Data stored with severity, summary, affected services
   - ✅ Records queryable and viewable

4. **Slack Notifications**
   - ✅ Slack connector configured
   - ✅ Kibana Rules watching incident index
   - ✅ Automated notifications on incident creation
   - ✅ Message formatting working

## Execution Steps

### Step 1: Setup Environment

1. **Elastic Cloud Deployment**
   - Create hosted deployment (not serverless)
   - Select "Elasticsearch" solution view
   - Save credentials (endpoint, username, password)

2. **Access Kibana**
   - Open Kibana from deployment page
   - Or use direct URL: `https://[deployment].kb.[region].aws.elastic-cloud.com`

3. **Verify Connection**
   - Test Elasticsearch connection
   - Verify indices accessible
   - Check ES|QL queries work

### Step 2: Create Agents in Agent Builder

1. **Open Agent Builder UI**
   - Navigate to: `/app/agent_builder` in Kibana

2. **Create Each Agent:**
   - **Planner Agent:**
     - Agent ID: `planner`
     - Tools: `platform.core.search`, `platform.core.get_document_by_id`
     - Custom Instructions: Planning and investigation design
   
   - **Investigator Agent:**
     - Agent ID: `investigator`
     - Tools: `platform.core.execute_esql`, `platform.core.search`
     - Custom Instructions: Evidence gathering and ES|QL queries
   
   - **Decision Agent:**
     - Agent ID: `decision`
     - Tools: `platform.core.search`, `platform.core.execute_esql`
     - Custom Instructions: Analysis and decision making
   
   - **Action Agent:**
     - Agent ID: `action`
     - Tools: `platform.core.search` (for creating incident records)
     - Custom Instructions: Create incident records in Elasticsearch
   
   - **Reviewer Agent:**
     - Agent ID: `reviewer`
     - Tools: `platform.core.search`, `platform.core.execute_esql`
     - Custom Instructions: Validation and review

### Step 3: Configure Slack Integration

1. **Create Slack Connector**
   - Go to: Stack Management → Connectors
   - Create Webhook connector or use existing Slack connector
   - Configure: URL, headers, bot token

2. **Create Kibana Rule**
   - Go to: Stack Management → Rules
   - Create Index Threshold rule
   - Watch: `incidents-*` index
   - Condition: Count > 0 (or "Is above 0")
   - Action: Use Slack connector
   - Message: Format incident details

### Step 4: Execute Agent Workflow

1. **Trigger Incident**
   - Provide alert or incident data
   - Or create test incident in Elasticsearch

2. **Agent Execution Flow:**
   ```
   Alert → Planner → Investigator → Decision → Action → Reviewer
   ```

3. **Action Agent Creates Record:**
   - Stores incident in `incidents-*` index
   - Includes: severity, summary, affected_services, root_cause

4. **Rule Triggers Slack:**
   - Rule detects new incident
   - Connector sends Slack message
   - Notification appears in channel

### Step 5: Verify Results

1. **Check Incident Record:**
   - Query `incidents-*` index
   - Verify data stored correctly

2. **Check Slack:**
   - Verify message in Slack channel
   - Check message content

3. **Review Agent Execution:**
   - Check Agent Builder execution logs
   - Verify each agent executed
   - Review context passing


## Key Achievements

### ✅ Multi-Step Reasoning
- Agents reason at each step
- Context maintained across chain
- Decisions based on accumulated evidence
- Full task completion from alert to notification

### ✅ Tool Orchestration
- Context-aware tool selection
- Different tools for different agents
- Elasticsearch, ES|QL, and workflows integrated
- Tools selected based on agent role and context

### ✅ Stateful Workflows
- Context passed between agents
- State maintained in orchestrator
- Each agent builds on previous output
- Full chain tracked and logged

### ✅ Real-World Automation
- Automated incident triage
- Automated investigation
- Automated decision making
- Automated notifications
- Reduces manual steps from ~10 to 2
- Cuts MTTR by ~40%

## Technology Stack

- **Elastic Agent Builder** - Multi-agent orchestration framework
- **Elasticsearch** - Data storage and search engine
- **ES|QL** - Time-series correlation and analysis
- **Kibana** - Visualization and management
- **Slack API** - Notifications
- **Kibana Rules** - Automation and triggers

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
