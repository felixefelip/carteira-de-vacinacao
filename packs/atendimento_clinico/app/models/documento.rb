# == Schema Information
#
# Table name: documentos
#
#  id                 :bigint           not null, primary key
#  emitido_em         :date
#  observacoes        :text
#  tipo               :string
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  especialidade_id   :bigint
#  estabelecimento_id :bigint
#  pessoa_id          :bigint           not null
#  profissional_id    :bigint
#
class Documento < ApplicationRecord
  include ComReferenciasClinicas

  has_many :paginas, -> { order(:posicao, :id) }, class_name: 'Documento::Pagina',
                                                  inverse_of: :documento, dependent: :destroy
  has_many :prescricoes, dependent: :nullify
  has_many :documento_atendimentos, dependent: :delete_all
  has_many :atendimentos, through: :documento_atendimentos
  has_many :leituras, class_name: 'LeituraDeDocumento', dependent: :destroy

  accepts_nested_attributes_for :paginas, allow_destroy: true

  enum :tipo, {
    receita: 'receita',
    agendamento: 'agendamento',
    prescricao_de_exame: 'prescricao_de_exame',
    exame: 'exame',
    encaminhamento: 'encaminhamento',
    outros: 'outros',
  }, prefix: true, validate: { allow_nil: true }

  validate :precisa_ter_paginas
  validate :atendimentos_precisam_ser_da_mesma_pessoa
  validate :vinculo_com_prescricoes_nao_pode_mudar, on: :update

  scope :recentes, -> { order(arel_table[:emitido_em].desc.nulls_last, created_at: :desc) }

  def arquivos=(arquivos)
    ultima_posicao = paginas.map { |pagina| pagina.posicao.to_i }.max.to_i

    arquivos.compact_blank.each.with_index(ultima_posicao + 1) do |arquivo, posicao|
      paginas.build(arquivo:, posicao:)
    end
  end

  def leitura_atual
    leituras.max_by(&:created_at)
  end

  private

  def precisa_ter_paginas
    return if paginas.reject(&:marked_for_destruction?).any?

    errors.add(:base, 'Envie pelo menos um arquivo')
  end

  def atendimentos_precisam_ser_da_mesma_pessoa
    return if atendimentos.all? { |atendimento| atendimento.pessoa_id == pessoa_id }

    errors.add(:atendimentos, 'precisam pertencer à mesma pessoa')
  end

  def vinculo_com_prescricoes_nao_pode_mudar
    return if prescricoes.none?

    if will_save_change_to_tipo?
      errors.add(:base, 'Não é possível mudar o tipo de uma receita com prescrições')
    elsif (prescricoes.map(&:atendimento_id) - atendimentos.map(&:id)).any?
      errors.add(:base, 'Não é possível desvincular o atendimento das prescrições desta receita')
    end
  end
end
