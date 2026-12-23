RSpec.describe Epics::SPR do
  let(:key_file) { File.open(File.join(File.dirname(__FILE__), '..', 'fixtures', 'SIZBN001.key')) }
  let(:client) do
    Epics::Client.new(key_file, 'secret', 'https://194.180.18.30/ebicsweb/ebicsweb', 'SIZBN001', 'EBIX', 'EBICS',
                      version:)
  end
  let(:xml) { Nokogiri::XML(subject.to_xml) }

  # The transaction key is random; fixing it lets the spec decrypt SignatureData.
  let(:transaction_key) { Base64.strict_decode64('NoG3dD6eHqtYTYrJn6TIzA==') }
  before { allow_any_instance_of(OpenSSL::Cipher::AES).to receive(:random_key).and_return(transaction_key) }

  subject { described_class.new(client) }

  # SignatureData is the deflated UserSignatureData, encrypted with the request's transaction key.
  def signature_value(signature_namespace)
    encrypted = Base64.strict_decode64(xml.at_xpath('//e:body/e:DataTransfer/e:SignatureData', ns).text)
    user_signature_data = Zlib::Inflate.inflate(Epics::Services::CryptService.new.decrypt_by_key(transaction_key, encrypted))
    Nokogiri::XML(user_signature_data).at_xpath('//s:SignatureValue', 's' => signature_namespace).text
  end

  shared_examples 'a signature-only SPR' do |signature_namespace|
    it 'sends no order data' do
      expect(xml.at_xpath('//e:header/e:static/e:NumSegments', ns).text).to eq('0')
      expect(xml.at_xpath('//e:header/e:mutable/e:TransactionPhase', ns).text).to eq('Initialisation')
      expect(xml.at_xpath('//e:body/e:DataTransfer/e:OrderData', ns)).to be_nil
      expect(xml.at_xpath('//e:header/e:static/e:OrderDetails/e:StandardOrderParams', ns)).not_to be_nil
    end

    it 'signs a dummy order of one space' do
      expect(client.keyring.user_signature.key.verify(signature_value(signature_namespace), Digest::SHA256.digest(' ')))
        .to eq(true)
    end
  end

  describe 'H005' do
    let(:version) { Epics::Keyring::VERSION_30 }
    let(:ns) { { 'e' => 'urn:org:ebics:H005' } }

    include_examples '#to_xml', versions: [Epics::Keyring::VERSION_30]
    include_examples 'a valid ebicsRequest H005 header', admin_order_type: 'SPR'
    include_examples 'a signature-only SPR', 'http://www.ebics.org/S002'

    it 'carries the DataDigest of the dummy order' do
      data_digest = xml.at_xpath('//e:body/e:DataTransfer/e:DataDigest', ns)
      expect(Base64.strict_decode64(data_digest.text)).to eq(Digest::SHA256.digest(' '))
      expect(data_digest['SignatureVersion']).to eq('A006')
    end
  end

  describe 'H004' do
    let(:version) { Epics::Keyring::VERSION_25 }
    let(:ns) { { 'e' => 'urn:org:ebics:H004' } }

    include_examples '#to_xml', versions: [Epics::Keyring::VERSION_25]
    include_examples 'a signature-only SPR', 'http://www.ebics.org/S001'

    it 'is order type SPR with order attribute UZHNN (electronic signature only)' do
      expect(xml.at_xpath('//e:OrderDetails/e:OrderType', ns).text).to eq('SPR')
      expect(xml.at_xpath('//e:OrderDetails/e:OrderAttribute', ns).text).to eq('UZHNN')
    end

    it 'carries no DataDigest' do
      expect(xml.at_xpath('//e:body/e:DataTransfer/e:DataDigest', ns)).to be_nil
    end
  end

  describe 'Client#SPR' do
    let(:version) { Epics::Keyring::VERSION_25 }

    it 'sends the initialisation once and answers the bank references' do
      expect(client).to receive(:post).once
        .with(anything, anything, phase: 'Initialisation', order_type: 'SPR')
        .and_return(double(body: double(transaction_id: 'TX1', order_id: 'N00S')))
      expect(client.SPR).to eq(%w[TX1 N00S])
    end
  end
end
