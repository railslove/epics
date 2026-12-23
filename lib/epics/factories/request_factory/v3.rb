class Epics::Factories::RequestFactory::V3 < Epics::Factories::RequestFactory::Base
  def initialize(client)
    @digest_resolver = Epics::Services::DigestResolver::V3.new
    @user_signature_handle = Epics::Handlers::UserSignatureHandler::V3.new(client)
    @crypt_service = Epics::Services::CryptService.new
    super
  end

  def create_btd(options = {})
    auth_signature_handler = Epics::Handlers::AuthSignatureHandler.new(@client.keyring)
    request_builder.add_container_secured do |xml_builder|
      xml_builder.add_header do |header_builder|
        header_builder.add_static do |static_builder|
          static_builder.add_host_id @client.host_id
          static_builder.add_random_nonce
          static_builder.add_timestamp Time.now.utc
          static_builder.add_partner_id @client.partner_id
          static_builder.add_user_id @client.user_id
          static_builder.add_product @client.product_name, @client.locale
          static_builder.add_order_details do |order_details_builder|
            add_order_type(order_details_builder, 'BTD')
            order_details_builder.add_btd_order_params **options
          end
          static_builder.add_bank_pubbey_digests(
            @client.keyring.bank_authentication.version,
            @digest_resolver.sign_digest(@client.keyring.bank_authentication),
            @client.keyring.bank_encryption.version,
            @digest_resolver.sign_digest(@client.keyring.bank_encryption)
          )
          static_builder.add_security_medium Epics::Builders::StaticBuilder::SECURITY_MEDIUM_0000
        end
        header_builder.add_mutable do |mutable_builder|
          mutable_builder.add_transaction_phase Epics::Builders::MutableBuilder::PHASE_INITIALIZATION
        end
      end
      xml_builder.add_body
      auth_signature_handler.handle(xml_builder)
    end
  end

  def create_btu(transaction_key, digest, num_segments, options = {})
    signature_data = @user_signature_handle.handle(digest).to_xml
    auth_signature_handler = Epics::Handlers::AuthSignatureHandler.new(@client.keyring)
    request_builder.add_container_secured do |xml_builder|
      xml_builder.add_header do |header_builder|
        header_builder.add_static do |static_builder|
          static_builder.add_host_id @client.host_id
          static_builder.add_random_nonce
          static_builder.add_timestamp Time.now.utc
          static_builder.add_partner_id @client.partner_id
          static_builder.add_user_id @client.user_id
          static_builder.add_product @client.product_name, @client.locale
          static_builder.add_order_details do |order_details_builder|
            add_order_type(order_details_builder, 'BTU')
            order_details_builder.add_btu_order_params **options
          end
          static_builder.add_bank_pubbey_digests(
            @client.keyring.bank_authentication.version,
            @digest_resolver.sign_digest(@client.keyring.bank_authentication),
            @client.keyring.bank_encryption.version,
            @digest_resolver.sign_digest(@client.keyring.bank_encryption)
          )
          static_builder.add_security_medium Epics::Builders::StaticBuilder::SECURITY_MEDIUM_0000
          static_builder.add_num_segments num_segments
        end
        header_builder.add_mutable do |mutable_builder|
          mutable_builder.add_transaction_phase Epics::Builders::MutableBuilder::PHASE_INITIALIZATION
        end
      end
      xml_builder.add_body do |body_builder|
        body_builder.add_data_transfer do |data_transfer_builder|
          data_transfer_builder.add_data_encryption_info do |data_encryption_info_builder|
            data_encryption_info_builder.add_encryption_pubkey_digest @client.keyring
            data_encryption_info_builder.add_transaction_key transaction_key, @client.keyring
          end
          data_transfer_builder.add_signature_data signature_data, transaction_key
          data_transfer_builder.add_data_digest @client.keyring.user_signature.version, digest
          data_transfer_builder.add_additional_order_info
        end
      end
      auth_signature_handler.handle(xml_builder)
    end
  end

  # Client#C52 unzips the response, so the request has to ask for a ZIP container.
  def create_c52(start_date, end_date, scope: nil, msg_name_version: nil, container_type: 'ZIP')
    create_btd(
      service_name: 'STM',
      msg_name: 'camt.052',
      scope: scope,
      msg_name_version: msg_name_version,
      container_type: container_type,
      start_date: start_date,
      end_date: end_date
    )
  end

  def create_c53(start_date, end_date, scope: nil, msg_name_version: nil, container_type: 'ZIP')
    create_btd(
      service_name: 'EOP',
      msg_name: 'camt.053',
      container_type: container_type,
      scope: scope,
      msg_name_version: msg_name_version,
      start_date: start_date,
      end_date: end_date
    )
  end

  def create_c54(start_date, end_date, scope: nil, msg_name_version: nil, container_type: 'ZIP')
    create_btd(
      service_name: 'STM',
      msg_name: 'camt.054',
      scope: scope,
      msg_name_version: msg_name_version,
      container_type: container_type,
      start_date: start_date,
      end_date: end_date
    )
  end

  def create_vpz(start_date, end_date, scope: 'DE', container_type: 'ZIP')
    create_btd(
      service_name: 'REP',
      scope: scope,
      service_option: 'VOP',
      msg_name: 'pain.002',
      container_type: container_type,
      start_date: start_date,
      end_date: end_date
    )
  end

  def create_sta(start_date, end_date)
    create_btd(service_name: 'EOP', msg_name: 'mt940', start_date: start_date, end_date: end_date)
  end

  def create_vmk(start_date, end_date)
    create_btd(service_name: 'STM', msg_name: 'mt942', start_date: start_date, end_date: end_date)
  end
  def create_z52(start_date, end_date, scope: nil, service_option: nil,
                 msg_name_version: nil, container_type: 'ZIP')
    create_btd(
      service_name: 'STM',
      msg_name: 'camt.052',
      scope: scope,
      service_option: service_option,
      msg_name_version: msg_name_version,
      container_type: container_type,
      start_date: start_date,
      end_date: end_date
    )
  end
  def create_z53(start_date, end_date, scope: nil, service_option: nil,
                 msg_name_version: nil, container_type: 'ZIP')
    create_btd(
      service_name: 'EOP',
      msg_name: 'camt.053',
      scope: scope,
      service_option: service_option,
      msg_name_version: msg_name_version,
      container_type: container_type,
      start_date: start_date,
      end_date: end_date
    )
  end
  def create_z54(start_date, end_date, scope: nil, service_option: nil,
                 msg_name_version: nil, container_type: 'ZIP')
    create_btd(
      service_name: 'REP',
      msg_name: 'camt.054',
      scope: scope,
      service_option: service_option,
      msg_name_version: msg_name_version,
      container_type: container_type,
      start_date: start_date,
      end_date: end_date
    )
  end
  def create_xek(start_date, end_date, scope: nil, service_option: nil,
                 msg_name_version: nil, container_type: 'ZIP')
    create_btd(
      service_name: 'EOP',
      msg_name: 'pdf',
      scope: scope,
      service_option: service_option,
      msg_name_version: msg_name_version,
      container_type: container_type,
      start_date: start_date,
      end_date: end_date
    )
  end
  def create_z01(start_date, end_date, scope: nil, service_option: nil,
                 msg_name_version: nil, container_type: 'ZIP')
    create_btd(
      service_name: 'PSR',
      msg_name: 'pain.002',
      scope: scope,
      service_option: service_option,
      msg_name_version: msg_name_version,
      container_type: container_type,
      start_date: start_date,
      end_date: end_date
    )
  end

  def create_bka(start_date, end_date)
    create_btd(service_name: 'EOP', scope: 'DE', msg_name: 'camt.053', container_type: 'ZIP', start_date: start_date, end_date: end_date)
  end

  def create_c5n(start_date, end_date)
    create_btd(service_name: 'STM', scope: 'DE', service_option: 'SCI', msg_name: 'camt.054', container_type: 'ZIP', start_date: start_date, end_date: end_date)
  end

  def create_cdz(start_date, end_date)
    create_btd(service_name: 'REP', scope: 'DE', service_option: 'SDD', msg_name: 'pain.002', container_type: 'ZIP', start_date: start_date, end_date: end_date)
  end

  def create_crz(start_date, end_date)
    create_btd(service_name: 'REP', scope: 'DE', service_option: 'SCT', msg_name: 'pain.002', container_type: 'ZIP', start_date: start_date, end_date: end_date)
  end

  def create_azv(digest, transaction_key, **overrides)
    create_btu(transaction_key, digest, 1, **{ service_name: 'XCT', scope: 'DE', msg_name: 'dtazv', filename: 'azv.dtazv.xxx.xml' }.merge(overrides))
  end

  def create_b2b(digest, transaction_key, **overrides)
    create_btu(transaction_key, digest, 1, **{ service_name: 'SDD', scope: 'BIL', service_option: 'B2B', msg_name: 'pain.008', filename: 'b2b.pain.008.xxx.xml' }.merge(overrides))
  end

  def create_ccs(digest, transaction_key, **overrides)
    create_btu(transaction_key, digest, 1, **{ service_name: 'SCT', scope: 'DE', msg_name: 'pain.001', filename: 'ccs.pain.001.xxx.xml' }.merge(overrides))
  end

  def create_cds(digest, transaction_key, **overrides)
    create_btu(transaction_key, digest, 1, **{ service_name: 'SDD', scope: 'BIL', msg_name: 'pain.008', filename: 'cds.pain.008.xxx.xml' }.merge(overrides))
  end

  def create_c2s(digest, transaction_key, **overrides)
    create_btu(transaction_key, digest, 1, **{ service_name: 'SDD', scope: 'BIL', msg_name: 'pain.008', filename: 'c2s.pain.008.xxx.xml' }.merge(overrides))
  end

  def create_ful(*, **)
    raise Epics::VersionSupportError.new(3.0, 'below')
  end

  def create_fdl(*, **)
    raise Epics::VersionSupportError.new(3.0, 'below')
  end

  def create_cd1(*, **)
    raise Epics::VersionSupportError.new(3.0, 'below')
  end

  def create_wss(*, **)
    raise Epics::VersionSupportError.new(3.0, 'below')
  end

  def create_xds(*, **)
    raise Epics::VersionSupportError.new(3.0, 'below')
  end

  def create_xct(*, **)
    raise Epics::VersionSupportError.new(3.0, 'below')
  end
  def create_zsr(start_date, end_date, scope: 'BIL', service_option: nil,
                 msg_name_version: nil, container_type: 'ZIP')
    create_btd(
      service_name: 'PSR',
      msg_name: 'pain.002',
      scope: scope,
      service_option: service_option,
      msg_name_version: msg_name_version,
      container_type: container_type,
      start_date: start_date,
      end_date: end_date
    )
  end

  def create_cct(digest, transaction_key, **overrides)
    create_btu(transaction_key, digest, 1, **{ service_name: 'SCT', scope: 'DE', msg_name: 'pain.001', filename: 'cct.pain.001.xxx.xml' }.merge(overrides))
  end

  def create_cdd(digest, transaction_key, **overrides)
    create_btu(transaction_key, digest, 1, **{ service_name: 'SDD', scope: 'DE', msg_name: 'pain.008', service_option: 'COR', filename: 'cdd.pain.008.xxx.xml' }.merge(overrides))
  end

  def create_cdb(digest, transaction_key, **overrides)
    create_btu(transaction_key, digest, 1, **{ service_name: 'SDD', msg_name: 'pain.008', service_option: 'B2B', filename: 'cdb.pain.008.xxx.xml' }.merge(overrides))
  end

  def create_cip(digest, transaction_key, **overrides)
    create_btu(transaction_key, digest, 1, **{ service_name: 'SCI', msg_name: 'pain.001', filename: 'cip.pain.001.xxx.xml' }.merge(overrides))
  end

  # EBICS 3.0 has no CTV or CIV: Verification of Payee is the service option VOI of SCT and
  # SCI. The caller's options still apply, e.g. scope: or request_eds:.
  def create_ctv(digest, transaction_key, **overrides)
    create_cct(digest, transaction_key, **{ service_option: 'VOI' }.merge(overrides))
  end

  def create_civ(digest, transaction_key, **overrides)
    create_cip(digest, transaction_key, **{ service_option: 'VOI' }.merge(overrides))
  end

  def create_xe2(digest, transaction_key, **overrides)
    create_btu(transaction_key, digest, 1, **{ service_name: 'MCT', msg_name: 'pain.001', filename: 'xe2.pain.001.xxx.xml' }.merge(overrides))
  end

  def create_xe3(digest, transaction_key, **overrides)
    create_btu(transaction_key, digest, 1, **{ service_name: 'SDD', msg_name: 'pain.008', filename: 'xe3.pain.008.xxx.xml' }.merge(overrides))
  end

  def create_yct(digest, transaction_key, **overrides)
    create_btu(transaction_key, digest, 1, **{ service_name: 'MCT', scope: 'BIL', msg_name: 'pain.001', filename: 'yct.pain.001.xxx.xml' }.merge(overrides))
  end

  protected

  def xml_builder
    Epics::Builders::XmlBuilder::V3.new
  end

  def add_order_type(order_details_builder, order_type, with_es = false)
    order_details_builder.add_admin_order_type order_type
  end

  def add_signature_order_type(order_details_builder, order_type)
    order_details_builder.add_admin_order_type order_type
  end
end
