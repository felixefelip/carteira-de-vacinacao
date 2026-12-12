class ExtracaoDeDocumento
  def initialize(dados)
    @dados = dados.to_h.deep_stringify_keys
  end

  def tipo_identificado = dados['tipo_identificado']
  def paciente_nome = dados['paciente_nome']
  def estabelecimento = dados['estabelecimento']
  def observacoes = dados['observacoes']
  def campos_incertos = Array(dados['campos_incertos'])
  def profissional = dados['profissional'].to_h
  def medicamentos = Array(dados['medicamentos']).map(&:to_h)

  def data
    Date.iso8601(dados['data'].to_s)
  rescue Date::Error
    nil
  end

  private

  attr_reader :dados
end
