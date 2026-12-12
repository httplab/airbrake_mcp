# frozen_string_literal: true

RSpec.describe AirbrakeMcp::Tools::PerformanceTimeline do
  let(:client) { instance_double(AirbrakeMcp::Client, project_id: 123) }
  let(:server_context) { { client: client } }

  describe '.call' do
    it 'requests route stats per hour by default' do
      allow(client).to receive(:performance_stats)
        .with('routes', project_id: 123, since: kind_of(Integer), period: 'hour')
        .and_return(fixture('routes_stats'))

      response = described_class.call(server_context: server_context)

      expect(response.error?).to be false
      expect(response.content.first[:text]).to include('Routes per hour, last 24h')
    end

    it 'falls back to defaults for unknown kind and period' do
      allow(client).to receive(:performance_stats)
        .with('routes', project_id: 123, since: kind_of(Integer), period: 'hour')
        .and_return(fixture('routes_stats'))

      response = described_class.call(kind: 'bogus', period: 'week', server_context: server_context)

      expect(response.error?).to be false
    end

    it 'passes queries and day through' do
      allow(client).to receive(:performance_stats)
        .with('queries', project_id: 123, since: kind_of(Integer), period: 'day')
        .and_return({ 'time' => [] })

      response = described_class.call(kind: 'queries', period: 'day', server_context: server_context)

      expect(response.content.first[:text]).to include('No queries timeline data')
    end
  end
end
