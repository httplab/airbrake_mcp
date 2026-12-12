# frozen_string_literal: true

module AirbrakeMcp
  module Tools
    class ListQueues < MCP::Tool
      tool_name "list_queues"
      description "Performance monitoring: list background job queues with job count, timings and errors"

      input_schema(
        properties: {
          project_id: { type: "integer", description: "Project ID (uses default if not specified)" },
          hours: { type: "integer", description: "Look-back window in hours (default: 24, max: 720)" }
        }
      )

      def self.call(project_id: nil, hours: nil, server_context:)
        client = server_context[:client]
        pid = project_id || client.project_id

        unless pid
          return ResponseHelper.text_response("Error: No project_id specified and no default configured", error: true)
        end

        hours, since = PerformanceHelper.window(hours)
        queues, = PerformanceHelper.fetch_all(client, 'queues', project_id: pid, since: since)

        ResponseHelper.text_response(PerformanceFormatters.format_queues(queues, hours: hours))
      rescue Client::ApiError => e
        ResponseHelper.text_response("Error: #{e.message}", error: true)
      end
    end
  end
end
