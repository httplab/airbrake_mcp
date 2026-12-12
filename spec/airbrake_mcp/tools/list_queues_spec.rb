# frozen_string_literal: true

RSpec.describe AirbrakeMcp::Tools::ListQueues do
  let(:client) { instance_double(AirbrakeMcp::Client, project_id: 123) }
  let(:server_context) { { client: client } }

  describe '.call' do
    it 'reports when there is no queue data' do
      allow(client).to receive(:performance).and_return({ 'queues' => [], 'count' => 0 })

      response = described_class.call(hours: 12, server_context: server_context)

      expect(response.error?).to be false
      expect(response.content.first[:text]).to eq('No queue data in the last 12h')
    end
  end
end
