class AtendimentosController < ApplicationController
  include CarregaCadastrosClinicos

  before_action :set_atendimento, only: %i[show edit update destroy]
  before_action :carregar_cadastros_clinicos, only: %i[index new edit create update]

  def index
    @filtros = filtros_params
    @filtros_ativos = @filtros.to_h.values.any?(&:present?)
    @atendimentos = FiltroDeAtendimentos.new(atendimentos_da_pessoa, @filtros).resultado.order(inicio_em: :desc)
  end

  def show
    @prescricoes = @atendimento.prescricoes.includes(:medicamento).order(inicio_em: :desc)
  end

  def new
    @atendimento = atendimentos_da_pessoa.build
    @atendimento.status = params[:status] if Atendimento.statuses.key?(params[:status])
  end

  def edit; end

  def create
    @atendimento = atendimentos_da_pessoa.build(atendimento_params)

    if @atendimento.save
      redirect_to @atendimento, notice: t('.success')
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @atendimento.update(atendimento_params)
      redirect_to @atendimento, notice: t('.success')
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @atendimento.destroy!
    redirect_to atendimentos_path, notice: t('.success'), status: :see_other
  end

  private

  def set_atendimento
    @atendimento = atendimentos_da_pessoa.find(params.expect(:id))
  end

  def atendimentos_da_pessoa
    Atendimento.includes(:documentos, :especialidade, :profissional, :estabelecimento).da_pessoa(Current.pessoa)
  end

  def atendimento_params
    params.expect(
      atendimento: %i[
        tipo status motivo inicio_em duracao_minutos especialidade_id profissional_id estabelecimento_id
        observacoes resumo orientacoes valor pago_em
      ],
    )
  end

  def filtros_params
    params.fetch(:filtro, ActionController::Parameters.new).permit(*FiltroDeAtendimentos::CAMPOS)
  end
end
