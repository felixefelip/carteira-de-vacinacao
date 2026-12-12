module CarregaCadastrosClinicos
  extend ActiveSupport::Concern

  private

  def carregar_cadastros_clinicos
    @especialidades = Especialidade.da_conta(Current.user).order(:nome)
    @profissionais = Profissional.da_conta(Current.user).includes(:especialidade).order(:nome)
    @estabelecimentos = Estabelecimento.da_conta(Current.user).order(:nome)
  end
end
