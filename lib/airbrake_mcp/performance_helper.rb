# frozen_string_literal: true

module AirbrakeMcp
  # Shared logic for the performance monitoring tools.
  module PerformanceHelper
    module_function

    DEFAULT_HOURS = 24
    MAX_HOURS = 24 * 30
    PAGE_SIZE = 100
    MAX_PAGES = 10
    SORT_ORDERS = %w[total_time count mean p95 p99].freeze

    # Returns [hours, epoch seconds at the start of the window].
    def window(hours, now: Time.now)
      hours = hours.to_i
      hours = DEFAULT_HOURS unless hours.positive?
      hours = [hours, MAX_HOURS].min
      [hours, now.to_i - (hours * 3600)]
    end

    # The list endpoints have no server-side sorting we can rely on, so fetch
    # every page (bounded) and sort locally. Returns [items, total count].
    def fetch_all(client, kind, project_id:, since:)
      items = []
      total = nil

      (1..MAX_PAGES).each do |page|
        result = client.performance(kind, project_id: project_id, since: since, page: page, limit: PAGE_SIZE)
        batch = result[kind] || []
        total ||= result['count']
        items.concat(batch)
        break if batch.length < PAGE_SIZE || (total && items.length >= total)
      end

      [items, total || items.length]
    end

    def sort_order(order)
      SORT_ORDERS.include?(order) ? order : 'total_time'
    end

    def sort_and_limit(items, order:, limit:, &stat)
      sorted = items.sort_by { |item| -sort_value(stat.call(item) || {}, order) }
      sorted.first(limit.to_i.clamp(1, 200))
    end

    def sort_value(stat, order)
      return PerformanceFormatters.total_time(stat) if order == 'total_time'

      stat[order].to_f
    end

    def filter_environment(items, environment)
      return items if environment.nil? || environment.empty?

      items.select { |item| item['environment'] == environment }
    end
  end
end
