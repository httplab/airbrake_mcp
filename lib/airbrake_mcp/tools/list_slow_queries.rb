# frozen_string_literal: true

module AirbrakeMcp
  module Tools
    class ListSlowQueries < MCP::Tool
      tool_name "list_slow_queries"
      description "Performance monitoring: list database queries with call count, timings " \
                  "(mean, p95, p99 in ms), the code location that runs them and the routes they serve"

      input_schema(
        properties: {
          project_id: { type: "integer", description: "Project ID (uses default if not specified)" },
          hours: { type: "integer", description: "Look-back window in hours (default: 24, max: 720)" },
          order: { type: "string", description: "Sort by: total_time (count x mean, default), count, mean, p95, p99" },
          limit: { type: "integer", description: "Max queries to show (default: 20)" },
          environment: { type: "string", description: "Only this environment, e.g. production" },
          table: { type: "string", description: "Only queries that touch this table" }
        }
      )

      def self.call(project_id: nil, hours: nil, order: nil, limit: 20, environment: nil, table: nil,
                    server_context:)
        client = server_context[:client]
        pid = project_id || client.project_id

        unless pid
          return ResponseHelper.text_response("Error: No project_id specified and no default configured", error: true)
        end

        hours, since = PerformanceHelper.window(hours)
        order = PerformanceHelper.sort_order(order)

        queries, total = PerformanceHelper.fetch_all(client, 'queries', project_id: pid, since: since)
        queries = PerformanceHelper.filter_environment(queries, environment)
        queries = queries.select { |q| Array(q['tables']).include?(table) } if table && !table.empty?
        queries = PerformanceHelper.sort_and_limit(queries, order: order, limit: limit) { |q| q['stat'] }

        ResponseHelper.text_response(
          PerformanceFormatters.format_queries(queries, total: total, order: order, hours: hours)
        )
      rescue Client::ApiError => e
        ResponseHelper.text_response("Error: #{e.message}", error: true)
      end
    end
  end
end
