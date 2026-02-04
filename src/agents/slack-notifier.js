const axios = require('axios');
const config = require('../config');

/**
 * Slack Notification Service
 * Handles posting incident notifications to Slack
 */

class SlackNotifier {
  constructor() {
    this.botToken = config.integrations.slack.botToken;
    this.channel = config.integrations.slack.channel;
  }

  async notifyIncident(incidentData) {
    if (!this.botToken) {
      console.warn('⚠️  Slack bot token not configured, skipping notification');
      return { success: false, reason: 'not_configured' };
    }

    try {
      const message = this.formatMessage(incidentData);
      
      const response = await axios.post(
        'https://slack.com/api/chat.postMessage',
        {
          channel: this.channel,
          text: message.text,
          blocks: message.blocks
        },
        {
          headers: {
            'Authorization': `Bearer ${this.botToken}`,
            'Content-Type': 'application/json'
          }
        }
      );

      if (response.data.ok) {
        return {
          success: true,
          messageId: response.data.ts,
          channel: response.data.channel
        };
      } else {
        return {
          success: false,
          error: response.data.error
        };
      }
    } catch (error) {
      console.error('❌ Slack notification failed:', error.message);
      return {
        success: false,
        error: error.message
      };
    }
  }

  formatMessage(incidentData) {
    const severityEmoji = {
      'critical': '🔴',
      'high': '🟠',
      'medium': '🟡',
      'low': '🟢'
    };

    const emoji = severityEmoji[incidentData.severity] || '⚪';
    const blocks = [
      {
        type: 'header',
        text: {
          type: 'plain_text',
          text: `${emoji} ${incidentData.severity.toUpperCase()} Incident: ${incidentData.incident_id}`
        }
      },
      {
        type: 'section',
        text: {
          type: 'mrkdwn',
          text: incidentData.summary || 'Incident detected'
        }
      }
    ];

    if (incidentData.affected_services && incidentData.affected_services.length > 0) {
      blocks.push({
        type: 'section',
        fields: [
          {
            type: 'mrkdwn',
            text: `*Affected Services:*\n${incidentData.affected_services.join(', ')}`
          }
        ]
      });
    }

    if (incidentData.root_cause) {
      blocks.push({
        type: 'section',
        text: {
          type: 'mrkdwn',
          text: `*Root Cause:*\n${incidentData.root_cause}`
        }
      });
    }

    if (incidentData.incident_record_id) {
      blocks.push({
        type: 'section',
        text: {
          type: 'mrkdwn',
          text: `*Incident ID:* ${incidentData.incident_record_id}`
        }
      });
    }

    return {
      text: `Incident: ${incidentData.incident_id}`,
      blocks: blocks
    };
  }
}

module.exports = SlackNotifier;

