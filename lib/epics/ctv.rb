class Epics::CTV < Epics::GenericUploadRequest
  def to_xml
    builder = request_factory.create_ctv(document_digest, transaction_key, **options)
    builder.to_xml
  end
end
