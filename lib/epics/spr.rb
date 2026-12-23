class Epics::SPR < Epics::GenericRequest
  def to_xml
    request_factory.create_spr.to_xml
  end
end
