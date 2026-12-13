# == Schema Information
#
# Table name: documento_agendamentos
#
#  id             :bigint           not null, primary key
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  agendamento_id :bigint           not null
#  documento_id   :bigint           not null
#
class DocumentoAgendamento < ApplicationRecord
  belongs_to :documento
  belongs_to :agendamento

  validates :agendamento_id, uniqueness: { scope: :documento_id }
end
