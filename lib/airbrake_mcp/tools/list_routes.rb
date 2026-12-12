# frozen_string_literal: true

module AirbrakeMcp
  module Tools
    class ListRoutes < MCP::Tool
      tool_name "list_routes"
      description "Performance monitoring: list HTTP routes with request count, response times " \
                  "(mean, p50, p95, p99 in ms), 4xx/5xx breakdown and error rate over a recent time window"

      input_schema(
        properties: {
          project_id: { type: "integer", description: "Project ID (uses default if not specified)" },
          hours: { type: "integer", description: "Look-back window in hours (default: 24, max: 720)" },
          order: { type: "string", description: "Sort by: total_time (count x mean, default), count, mean, p95, p99" },
          limit: { type: "integer", description: "Max routes to show (default: 20)" },
          environment: { type: "string", description: "Only this environment, e.g. production" },
          route: { type: "string", description: "Only routes whose path contains this text" }
        }
      )

      def self.call(project_id: nil, hours: nil, order: nil, limit: 20, environment: nil, route: nil,
                    server_context:)
        client = server_context[:client]
        pid = project_id || client.project_id

        unless pid
          return ResponseHelper.text_response("Error: No project_id specified and no default configured", error: true)
        end

        hours, since = PerformanceHelper.window(hours)
        order = PerformanceHelper.sort_order(order)

        routes, total = PerformanceHelper.fetch_all(client, 'routes', project_id: pid, since: since)
        routes = PerformanceHelper.filter_environment(routes, environment)
        routes = routes.select { |r| r['route'].to_s.include?(route) } if route && !route.empty?
        routes = PerformanceHelper.sort_and_limit(routes, order: order, limit: limit) { |r| r['total'] }

        ResponseHelper.text_response(
          PerformanceFormatters.format_routes(routes, total: total, order: order, hours: hours)
        )
      rescue Client::ApiError => e
        ResponseHelper.text_response("Error: #{e.message}", error: true)
      end
    end
  end
end
