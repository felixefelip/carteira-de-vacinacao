# == Schema Information
#
# Table name: documento_atendimentos
#
#  id             :bigint           not null, primary key
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  atendimento_id :bigint           not null
#  documento_id   :bigint           not null
#
class DocumentoAtendimento < ApplicationRecord
  belongs_to :documento
  belongs_to :atendimento

  validates :atendimento_id, uniqueness: { scope: :documento_id }
end
