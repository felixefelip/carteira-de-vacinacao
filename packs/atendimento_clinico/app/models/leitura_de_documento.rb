# == Schema Information
#
# Table name: leituras_de_documento
#
#  id           :bigint           not null, primary key
#  aplicada_em  :datetime
#  dados        :jsonb
#  erro         :text
#  modelo       :string
#  status       :string           default("pendente"), not null
#  uso          :jsonb
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  documento_id :bigint           not null
#
class LeituraDeDocumento < ApplicationRecord
  self.table_name = 'leituras_de_documento'

  belongs_to :documento

  enum :status, {
    pendente: 'pendente',
    processando: 'processando',
    aguardando_revisao: 'aguardando_revisao',
    aplicada: 'aplicada',
    falhou: 'falhou',
  }, default: :pendente, validate: true

  def em_andamento?
    pendente? || processando?
  end

  def extracao
    @extracao ||= ExtracaoDeDocumento.new(dados || {})
  end

  def falhar!(mensagem)
    update!(status: :falhou, erro: mensagem)
  end
end
