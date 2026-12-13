# == Schema Information
#
# Table name: consultas
#
#  id                 :bigint           not null, primary key
#  motivo             :string           not null
#  orientacoes        :text
#  realizada_em       :datetime         not null
#  resumo             :text
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  agendamento_id     :bigint
#  especialidade_id   :bigint
#  estabelecimento_id :bigint
#  pessoa_id          :bigint           not null
#  profissional_id    :bigint
#
class Consulta < ApplicationRecord
  include ComReferenciasClinicas

  belongs_to :agendamento, optional: true
  has_many :prescricoes, dependent: :destroy
  has_many :documentos, dependent: :nullify

  validates :motivo, :realizada_em, presence: true
  validates :agendamento_id, uniqueness: true, allow_nil: true
  validate :agendamento_precisa_ser_da_mesma_pessoa

  after_create :marcar_agendamento_como_realizado

  def todos_os_documentos
    documentos.to_a | agendamento&.documentos.to_a
  end

  private

  def agendamento_precisa_ser_da_mesma_pessoa
    return if agendamento.blank? || pessoa.blank? || agendamento.pessoa_id == pessoa_id

    errors.add(:agendamento, 'precisa pertencer à mesma pessoa')
  end

  def marcar_agendamento_como_realizado
    agendamento&.realizado!
  end
end
