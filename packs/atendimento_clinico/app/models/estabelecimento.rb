# == Schema Information
#
# Table name: estabelecimentos
#
#  id         :bigint           not null, primary key
#  nome       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint           not null
#
class Estabelecimento < ApplicationRecord
  belongs_to :user
  has_many :agendamentos, dependent: :restrict_with_exception
  has_many :consultas, dependent: :restrict_with_exception
  has_many :documentos, dependent: :restrict_with_exception

  validates :nome, presence: true, uniqueness: { scope: :user_id }

  scope :da_conta, ->(user) { where(user:) }
end
