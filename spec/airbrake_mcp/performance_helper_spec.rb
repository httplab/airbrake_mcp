# frozen_string_literal: true

RSpec.describe AirbrakeMcp::PerformanceHelper do
  describe '.window' do
    let(:now) { Time.at(1_000_000) }

    it 'defaults to 24 hours' do
      expect(described_class.window(nil, now: now)).to eq([24, 1_000_000 - (24 * 3600)])
    end

    it 'caps at 30 days' do
      expect(described_class.window(10_000, now: now).first).to eq(720)
    end
  end

  describe '.fetch_all' do
    let(:client) { instance_double(AirbrakeMcp::Client) }

    it 'follows pages until all items are fetched' do
      page1 = Array.new(100) { |i| { 'id' => i } }
      page2 = [{ 'id' => 100 }]
      allow(client).to receive(:performance)
        .with('routes', project_id: 1, since: 0, page: 1, limit: 100)
        .and_return({ 'routes' => page1, 'count' => 101 })
      allow(client).to receive(:performance)
        .with('routes', project_id: 1, since: 0, page: 2, limit: 100)
        .and_return({ 'routes' => page2, 'count' => 101 })

      items, total = described_class.fetch_all(client, 'routes', project_id: 1, since: 0)

      expect(items.length).to eq(101)
      expect(total).to eq(101)
    end
  end

  describe '.sort_and_limit' do
    let(:items) do
      [{ 'stat' => { 'count' => 10, 'mean' => 50.0, 'p95' => 80.0 } },
       { 'stat' => { 'count' => 200, 'mean' => 10.0, 'p95' => 20.0 } }]
    end

    it 'sorts by total time (count x mean) by default' do
      sorted = described_class.sort_and_limit(items, order: 'total_time', limit: 5) { |i| i['stat'] }

      expect(sorted.first['stat']['count']).to eq(200)
    end

    it 'sorts by a percentile' do
      sorted = described_class.sort_and_limit(items, order: 'p95', limit: 1) { |i| i['stat'] }

      expect(sorted.map { |i| i['stat']['p95'] }).to eq([80.0])
    end
  end

  describe '.sort_order' do
    it 'falls back to total_time for unknown values' do
      expect(described_class.sort_order('bogus')).to eq('total_time')
    end
  end
end
