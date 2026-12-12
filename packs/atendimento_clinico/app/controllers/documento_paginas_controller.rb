class DocumentoPaginasController < ApplicationController
  def show
    arquivo = documento.paginas.find(params.expect(:id)).arquivo

    send_data arquivo.download, filename: arquivo.filename.to_s, type: arquivo.content_type, disposition: :inline
  end

  private

  def documento
    Documento.where(pessoa_id: Current.pessoa.id).find(params.expect(:documento_id))
  end
end
