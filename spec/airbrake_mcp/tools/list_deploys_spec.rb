# frozen_string_literal: true

RSpec.describe AirbrakeMcp::Tools::ListDeploys do
  let(:client) { instance_double(AirbrakeMcp::Client, project_id: 123) }
  let(:server_context) { { client: client } }

  describe '.call' do
    it 'returns formatted deploys' do
      allow(client).to receive(:deploys).with(project_id: 123, page: 1, limit: 20).and_return(fixture('deploys'))

      response = described_class.call(server_context: server_context)

      expect(response.error?).to be false
      expect(response.content.first[:text]).to include('v2.0 by john')
    end
  end
end
