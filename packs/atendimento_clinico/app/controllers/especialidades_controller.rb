class EspecialidadesController < ApplicationController
  before_action :set_especialidade, only: %i[edit update]

  def index
    @especialidades = Especialidade.da_conta(Current.user).order(:padrao, :nome)
  end

  def new
    @especialidade = Especialidade.nova_para_conta(Current.user)
  end

  def edit; end

  def create
    @especialidade = Especialidade.nova_para_conta(Current.user, especialidade_params)

    if @especialidade.save
      redirect_to especialidades_path, notice: t('.success')
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @especialidade.update(especialidade_params)
      redirect_to especialidades_path, notice: t('.success')
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_especialidade
    @especialidade = Especialidade.personalizadas_da_conta(Current.user).find(params.expect(:id))
  end

  def especialidade_params
    params.expect(especialidade: [:nome])
  end
end
