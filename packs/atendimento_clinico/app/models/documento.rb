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
#  consulta_id        :bigint
#  especialidade_id   :bigint
#  estabelecimento_id :bigint
#  pessoa_id          :bigint           not null
#  profissional_id    :bigint
#
class Documento < ApplicationRecord
  include ComReferenciasClinicas

  belongs_to :consulta, optional: true
  has_many :paginas, -> { order(:posicao, :id) }, class_name: 'Documento::Pagina',
                                                  inverse_of: :documento, dependent: :destroy
  has_many :prescricoes, dependent: :nullify
  has_many :documento_agendamentos, dependent: :delete_all
  has_many :agendamentos, through: :documento_agendamentos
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
    errors.add(:consulta, 'precisa pertencer à mesma pessoa') if consulta && consulta.pessoa_id != pessoa_id
    return if agendamentos.all? { |agendamento| agendamento.pessoa_id == pessoa_id }

    errors.add(:agendamentos, 'precisam pertencer à mesma pessoa')
  end

  def vinculo_com_prescricoes_nao_pode_mudar
    return unless will_save_change_to_tipo? || will_save_change_to_consulta_id?
    return if prescricoes.none?

    errors.add(:base, 'Não é possível mudar o tipo ou a consulta de uma receita com prescrições')
  end
end
