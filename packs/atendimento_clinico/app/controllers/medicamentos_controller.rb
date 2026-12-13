class MedicamentosController < ApplicationController
  before_action :set_medicamento, only: %i[edit update]
  before_action :set_atendimento_para_retorno, only: %i[new create]

  def index
    @medicamentos = Medicamento.da_conta(Current.user).order(:nome, :apresentacao)
  end

  def new
    @medicamento = Medicamento.da_conta(Current.user).new
  end

  def edit; end

  def create
    @medicamento = Medicamento.da_conta(Current.user).new(medicamento_params)

    if @medicamento.save
      redirect_to destino_apos_cadastro, notice: t('.success')
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @medicamento.update(medicamento_params)
      redirect_to medicamentos_path, notice: t('.success')
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_medicamento
    @medicamento = Medicamento.da_conta(Current.user).find(params.expect(:id))
  end

  def medicamento_params
    params.expect(medicamento: %i[nome principio_ativo apresentacao])
  end

  def set_atendimento_para_retorno
    return if params[:atendimento_id].blank?

    @atendimento = Atendimento.da_pessoa(Current.pessoa).find(params.expect(:atendimento_id))
  end

  def destino_apos_cadastro
    return medicamentos_path if @atendimento.blank?

    new_atendimento_prescricao_path(@atendimento, documento_id: params[:documento_id].presence)
  end
end
