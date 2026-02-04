const fs = require('fs');
const path = require('path');
const config = require('../config');

/**
 * Multi-Agent Orchestrator for Elastic Incident Butler
 * Coordinates the execution of Planner → Investigator → Decision → Action → Reviewer
 */

class IncidentOrchestrator {
  constructor() {
    this.orchestratorConfig = this.loadOrchestratorConfig();
    this.agents = this.loadAgents();
  }

  loadOrchestratorConfig() {
    const configPath = path.join(__dirname, '../../orchestrator.json');
    return JSON.parse(fs.readFileSync(configPath, 'utf8'));
  }

  loadAgents() {
    const agentsDir = path.join(__dirname, '../../agents');
    const agents = {};
    
    for (const agentName of this.orchestratorConfig.agents) {
      const agentPath = path.join(agentsDir, `${agentName}.json`);
      if (fs.existsSync(agentPath)) {
        agents[agentName] = JSON.parse(fs.readFileSync(agentPath, 'utf8'));
      }
    }
    
    return agents;
  }

  async processIncident(alert) {
    console.log('🚨 Processing incident alert...');
    console.log(`   Service: ${alert.service || 'unknown'}`);
    console.log(`   Region: ${alert.region || 'unknown'}`);
    console.log('');

    const results = {
      alert,
      timestamp: new Date().toISOString(),
      agents: {}
    };

    try {
      // Step 1: Planner Agent
      console.log('📋 Step 1: Planner Agent');
      const plan = await this.executeAgent('planner', { alert });
      results.agents.planner = plan;
      console.log(`   ✅ Plan created: ${plan.affected_services?.length || 0} services, ${plan.investigation_steps?.length || 0} steps`);
      console.log('');

      // Step 2: Investigator Agent
      console.log('🔍 Step 2: Investigator Agent');
      const findings = await this.executeAgent('investigator', { plan });
      results.agents.investigator = findings;
      console.log(`   ✅ Findings: ${findings.findings?.length || 0} evidence items`);
      console.log('');

      // Step 3: Decision Agent
      console.log('⚖️  Step 3: Decision Agent');
      const decision = await this.executeAgent('decision', { findings });
      results.agents.decision = decision;
      console.log(`   ✅ Severity: ${decision.severity?.toUpperCase() || 'UNKNOWN'}`);
      console.log(`   ✅ Root Cause: ${decision.root_cause || 'Unknown'}`);
      console.log('');

      // Step 4: Action Agent (only if severity is not low)
      if (decision.severity && decision.severity !== 'low') {
        console.log('🎬 Step 4: Action Agent');
        const actions = await this.executeAgent('action', { decision, findings, plan });
        results.agents.action = actions;
        console.log(`   ✅ Actions taken: ${actions.actions_taken?.length || 0}`);
        console.log('');
      } else {
        console.log('⏭️  Step 4: Action Agent (skipped - low severity)');
        console.log('');
      }

      // Step 5: Reviewer Agent
      console.log('✅ Step 5: Reviewer Agent');
      const review = await this.executeAgent('reviewer', {
        planner: plan,
        investigator: findings,
        decision: decision,
        action: results.agents.action
      });
      results.agents.reviewer = review;
      console.log(`   ✅ Validation: ${review.validation_status?.toUpperCase() || 'UNKNOWN'}`);
      console.log(`   ✅ Confidence: ${(review.confidence_score * 100).toFixed(0)}%`);
      console.log('');

      results.status = 'completed';
      results.final_summary = review.final_summary;

      console.log('🎉 Incident processing complete!');
      console.log('');
      console.log('Summary:');
      console.log(`   Severity: ${decision.severity?.toUpperCase()}`);
      console.log(`   Root Cause: ${decision.root_cause}`);
      console.log(`   Validation: ${review.validation_status}`);
      console.log('');

      return results;

    } catch (error) {
      console.error('❌ Error during incident processing:', error);
      results.status = 'error';
      results.error = error.message;
      throw error;
    }
  }

  async executeAgent(agentName, input) {
    // This is a placeholder - in production, this would call the actual agent execution
    // For now, it simulates agent behavior based on configuration
    
    const agent = this.agents[agentName];
    if (!agent) {
      throw new Error(`Agent ${agentName} not found`);
    }

    // Simulate agent execution
    // In production, this would:
    // 1. Call Elastic Agent Builder API
    // 2. Execute tools (ES|QL queries, searches, etc.)
    // 3. Return structured output
    
    console.log(`   Executing ${agent.name}...`);
    
    // Placeholder response based on agent type
    return this.simulateAgentResponse(agentName, input);
  }

  simulateAgentResponse(agentName, input) {
    // Placeholder responses for demonstration
    // In production, these would be actual agent outputs
    
    switch (agentName) {
      case 'planner':
        return {
          affected_services: input.alert?.service ? [input.alert.service] : ['api'],
          time_window: {
            start: new Date(Date.now() - 3600000).toISOString(),
            end: new Date().toISOString()
          },
          regions: input.alert?.region ? [input.alert.region] : ['us-east'],
          investigation_steps: [
            'Check error logs',
            'Analyze error rate',
            'Check latency metrics',
            'Identify root cause'
          ],
          priority: 'high'
        };

      case 'investigator':
        return {
          findings: [
            {
              evidence_type: 'error_spike',
              description: 'Error rate increased to 15%',
              timestamp: new Date().toISOString(),
              severity: 'high',
              data_source: 'logs',
              metrics: { error_count: 150, error_rate: 15.0 }
            }
          ],
          correlations: ['Error spike correlates with deployment time'],
          root_cause_hypotheses: ['Database connection pool exhausted', 'Deployment issue'],
          confidence: 0.85
        };

      case 'decision':
        return {
          severity: 'high',
          root_cause: 'Database connection pool exhausted',
          impact_assessment: {
            affected_users: '~10,000',
            revenue_impact: 'Moderate',
            service_degradation: 'API latency increased 5x'
          },
          recommended_actions: [
            { action: 'create_ticket', priority: 'immediate', estimated_time: '5min' },
            { action: 'notify_team', priority: 'immediate', estimated_time: '2min' }
          ],
          confidence: 0.8
        };

      case 'action':
        return {
          actions_taken: [
            {
              action_type: 'create_incident_record',
              status: 'success',
              result: 'inc-2024-001',
              timestamp: new Date().toISOString()
            },
            {
              action_type: 'notify_slack',
              status: 'success',
              result: 'Message posted',
              timestamp: new Date().toISOString()
            }
          ],
          incident_record_id: 'inc-2024-001'
        };

      case 'reviewer':
        return {
          validation_status: 'validated',
          confidence_score: 0.85,
          concerns: [],
          recommendations: ['Monitor database connection pool metrics'],
          final_summary: `High severity incident: Database connection pool exhausted in ${input.decision?.root_cause || 'api service'}. Error rate: 15%. Actions taken: Created incident record inc-2024-001, notified team via Slack.`,
          agent_reviews: {
            planner: 'Plan is comprehensive',
            investigator: 'Evidence is clear',
            decision: 'Severity classification appropriate',
            action: 'Actions executed successfully'
          }
        };

      default:
        return {};
    }
  }
}

module.exports = IncidentOrchestrator;

