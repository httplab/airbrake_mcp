# frozen_string_literal: true

module AirbrakeMcp
  module Tools
    class ListDeploys < MCP::Tool
      tool_name "list_deploys"
      description "List deploys recorded in Airbrake, to line releases up with errors and performance changes"

      input_schema(
        properties: {
          project_id: { type: "integer", description: "Project ID (uses default if not specified)" },
          page: { type: "integer", description: "Page number (default: 1)" },
          limit: { type: "integer", description: "Results per page (default: 20)" }
        }
      )

      def self.call(project_id: nil, page: 1, limit: 20, server_context:)
        client = server_context[:client]
        pid = project_id || client.project_id

        unless pid
          return ResponseHelper.text_response("Error: No project_id specified and no default configured", error: true)
        end

        result = client.deploys(project_id: pid, page: page, limit: limit)

        ResponseHelper.text_response(PerformanceFormatters.format_deploys(result))
      rescue Client::ApiError => e
        ResponseHelper.text_response("Error: #{e.message}", error: true)
      end
    end
  end
end
