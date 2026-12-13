class LeiturasDeDocumentoController < ApplicationController
  include CarregaCadastrosClinicos

  before_action :set_documento
  before_action :set_leitura, only: %i[show update]
  before_action :carregar_cadastros_clinicos, :carregar_opcoes_da_revisao, only: %i[show update]

  def show
    return redirect_to @documento if @leitura.aplicada?

    @revisao = RevisaoDeLeitura.preenchida(@leitura) if @leitura.aguardando_revisao?
  end

  def create
    return redirect_to @documento, alert: t('.sem_autorizacao') unless autorizar_leitura

    leitura = @documento.leitura_atual
    unless leitura&.em_andamento?
      leitura = @documento.leituras.create!
      LerDocumentoJob.perform_later(leitura)
    end
    redirect_to documento_leitura_path(@documento)
  end

  def update
    return redirect_to documento_leitura_path(@documento) unless @leitura.aguardando_revisao?

    @revisao = RevisaoDeLeitura.enviada(@leitura, revisao_params)
    if @revisao.salvar
      redirect_to @documento, notice: t('.success')
    else
      render :show, status: :unprocessable_content
    end
  end

  private

  def set_documento
    @documento = Documento.includes(:paginas).where(pessoa_id: Current.pessoa.id).find(params.expect(:documento_id))
  end

  def set_leitura
    @leitura = @documento.leitura_atual || raise(ActiveRecord::RecordNotFound)
  end

  def autorizar_leitura
    return true if Current.user.leitura_por_ia_autorizada_em.present?
    return false unless params[:autorizo_leitura_por_ia] == '1'

    Current.user.update!(leitura_por_ia_autorizada_em: Time.current)
  end

  def carregar_opcoes_da_revisao
    @medicamentos = Medicamento.da_conta(Current.user).order(:nome)
    @consultas = Consulta.where(pessoa_id: Current.pessoa.id).order(realizada_em: :desc)
    @agendamentos_da_pessoa = Agendamento.where(pessoa_id: Current.pessoa.id).where.not(status: :cancelado)
      .order(inicio_em: :desc)
    @agendamentos_livres = @agendamentos_da_pessoa.where.missing(:consulta)
  end

  def revisao_params
    params.expect(
      revisao_de_leitura: [
        *RevisaoDeLeitura.attribute_names,
        {
          itens_attributes: [RevisaoDeLeitura::Item.attribute_names],
          agendamentos_attributes: [RevisaoDeLeitura::AgendamentoLido.attribute_names],
        },
      ],
    )
  end
end
