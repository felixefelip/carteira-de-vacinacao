class DocumentosController < ApplicationController
  include CarregaCadastrosClinicos

  before_action :set_documento, only: %i[show edit update destroy]
  before_action :carregar_cadastros_clinicos, only: %i[index new edit create update]
  before_action :carregar_atendimentos, only: %i[new edit create update]

  def index
    @filtros = filtros_params
    @filtros_ativos = @filtros.to_h.values.any?(&:present?)
    @documentos = FiltroDeDocumentos.new(
      documentos_da_pessoa.includes(:paginas, :atendimentos), @filtros
    ).resultado.recentes
  end

  def show
    @prescricoes = @documento.prescricoes.includes(:medicamento, :atendimento).order(inicio_em: :desc)
  end

  def new
    @documento = documentos_da_pessoa.build(tipo: Documento.tipos[params[:tipo]])
    vincular_atendimento if params[:atendimento_id].present?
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
    @atendimentos = Atendimento.da_pessoa(Current.pessoa).order(inicio_em: :desc)
  end

  def vincular_atendimento
    atendimento = @atendimentos.find(params.expect(:atendimento_id))
    @documento.assign_attributes(
      atendimentos: [atendimento],
      emitido_em: (atendimento.inicio_em.to_date if atendimento.realizado?),
      profissional: atendimento.profissional,
      especialidade: atendimento.especialidade,
      estabelecimento: atendimento.estabelecimento,
    )
  end

  def documento_params
    params.expect(
      documento: [
        :tipo, :emitido_em, :profissional_id, :especialidade_id,
        :estabelecimento_id, :observacoes,
        { arquivos: [], atendimento_ids: [], paginas_attributes: [%i[id posicao _destroy]] }
      ],
    )
  end

  def filtros_params
    params.fetch(:filtro, ActionController::Parameters.new).permit(*FiltroDeDocumentos::CAMPOS)
  end
end
