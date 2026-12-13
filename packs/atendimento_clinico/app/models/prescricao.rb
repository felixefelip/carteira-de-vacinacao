# == Schema Information
#
# Table name: prescricoes
#
#  id                 :bigint           not null, primary key
#  inicio_em          :date             not null
#  orientacoes        :text
#  posologia          :string
#  termino_em         :date
#  via_administracao  :string
#  atendimento_id     :bigint           not null
#  documento_id       :bigint
#  medicamento_id     :bigint           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
class Prescricao < ApplicationRecord
  belongs_to :atendimento
  belongs_to :medicamento
  belongs_to :documento, optional: true

  validates :inicio_em, presence: true
  validate :termino_nao_pode_anteceder_inicio
  validate :documento_precisa_ser_receita_do_atendimento
  validate :medicamento_precisa_ser_da_mesma_conta

  scope :da_pessoa, ->(pessoa) { joins(:atendimento).where(atendimentos: { pessoa_id: pessoa.id }) }

  def situacao_em(data)
    return :planejada if inicio_em > data
    return :encerrada if termino_em.present? && termino_em < data

    :em_uso
  end

  private

  def termino_nao_pode_anteceder_inicio
    return if inicio_em.blank? || termino_em.blank? || termino_em >= inicio_em

    errors.add(:termino_em, 'não pode ser anterior ao início do tratamento')
  end

  def documento_precisa_ser_receita_do_atendimento
    return if documento.blank?
    return if documento.tipo_receita? && documento.atendimentos.include?(atendimento)

    errors.add(:documento, 'precisa ser uma receita deste atendimento')
  end

  def medicamento_precisa_ser_da_mesma_conta
    return if medicamento.blank? || atendimento.blank?
    return if medicamento.user_id == atendimento.pessoa.user_id

    errors.add(:medicamento, 'precisa pertencer à mesma conta')
  end
end
