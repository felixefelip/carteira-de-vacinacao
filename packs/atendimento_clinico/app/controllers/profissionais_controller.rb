class ProfissionaisController < ApplicationController
  before_action :set_profissional, only: %i[edit update]
  before_action :carregar_especialidades, only: %i[new edit create update]

  def index
    @profissionais = Profissional.da_conta(Current.user).includes(:especialidade).order(:nome)
  end

  def new
    @profissional = Profissional.da_conta(Current.user).new
  end

  def edit; end

  def create
    @profissional = Profissional.da_conta(Current.user).new(profissional_params)

    if @profissional.save
      redirect_to profissionais_path, notice: t('.success')
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @profissional.update(profissional_params)
      redirect_to profissionais_path, notice: t('.success')
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_profissional
    @profissional = Profissional.da_conta(Current.user).find(params.expect(:id))
  end

  def carregar_especialidades
    @especialidades = Especialidade.da_conta(Current.user).order(:nome)
  end

  def profissional_params
    params.expect(profissional: %i[nome registro especialidade_id])
  end
end
