# == Schema Information
#
# Table name: atendimentos
#
#  id                 :bigint           not null, primary key
#  duracao_minutos    :integer
#  inicio_em          :datetime         not null
#  motivo             :string           not null
#  observacoes        :text
#  orientacoes        :text
#  pago_em            :date
#  resumo             :text
#  status             :string           default("agendado"), not null
#  tipo               :string
#  valor              :decimal(10, 2)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  especialidade_id   :bigint
#  estabelecimento_id :bigint
#  pessoa_id          :bigint           not null
#  profissional_id    :bigint
#
class Atendimento < ApplicationRecord
  include ComReferenciasClinicas

  has_many :prescricoes, dependent: :destroy
  has_many :documento_atendimentos, dependent: :delete_all
  has_many :documentos, through: :documento_atendimentos

  enum :status, {
    planejado: 'planejado',
    agendado: 'agendado',
    realizado: 'realizado',
    cancelado: 'cancelado',
  }, default: :agendado, validate: true

  enum :tipo, {
    consulta: 'consulta',
    exame: 'exame',
    procedimento: 'procedimento',
    retorno: 'retorno',
  }, prefix: true, validate: { allow_nil: true }

  validates :motivo, :inicio_em, presence: true
  validates :duracao_minutos, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :valor, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  scope :da_pessoa, ->(pessoa) { where(pessoa_id: pessoa.id) }
  scope :ativos, -> { where.not(status: :cancelado) }

  def pago?
    pago_em.present?
  end

  def identificacao
    "#{motivo} · #{I18n.l(inicio_em, format: :short)}"
  end
end
