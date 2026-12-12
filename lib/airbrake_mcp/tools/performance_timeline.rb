# frozen_string_literal: true

module AirbrakeMcp
  module Tools
    class PerformanceTimeline < MCP::Tool
      tool_name "performance_timeline"
      description "Performance monitoring: project-wide time series of request, DB query or job count " \
                  "and timings per minute, hour or day. Use it to find slow periods and traffic spikes"

      PERIODS = %w[minute hour day].freeze

      input_schema(
        properties: {
          project_id: { type: "integer", description: "Project ID (uses default if not specified)" },
          kind: { type: "string", description: "routes (default), queries or queues" },
          hours: { type: "integer", description: "Look-back window in hours (default: 24, max: 720)" },
          period: { type: "string", description: "Bucket size: minute, hour (default) or day" }
        }
      )

      def self.call(project_id: nil, kind: nil, hours: nil, period: nil, server_context:)
        client = server_context[:client]
        pid = project_id || client.project_id

        unless pid
          return ResponseHelper.text_response("Error: No project_id specified and no default configured", error: true)
        end

        kind = Client::PERFORMANCE_KINDS.include?(kind) ? kind : 'routes'
        period = PERIODS.include?(period) ? period : 'hour'
        hours, since = PerformanceHelper.window(hours)

        result = client.performance_stats(kind, project_id: pid, since: since, period: period)

        ResponseHelper.text_response(
          PerformanceFormatters.format_timeline(result, kind: kind, hours: hours, period: period)
        )
      rescue Client::ApiError => e
        ResponseHelper.text_response("Error: #{e.message}", error: true)
      end
    end
  end
end
