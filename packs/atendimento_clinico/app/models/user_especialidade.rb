# == Schema Information
#
# Table name: user_especialidades
#
#  id               :bigint           not null, primary key
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  especialidade_id :bigint           not null
#  user_id          :bigint           not null
#
class UserEspecialidade < ApplicationRecord
  belongs_to :user
  belongs_to :especialidade, inverse_of: :user_especialidade

  validates :especialidade_id, uniqueness: true
end
