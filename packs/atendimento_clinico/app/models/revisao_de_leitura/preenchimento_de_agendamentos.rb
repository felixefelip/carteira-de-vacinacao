class RevisaoDeLeitura
  class PreenchimentoDeAgendamentos
    def initialize(documento:, extracao:, correspondencia:, padrao:)
      @documento = documento
      @extracao = extracao
      @correspondencia = correspondencia
      @padrao = padrao
      @usados = documento.atendimentos.map(&:id)
    end

    def agendamentos
      lidos = extracao.agendamentos.presence || [{ 'data' => padrao[:data]&.iso8601, 'motivo' => padrao[:motivo] }]
      lidos.map { |lido| agendamento_para(lido) }
    end

    private

    attr_reader :documento, :extracao, :correspondencia, :padrao, :usados

    def agendamento_para(lido)
      data = ExtracaoDeDocumento.data(lido['data']) || padrao[:data]
      horario = ExtracaoDeDocumento.horario(lido['horario'])
      AgendamentoLido.new(
        vinculado_id: existente(data, horario)&.id&.to_s || NOVO, data:, horario:,
        motivo: lido['motivo'].presence || padrao[:motivo], **campos_lidos(lido), **cadastros_de(lido)
      )
    end

    def campos_lidos(lido)
      {
        tipo: lido['tipo'].presence_in(Atendimento.tipos.keys),
        profissional_lido: lido['profissional_nome'], estabelecimento_lido: lido['estabelecimento']
      }
    end

    def cadastros_de(lido)
      profissional_id = cadastro_id(lido['profissional_nome'], extracao.profissional['nome']) do |nome|
        correspondencia.profissional(nome:, registro: nil)
      end
      {
        profissional_id:,
        estabelecimento_id: cadastro_id(lido['estabelecimento'], extracao.estabelecimento) do |nome|
          correspondencia.estabelecimento(nome)
        end,
        especialidade_id: especialidade_id(lido['especialidade'], profissional_id),
      }
    end

    def cadastro_id(nome_lido, nome_do_documento)
      if nome_lido.blank? || mesmo_nome?(nome_lido, nome_do_documento)
        DO_DOCUMENTO
      else
        yield(nome_lido)&.id&.to_s
      end
    end

    def especialidade_id(nome, profissional_id)
      encontrada = correspondencia.especialidade(nome)
      return encontrada.id.to_s if encontrada

      padrao[:especialidade_id] if profissional_id == DO_DOCUMENTO
    end

    def mesmo_nome?(nome, outro)
      CorrespondenciaDeCadastros.normalizar(nome) == CorrespondenciaDeCadastros.normalizar(outro)
    end

    def existente(data, horario)
      return if data.blank?

      candidatos = candidatos_do_dia(data)
      escolhido = candidatos.detect { |item| item.inicio_em.strftime('%H:%M') == horario } || candidatos.first
      usados << escolhido.id if escolhido
      escolhido
    end

    def candidatos_do_dia(data)
      Atendimento.da_pessoa(documento.pessoa).ativos.where(inicio_em: data.all_day)
        .where.not(id: usados).order(:inicio_em).to_a
    end
  end
end
