class RevisaoDeLeitura
  class Preenchimento
    def initialize(leitura)
      @leitura = leitura
      @extracao = leitura.extracao
      @documento = leitura.documento
      @correspondencia = CorrespondenciaDeCadastros.new(documento.pessoa.user)
    end

    def atributos
      {
        tipo: documento.tipo || extracao.tipo_identificado,
        emitido_em: data_lida,
        observacoes: documento.observacoes.presence || extracao.observacoes,
        **atributos_do_profissional, **atributos_do_estabelecimento, **atributos_da_consulta
      }
    end

    def itens
      extracao.medicamentos.map { |medicamento| item_para(medicamento) }
    end

    def agendamentos
      return [] unless documento.tipo_agendamento? || extracao.tipo_identificado == 'agendamento'

      padrao = {
        data: data_lida, motivo: motivo_da_consulta, especialidade_id: atributos_do_profissional[:especialidade_id]
      }
      PreenchimentoDeAgendamentos.new(documento:, extracao:, correspondencia:, padrao:).agendamentos
    end

    private

    attr_reader :leitura, :extracao, :documento, :correspondencia

    def atributos_do_profissional
      lido = extracao.profissional
      profissional = correspondencia.profissional(nome: lido['nome'], registro: lido['registro'])
      especialidade = correspondencia.especialidade(lido['especialidade']) || profissional&.especialidade

      {
        profissional_id: id_ou_novo(profissional, lido['nome']),
        profissional_nome: lido['nome'], profissional_registro: lido['registro'],
        especialidade_id: especialidade&.id&.to_s
      }
    end

    def id_ou_novo(registro, nome_lido)
      return registro.id.to_s if registro

      NOVO if nome_lido.present?
    end

    def atributos_do_estabelecimento
      nome = extracao.estabelecimento
      estabelecimento = correspondencia.estabelecimento(nome)

      { estabelecimento_id: id_ou_novo(estabelecimento, nome), estabelecimento_nome: nome }
    end

    def atributos_da_consulta
      return {} unless receita?

      {
        consulta_id: consulta_sugerida&.id&.to_s || NOVO,
        consulta_motivo: motivo_da_consulta, consulta_data: data_lida,
        agendamento_id: agendamentos_do_dia.first&.id&.to_s
      }
    end

    def receita?
      documento.tipo_receita? || extracao.tipo_identificado == 'receita'
    end

    def consulta_sugerida
      documento.consulta || consultas_do_dia.first
    end

    def data_lida
      extracao.data || documento.emitido_em
    end

    def motivo_da_consulta
      especialidade = extracao.profissional['especialidade']
      especialidade.present? ? "Consulta de #{especialidade}" : 'Consulta'
    end

    def consultas_do_dia
      return Consulta.none if data_lida.blank?

      Consulta.where(pessoa: documento.pessoa, realizada_em: data_lida.all_day).order(:realizada_em)
    end

    def agendamentos_do_dia
      return Agendamento.none if data_lida.blank?

      Agendamento.where(pessoa: documento.pessoa, inicio_em: data_lida.all_day).where.missing(:consulta)
        .where.not(status: :cancelado).order(:inicio_em)
    end

    def item_para(lido)
      medicamento = correspondencia.medicamento(nome: lido['nome'], apresentacao: lido['apresentacao'])
      inicio = data_lida || Date.current
      Item.new(
        **lido.slice(*%w[principio_ativo apresentacao posologia via_administracao orientacoes]).symbolize_keys,
        incluir: documento.prescricoes.none?, medicamento_id: medicamento&.id&.to_s || NOVO,
        medicamento_nome: lido['nome'], inicio_em: inicio, termino_em: termino(inicio, lido)
      )
    end

    def termino(inicio, lido)
      dias = lido['duracao_em_dias'].to_i
      inicio + (dias - 1) if dias.positive? && !lido['uso_continuo']
    end
  end
end
