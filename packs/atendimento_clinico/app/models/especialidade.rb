# == Schema Information
#
# Table name: especialidades
#
#  id         :bigint           not null, primary key
#  nome       :string           not null
#  padrao     :boolean          default(FALSE), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Especialidade < ApplicationRecord
  has_one :user_especialidade, dependent: :destroy, inverse_of: :especialidade
  has_many :profissionais, dependent: :restrict_with_exception
  has_many :agendamentos, dependent: :restrict_with_exception
  has_many :consultas, dependent: :restrict_with_exception
  has_many :documentos, dependent: :restrict_with_exception

  normalizes :nome, with: ->(nome) { nome.squish }

  validates :nome, presence: true
  validates :user_especialidade, presence: true, unless: :padrao?
  validates :user_especialidade, absence: true, if: :padrao?
  validate :nome_precisa_ser_unico_na_conta, if: -> { nome.present? }

  scope :padrao, -> { where(padrao: true) }
  scope :personalizadas_da_conta, lambda { |user|
    where(padrao: false, id: UserEspecialidade.where(user:).select(:especialidade_id))
  }
  scope :da_conta, ->(user) { padrao.or(personalizadas_da_conta(user)) }

  def self.nova_para_conta(user, atributos = {})
    new(atributos).tap { |especialidade| especialidade.build_user_especialidade(user:) }
  end

  def disponivel_para_conta?(user_id)
    padrao? || user_especialidade&.user_id == user_id
  end

  private

  def nome_precisa_ser_unico_na_conta
    disponiveis = padrao? ? self.class.padrao : self.class.da_conta(user_especialidade&.user)
    return unless disponiveis.where.not(id:).exists?(['LOWER(nome) = LOWER(?)', nome])

    errors.add(:nome, :taken)
  end
end
