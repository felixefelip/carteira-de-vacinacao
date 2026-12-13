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
  def agendamentos = Array(dados['agendamentos']).map(&:to_h)

  def self.data(valor)
    Date.iso8601(valor.to_s)
  rescue Date::Error
    nil
  end

  def self.horario(valor)
    valor.to_s[/\A([01]?\d|2[0-3]):[0-5]\d/]&.rjust(5, '0')
  end

  def data = self.class.data(dados['data'])

  private

  attr_reader :dados
end
