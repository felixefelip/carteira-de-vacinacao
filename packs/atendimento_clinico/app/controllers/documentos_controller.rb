class DocumentosController < ApplicationController
  include CarregaCadastrosClinicos

  before_action :set_documento, only: %i[show edit update destroy]
  before_action :carregar_cadastros_clinicos, only: %i[index new edit create update]
  before_action :carregar_atendimentos, only: %i[new edit create update]

  def index
    @filtros = filtros_params
    @filtros_ativos = @filtros.to_h.values.any?(&:present?)
    @documentos = FiltroDeDocumentos.new(
      documentos_da_pessoa.includes(:paginas, :consulta, :agendamentos), @filtros
    ).resultado.recentes
  end

  def show
    @prescricoes = @documento.prescricoes.includes(:medicamento, :consulta).order(inicio_em: :desc)
  end

  def new
    @documento = documentos_da_pessoa.build(tipo: Documento.tipos[params[:tipo]])
    vincular_consulta if params[:consulta_id].present?
    vincular_agendamento if params[:agendamento_id].present?
  end

  def edit; end

  def create
    @documento = documentos_da_pessoa.build(documento_params)

    if @documento.save
      redirect_to @documento, notice: t('.success')
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @documento.update(documento_params)
      redirect_to @documento, notice: t('.success')
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @documento.destroy!
    redirect_to documentos_path, notice: t('.success')
  end

  private

  def set_documento
    @documento = documentos_da_pessoa.find(params.expect(:id))
  end

  def documentos_da_pessoa
    Documento.includes(:especialidade, :profissional, :estabelecimento).where(pessoa_id: Current.pessoa.id)
  end

  def carregar_atendimentos
    @consultas = Consulta.where(pessoa_id: Current.pessoa.id).order(realizada_em: :desc)
    @agendamentos = Agendamento.where(pessoa_id: Current.pessoa.id).order(inicio_em: :desc)
  end

  def vincular_consulta
    consulta = @consultas.find(params.expect(:consulta_id))
    @documento.assign_attributes(
      consulta:, emitido_em: consulta.realizada_em.to_date, **cadastros_do_atendimento(consulta),
    )
  end

  def vincular_agendamento
    agendamento = @agendamentos.find(params.expect(:agendamento_id))
    @documento.assign_attributes(agendamentos: [agendamento], **cadastros_do_atendimento(agendamento))
  end

  def cadastros_do_atendimento(atendimento)
    {
      profissional: atendimento.profissional,
      especialidade: atendimento.especialidade,
      estabelecimento: atendimento.estabelecimento,
    }
  end

  def documento_params
    params.expect(
      documento: [
        :tipo, :emitido_em, :consulta_id, :profissional_id, :especialidade_id,
        :estabelecimento_id, :observacoes,
        { arquivos: [], agendamento_ids: [], paginas_attributes: [%i[id posicao _destroy]] }
      ],
    )
  end

  def filtros_params
    params.fetch(:filtro, ActionController::Parameters.new).permit(*FiltroDeDocumentos::CAMPOS)
  end
end
