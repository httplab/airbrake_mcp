# frozen_string_literal: true

RSpec.describe AirbrakeMcp::Tools::ListSlowQueries do
  let(:client) { instance_double(AirbrakeMcp::Client, project_id: 123) }
  let(:server_context) { { client: client } }

  before do
    allow(client).to receive(:performance).and_return(fixture('queries'))
  end

  describe '.call' do
    it 'returns formatted queries' do
      response = described_class.call(server_context: server_context)

      expect(response.error?).to be false
      expect(response.content.first[:text]).to include('users_controller.rb:12')
    end

    it 'filters by table' do
      response = described_class.call(table: 'orders', server_context: server_context)

      expect(response.content.first[:text]).to include('No database query data')
    end
  end
end
