module ComReferenciasClinicas
  extend ActiveSupport::Concern

  included do
    belongs_to :pessoa
    belongs_to :especialidade, optional: true
    belongs_to :profissional, optional: true
    belongs_to :estabelecimento, optional: true

    before_validation :usar_especialidade_do_profissional, if: :will_save_change_to_profissional_id?

    validate :especialidade_precisa_ser_do_profissional, if: :referencia_clinica_alterada?
    validate :cadastros_precisam_ser_da_mesma_conta, if: :pessoa
    validate :especialidade_precisa_estar_disponivel, if: :pessoa
  end

  private

  def referencia_clinica_alterada?
    new_record? || will_save_change_to_profissional_id? || will_save_change_to_especialidade_id?
  end

  def especialidade_precisa_ser_do_profissional
    return if profissional.blank? || profissional.especialidade.blank?
    return if especialidade == profissional.especialidade

    errors.add(:especialidade, 'precisa ser a especialidade do profissional')
  end

  def cadastros_precisam_ser_da_mesma_conta
    errors.add(:profissional, 'precisa pertencer à mesma conta') if de_outra_conta?(profissional)
    errors.add(:estabelecimento, 'precisa pertencer à mesma conta') if de_outra_conta?(estabelecimento)
  end

  def especialidade_precisa_estar_disponivel
    return if especialidade.blank? || especialidade.disponivel_para_conta?(pessoa.user_id)

    errors.add(:especialidade, 'precisa ser padrão ou da mesma conta')
  end

  def de_outra_conta?(cadastro)
    cadastro.present? && cadastro.user_id != pessoa.user_id
  end

  def usar_especialidade_do_profissional
    self.especialidade = profissional.especialidade if profissional&.especialidade
  end
end
