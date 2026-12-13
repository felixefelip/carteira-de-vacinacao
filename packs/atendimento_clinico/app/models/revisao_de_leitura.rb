class RevisaoDeLeitura
  include ActiveModel::Model
  include ActiveModel::Attributes

  NOVO = 'novo'.freeze
  DO_DOCUMENTO = 'documento'.freeze

  attribute :tipo, :string
  attribute :emitido_em, :date
  attribute :observacoes, :string
  attribute :profissional_id, :string
  attribute :profissional_nome, :string
  attribute :profissional_registro, :string
  attribute :especialidade_id, :string
  attribute :estabelecimento_id, :string
  attribute :estabelecimento_nome, :string
  attribute :consulta_id, :string
  attribute :consulta_motivo, :string
  attribute :consulta_data, :date
  attribute :agendamento_id, :string

  attr_reader :leitura, :itens, :agendamentos

  validates :tipo, inclusion: { in: Documento.tipos.keys }, allow_blank: true
  validates :profissional_nome, presence: true, if: -> { profissional_id == NOVO }
  validates :estabelecimento_nome, presence: true, if: -> { estabelecimento_id == NOVO }
  validates :consulta_id, presence: true, if: :receita?
  validates :consulta_motivo, :consulta_data, presence: true, if: -> { receita? && consulta_id == NOVO }
  validate :itens_precisam_ser_validos, if: :receita?
  validate :agendamentos_precisam_ser_validos, if: :agendamento?

  def self.preenchida(leitura)
    preenchimento = Preenchimento.new(leitura)
    new(leitura, preenchimento.atributos, itens: preenchimento.itens, agendamentos: preenchimento.agendamentos)
  end

  def self.enviada(leitura, atributos)
    atributos = atributos.to_h.with_indifferent_access
    itens = atributos.delete(:itens_attributes).to_h.values.map { |item| Item.new(item.to_h) }
    agendamentos = atributos.delete(:agendamentos_attributes).to_h.values.map { |item| AgendamentoLido.new(item.to_h) }
    new(leitura, atributos, itens:, agendamentos:)
  end

  def initialize(leitura, atributos = {}, itens: [], agendamentos: [])
    @leitura = leitura
    @itens = itens
    @agendamentos = agendamentos
    super(atributos)
  end

  def documento = leitura.documento
  def extracao = leitura.extracao
  def receita? = tipo == 'receita'
  def receita_possivel? = receita? || extracao.tipo_identificado == 'receita' || itens.any?
  def agendamento? = tipo == 'agendamento'
  def agendamento_possivel? = agendamento? || extracao.tipo_identificado == 'agendamento'

  def itens_attributes=(_atributos); end
  def agendamentos_attributes=(_atributos); end

  def salvar
    return false unless valid?

    ActiveRecord::Base.transaction do
      Aplicacao.new(self).aplicar!
      leitura.update!(status: :aplicada, aplicada_em: Time.current)
    end
    true
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound => e
    errors.add(:base, mensagem_de_erro(e))
    false
  end

  private

  def itens_precisam_ser_validos
    validar_lista(itens, 'Medicamento')
  end

  def agendamentos_precisam_ser_validos
    validar_lista(agendamentos, 'Agendamento')
  end

  def validar_lista(lista, nome)
    lista.each.with_index(1) do |item, numero|
      next if item.valid?

      item.errors.full_messages.each { |mensagem| errors.add(:base, "#{nome} #{numero}: #{mensagem}") }
    end
  end

  def mensagem_de_erro(erro)
    return 'Um dos cadastros escolhidos não está disponível. Revise as opções.' if erro.is_a?(ActiveRecord::RecordNotFound)

    "#{erro.record.model_name.human}: #{erro.record.errors.full_messages.to_sentence}"
  end
end
