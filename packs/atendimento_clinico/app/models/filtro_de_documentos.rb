class FiltroDeDocumentos
  CAMPOS = %w[tipo profissional_id especialidade_id].freeze

  def initialize(relacao, filtros)
    @relacao = relacao
    @filtros = filtros
  end

  def resultado
    CAMPOS.reduce(relacao) do |filtrada, campo|
      filtros[campo].present? ? filtrada.where(campo => filtros[campo]) : filtrada
    end
  end

  private

  attr_reader :relacao, :filtros
end
