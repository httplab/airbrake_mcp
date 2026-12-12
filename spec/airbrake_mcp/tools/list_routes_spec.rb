# frozen_string_literal: true

RSpec.describe AirbrakeMcp::Tools::ListRoutes do
  let(:client) { instance_double(AirbrakeMcp::Client, project_id: 123) }
  let(:server_context) { { client: client } }

  before do
    allow(client).to receive(:performance).and_return(fixture('routes'))
  end

  describe '.call' do
    it 'returns routes sorted by total time' do
      response = described_class.call(server_context: server_context)
      text = response.content.first[:text]

      expect(response.error?).to be false
      expect(text.index('/orders')).to be < text.index('/users')
    end

    it 'sorts by p95 when asked' do
      text = described_class.call(order: 'p95', server_context: server_context).content.first[:text]

      expect(text.index('/users')).to be < text.index('/orders')
    end

    it 'filters by environment and route text' do
      text = described_class.call(environment: 'production', server_context: server_context).content.first[:text]
      expect(text).to include('/users')
      expect(text).not_to include('/orders')

      text = described_class.call(route: 'orders', server_context: server_context).content.first[:text]
      expect(text).to include('/orders')
      expect(text).not_to include('/users')
    end

    it 'returns API errors as tool errors' do
      allow(client).to receive(:performance).and_raise(AirbrakeMcp::Client::ApiError, 'boom')

      response = described_class.call(server_context: server_context)

      expect(response.error?).to be true
      expect(response.content.first[:text]).to eq('Error: boom')
    end

    context 'when no project_id is configured' do
      let(:client) { instance_double(AirbrakeMcp::Client, project_id: nil) }

      it 'returns error' do
        response = described_class.call(server_context: server_context)

        expect(response.error?).to be true
        expect(response.content.first[:text]).to include('No project_id specified')
      end
    end
  end
end
