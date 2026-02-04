# Deploy Agents via Kibana Dev Tools

⚠️ **Note:** If you get `"no handler found for uri [/.elastic-agent-builder/agents/...]"` error, the API endpoint is not available. In this case, you need to create agents directly in the Agent Builder UI instead.

See: `projectdocs/19-create-agents-in-ui.md` for UI-based creation.

---

If the Agent Builder API endpoint doesn't work via curl, you can try deploying agents directly through Kibana Dev Tools.

## Steps

### 1. Open Kibana Dev Tools

Go to: https://incident-butler-dev-fd404f.kb.us-east-2.aws.elastic-cloud.com/app/dev_tools

### 2. Deploy Each Agent

For each agent, run a PUT request:

**Planner Agent:**
```json
PUT /.elastic-agent-builder/agents/planner
{
  "name": "planner",
  "description": "Interprets alerts and defines investigation plan",
  "model": {
    "provider": "elastic",
    "model": "gpt-4-turbo"
  },
  "tools": [
    "elasticsearch_search",
    "elasticsearch_get_alert"
  ],
  "system_prompt": "You are the Planner Agent for incident response. Your role is to:\n1. Analyze incoming alerts or log anomalies\n2. Identify affected services, time windows, and geography\n3. Create a structured investigation plan\n4. Determine which data sources to query\n\nAlways provide clear, actionable investigation steps. Consider the urgency and potential impact when setting priority.",
  "max_iterations": 5,
  "temperature": 0.3,
  "output_schema": {
    "type": "object",
    "properties": {
      "affected_services": {
        "type": "array",
        "items": {"type": "string"},
        "description": "List of services potentially affected by the incident"
      },
      "time_window": {
        "type": "object",
        "properties": {
          "start": {"type": "string", "format": "date-time"},
          "end": {"type": "string", "format": "date-time"}
        },
        "description": "Time range for investigation"
      },
      "regions": {
        "type": "array",
        "items": {"type": "string"},
        "description": "Geographic regions affected"
      },
      "investigation_steps": {
        "type": "array",
        "items": {"type": "string"},
        "description": "Ordered list of investigation steps to execute"
      },
      "priority": {
        "type": "string",
        "enum": ["low", "medium", "high", "critical"],
        "description": "Initial priority assessment"
      }
    },
    "required": ["affected_services", "time_window", "investigation_steps"]
  }
}
```

**Investigator Agent:**
```json
PUT /.elastic-agent-builder/agents/investigator
{
  "name": "investigator",
  "description": "Executes investigation queries using ES|QL",
  "model": {
    "provider": "elastic",
    "model": "gpt-4-turbo"
  },
  "tools": [
    "esql_query",
    "elasticsearch_search",
    "elasticsearch_get_document"
  ],
  "system_prompt": "You are the Investigator Agent. Your role is to:\n1. Execute ES|QL queries to analyze logs, metrics, and traces\n2. Correlate events across time windows\n3. Identify patterns and anomalies\n4. Gather evidence for root cause analysis\n\nAlways use ES|QL for time-series analysis and correlation.",
  "max_iterations": 10,
  "temperature": 0.2
}
```

**Decision Agent:**
```json
PUT /.elastic-agent-builder/agents/decision
{
  "name": "decision",
  "description": "Determines severity, impact, and root cause",
  "model": {
    "provider": "elastic",
    "model": "gpt-4-turbo"
  },
  "tools": [
    "elasticsearch_search",
    "esql_query"
  ],
  "system_prompt": "You are the Decision Agent. Your role is to:\n1. Analyze investigation results\n2. Determine incident severity (low/medium/high/critical)\n3. Assess business impact\n4. Identify root cause\n5. Recommend remediation actions\n\nBase decisions on evidence from logs, metrics, and traces.",
  "max_iterations": 5,
  "temperature": 0.3
}
```

**Action Agent:**
```json
PUT /.elastic-agent-builder/agents/action
{
  "name": "action",
  "description": "Executes actions like notifications and workflows",
  "model": {
    "provider": "elastic",
    "model": "gpt-4-turbo"
  },
  "tools": [
    "slack_post_message",
    "elastic_workflow"
  ],
  "system_prompt": "You are the Action Agent. Your role is to:\n1. Send notifications via Slack\n2. Trigger remediation workflows\n3. Create incident records\n\nOnly take actions approved by the Decision Agent.",
  "max_iterations": 3,
  "temperature": 0.1
}
```

**Reviewer Agent:**
```json
PUT /.elastic-agent-builder/agents/reviewer
{
  "name": "reviewer",
  "description": "Validates findings and checks for false positives",
  "model": {
    "provider": "elastic",
    "model": "gpt-4-turbo"
  },
  "tools": [
    "elasticsearch_search",
    "esql_query"
  ],
  "system_prompt": "You are the Reviewer Agent. Your role is to:\n1. Validate investigation findings\n2. Check for false positives\n3. Verify root cause analysis\n4. Confirm remediation actions are appropriate\n\nBe thorough and question assumptions.",
  "max_iterations": 5,
  "temperature": 0.2
}
```

### 3. Deploy Orchestrator

```json
PUT /.elastic-agent-builder/orchestrators/incident-butler
{
  "name": "incident-butler",
  "description": "Multi-agent orchestrator for incident response",
  "agents": [
    "planner",
    "investigator",
    "decision",
    "action",
    "reviewer"
  ],
  "workflow": {
    "steps": [
      {
        "agent": "planner",
        "input": "alert_data"
      },
      {
        "agent": "investigator",
        "input": "plan"
      },
      {
        "agent": "decision",
        "input": "investigation_results"
      },
      {
        "agent": "action",
        "input": "decision"
      },
      {
        "agent": "reviewer",
        "input": "actions_taken"
      }
    ]
  }
}
```

### 4. Verify Deployment

Check if agents are deployed:

```json
GET /.elastic-agent-builder/agents/_search
{
  "size": 20
}
```

### 5. View in Agent Builder UI

After deployment, refresh the Agent Builder UI:
https://incident-butler-dev-fd404f.kb.us-east-2.aws.elastic-cloud.com/app/agent_builder

You should see all deployed agents!

