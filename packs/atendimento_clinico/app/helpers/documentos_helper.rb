module DocumentosHelper
  def rotulo_do_tipo_de_documento(tipo)
    return 'Documento' if tipo.blank?

    t(tipo, scope: 'activerecord.attributes.documento.tipos')
  end

  def opcoes_de_tipo_de_documento
    Documento.tipos.keys.map { |tipo| [rotulo_do_tipo_de_documento(tipo), tipo] }
  end

  def identificacao_do_documento(documento)
    data = documento.emitido_em ? l(documento.emitido_em) : "enviado em #{l documento.created_at.to_date}"

    "#{rotulo_do_tipo_de_documento(documento.tipo)} · #{data}"
  end
end
