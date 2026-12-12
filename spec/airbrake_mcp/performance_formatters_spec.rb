# frozen_string_literal: true

RSpec.describe AirbrakeMcp::PerformanceFormatters do
  describe '.format_routes' do
    let(:routes) { fixture('routes')['routes'] }

    it 'shows timings per route' do
      output = described_class.format_routes(routes, total: 2, order: 'total_time', hours: 24)

      expect(output).to include('showing 2 of 2')
      expect(output).to include('GET /users/:id(.:format) [production] id:5001')
      expect(output).to include('10 requests, mean 50.0ms, p50 45.0ms, p95 80.0ms, p99 95.0ms, total 0.5s')
    end

    it 'shows 4xx, 5xx and error lines only when present' do
      output = described_class.format_routes(routes, total: 2, order: 'total_time', hours: 24)
      users, orders = output.split("\n\n").drop(1)

      expect(users).not_to include('5xx')
      expect(orders).to include('5xx: 3 requests, mean 120.0ms')
      expect(orders).to include('4xx: 7 requests')
      expect(orders).to include('Errors: 3 notices (1.5% error rate)')
    end

    it 'handles no data' do
      expect(described_class.format_routes([], total: 0, order: 'p95', hours: 6))
        .to eq('No route data in the last 6h')
    end
  end

  describe '.format_queries' do
    it 'shows the query, its location and routes' do
      queries = fixture('queries')['queries']
      output = described_class.format_queries(queries, total: 1, order: 'total_time', hours: 24)

      expect(output).to include('SELECT "users".* FROM "users"')
      expect(output).to include('40 calls, mean 4.0ms')
      expect(output).to include('At: app/controllers/users_controller.rb:12 in show')
      expect(output).to include('Routes: GET /users/:id(.:format)')
    end
  end

  describe '.format_queues' do
    it 'shows job stats and errors' do
      queues = [{ 'queue' => 'mailers', 'environment' => 'production', 'errorCount' => 2,
                  'stat' => { 'count' => 4, 'mean' => 100.0, 'p50' => 90.0, 'p95' => 150.0, 'p99' => 160.0 } }]

      output = described_class.format_queues(queues, hours: 24)

      expect(output).to include('1. mailers [production]')
      expect(output).to include('4 jobs, mean 100.0ms')
      expect(output).to include('Errors: 2')
    end
  end

  describe '.format_timeline' do
    let(:stats) { fixture('routes_stats') }

    it 'lists only buckets and categories that have traffic' do
      output = described_class.format_timeline(stats, kind: 'routes', hours: 3, period: 'hour')

      expect(output).to include('Routes per hour, last 3h')
      expect(output).to match(/success:\n.*\n  2026-01-01 10:00\s+5\s+20\.0\s+32\.0\s+35\.0/)
      expect(output).to include('clientError:')
      expect(output).not_to include('redirection:')
      expect(output).not_to include('serverError:')
      expect(output).to include('Error notices in window: 1')
    end

    it 'reads the single stat series for queries' do
      stats = { 'stat' => { 'count' => [3], 'mean' => [2.0], 'p95' => [4.0], 'p99' => [5.0] },
                'time' => ['2026-01-01T10:00:00Z'] }

      output = described_class.format_timeline(stats, kind: 'queries', hours: 1, period: 'hour')

      expect(output).to include("All:\n")
      expect(output).to match(/2026-01-01 10:00\s+3\s+2\.0\s+4\.0\s+5\.0/)
    end

    it 'handles no data' do
      expect(described_class.format_timeline({ 'time' => [] }, kind: 'routes', hours: 1, period: 'hour'))
        .to eq('No routes timeline data in the last 1h')
    end
  end

  describe '.format_deploys' do
    it 'lists deploys' do
      output = described_class.format_deploys(fixture('deploys'))

      expect(output).to include('Found 1 deploys')
      expect(output).to include('2026-01-01T09:30:00Z production v2.0 by john')
    end

    it 'handles no deploys' do
      expect(described_class.format_deploys({ 'deploys' => [] })).to eq('No deploys found')
    end
  end
end
