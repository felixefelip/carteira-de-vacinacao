# == Schema Information
#
# Table name: agendamentos
#
#  id                 :bigint           not null, primary key
#  duracao_minutos    :integer
#  inicio_em          :datetime         not null
#  motivo             :string           not null
#  observacoes        :text
#  pago_em            :date
#  status             :string           default("agendado"), not null
#  valor              :decimal(10, 2)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  especialidade_id   :bigint
#  estabelecimento_id :bigint
#  pessoa_id          :bigint           not null
#  profissional_id    :bigint
#
class Agendamento < ApplicationRecord
  include ComReferenciasClinicas

  has_one :consulta, dependent: :nullify
  has_many :documento_agendamentos, dependent: :delete_all
  has_many :documentos, through: :documento_agendamentos

  enum :status, {
    planejado: 'planejado',
    agendado: 'agendado',
    realizado: 'realizado',
    cancelado: 'cancelado',
  }, default: :agendado, validate: true

  validates :motivo, :inicio_em, presence: true
  validates :duracao_minutos, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :valor, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  def pago?
    pago_em.present?
  end
end
