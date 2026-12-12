# frozen_string_literal: true

module AirbrakeMcp
  # Text formatting for performance monitoring data. Airbrake reports all
  # timings in milliseconds.
  module PerformanceFormatters
    module_function

    ROUTE_CATEGORIES = %w[success redirection clientError serverError].freeze

    def format_routes(routes, total:, order:, hours:)
      return "No route data in the last #{hours}h" if routes.empty?

      output = "Routes in the last #{hours}h, sorted by #{order} (showing #{routes.length} of #{total}):\n\n"

      routes.each_with_index do |route, i|
        output += "#{i + 1}. #{route['method']} #{route['route']} [#{route['environment']}] id:#{route['routeId']}\n"
        output += "   All: #{stat_line(route['total'], 'requests')}\n"
        output += "   5xx: #{stat_line(route['serverError'], 'requests')}\n" if any?(route['serverError'])
        output += "   4xx: #{stat_line(route['clientError'], 'requests')}\n" if any?(route['clientError'])
        if route['noticeCount'].to_i.positive?
          output += "   Errors: #{route['noticeCount']} notices (#{percent(route['errorRate'])} error rate)\n"
        end
        output += "\n"
      end

      output
    end

    def format_queries(queries, total:, order:, hours:)
      return "No database query data in the last #{hours}h" if queries.empty?

      output = "Database queries in the last #{hours}h, sorted by #{order} (showing #{queries.length} of #{total}):\n\n"

      queries.each_with_index do |query, i|
        output += "#{i + 1}. #{truncate(query['query'], 300)}\n"
        output += "   #{stat_line(query['stat'], 'calls')}\n"

        location = code_location(query)
        output += "   At: #{location}\n" if location

        routes = (query['routes'] || []).map { |r| "#{r['method']} #{r['route']}" }
        output += "   Routes: #{list_with_more(routes, 5)}\n" if routes.any?
        output += "\n"
      end

      output
    end

    def format_queues(queues, hours:)
      return "No queue data in the last #{hours}h" if queues.empty?

      output = "Queues in the last #{hours}h:\n\n"

      queues.each_with_index do |queue, i|
        output += "#{i + 1}. #{queue['queue']} [#{queue['environment']}]\n"
        output += "   #{stat_line(queue['stat'] || queue['total'], 'jobs')}\n"
        output += "   Errors: #{queue['errorCount']}\n" if queue['errorCount'].to_i.positive?
        output += "\n"
      end

      output
    end

    # Stats responses hold parallel arrays, one entry per time bucket. Route
    # stats are split by status class; query and queue stats have one "stat".
    def format_timeline(result, kind:, hours:, period:)
      times = result['time'] || []
      return "No #{kind} timeline data in the last #{hours}h" if times.empty?

      categories = kind == 'routes' ? ROUTE_CATEGORIES : %w[stat]
      output = "#{kind.capitalize} per #{period}, last #{hours}h (UTC, ms):\n"

      categories.each do |category|
        series = result[category]
        next unless series.is_a?(Hash) && Array(series['count']).sum.positive?

        output += "\n#{category == 'stat' ? 'All' : category}:\n"
        output += format("  %-16s %7s %8s %8s %8s\n", 'time', 'count', 'mean', 'p95', 'p99')

        times.each_with_index do |time, i|
          count = Array(series['count'])[i].to_i
          next if count.zero?

          output += format("  %-16s %7d %8s %8s %8s\n", short_time(time), count,
                           at(series['mean'], i), at(series['p95'], i), at(series['p99'], i))
        end
      end

      notices = Array(result['noticeCount']).sum
      output += "\nError notices in window: #{notices}\n" if notices.positive?
      output
    end

    def format_deploys(result)
      deploys = result['deploys'] || []
      return 'No deploys found' if deploys.empty?

      output = "Found #{result['count'] || deploys.length} deploys:\n\n"

      deploys.each do |deploy|
        version = deploy['version'] || deploy['revision'].to_s[0, 12]
        output += "- #{deploy['createdAt'] || 'unknown time'} #{deploy['environment']} #{version}"
        output += " by #{deploy['username']}" if deploy['username']
        output += "\n"
      end

      output
    end

    def stat_line(stat, unit)
      return 'no data' unless any?(stat)

      format('%<count>d %<unit>s, mean %<mean>s, p50 %<p50>s, p95 %<p95>s, p99 %<p99>s, total %<total>s',
             count: stat['count'], unit: unit, mean: ms(stat['mean']), p50: ms(stat['p50']),
             p95: ms(stat['p95']), p99: ms(stat['p99']), total: duration(total_time(stat)))
    end

    # count x mean: the time a route or query costs overall.
    def total_time(stat)
      stat['count'].to_f * stat['mean'].to_f
    end

    def any?(stat)
      stat.is_a?(Hash) && stat['count'].to_i.positive?
    end

    def code_location(item)
      return nil unless item['file']

      location = [item['file'], item['line']].compact.join(':')
      item['function'] ? "#{location} in #{item['function']}" : location
    end

    def list_with_more(items, max)
      shown = items.first(max).join(', ')
      items.length > max ? "#{shown}, +#{items.length - max} more" : shown
    end

    def short_time(time)
      time.to_s.sub('T', ' ').sub(/:00Z\z/, '')
    end

    def at(values, index)
      value = Array(values)[index]
      value.nil? ? '-' : value.to_f.round(1).to_s
    end

    def ms(value)
      "#{value.to_f.round(1)}ms"
    end

    def duration(milliseconds)
      seconds = milliseconds / 1000.0
      seconds >= 60 ? "#{(seconds / 60).round(1)}min" : "#{seconds.round(1)}s"
    end

    def percent(rate)
      "#{(rate.to_f * 100).round(2)}%"
    end

    def truncate(str, length)
      return '' if str.nil?

      str.length > length ? "#{str[0...length]}..." : str
    end
  end
end
