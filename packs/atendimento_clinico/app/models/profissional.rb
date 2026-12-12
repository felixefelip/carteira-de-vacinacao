# == Schema Information
#
# Table name: profissionais
#
#  id                :bigint           not null, primary key
#  nome              :string           not null
#  registro          :string
#  especialidade_id  :bigint
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  user_id           :bigint           not null
#
class Profissional < ApplicationRecord
  belongs_to :user
  belongs_to :especialidade, optional: true
  has_many :agendamentos, dependent: :restrict_with_exception
  has_many :consultas, dependent: :restrict_with_exception
  has_many :documentos, dependent: :restrict_with_exception

  validates :nome, presence: true, uniqueness: { scope: %i[user_id especialidade_id] }
  validate :especialidade_precisa_estar_disponivel

  scope :da_conta, ->(user) { where(user:) }

  def identificacao
    [nome, especialidade&.nome].compact_blank.join(' · ')
  end

  private

  def especialidade_precisa_estar_disponivel
    return if especialidade.blank? || especialidade.disponivel_para_conta?(user_id)

    errors.add(:especialidade, 'precisa ser padrão ou da mesma conta')
  end
end
