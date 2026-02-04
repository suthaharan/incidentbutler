const IncidentOrchestrator = require('./orchestrator');

/**
 * Main entry point for agent system
 */

async function processIncident(alert) {
  const orchestrator = new IncidentOrchestrator();
  return await orchestrator.processIncident(alert);
}

module.exports = {
  IncidentOrchestrator,
  processIncident
};

