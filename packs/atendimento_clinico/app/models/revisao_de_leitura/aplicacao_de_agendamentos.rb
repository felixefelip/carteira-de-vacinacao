class RevisaoDeLeitura
  class AplicacaoDeAgendamentos
    def initialize(revisao, cadastros)
      @revisao = revisao
      @cadastros = cadastros
      @documento = revisao.documento
      @user = documento.pessoa.user
    end

    def agendamentos
      documento.agendamentos.to_a | revisao.agendamentos.select(&:incluir).map { |lido| resolver(lido) }
    end

    private

    attr_reader :revisao, :cadastros, :documento, :user

    def resolver(lido)
      return Agendamento.where(pessoa: documento.pessoa).find(lido.vinculado_id) unless lido.vinculado_id == NOVO

      Agendamento.create!(
        pessoa: documento.pessoa, motivo: lido.motivo, inicio_em: lido.inicio_em, status: lido.status,
        **cadastros_de(lido)
      )
    end

    def cadastros_de(lido)
      {
        profissional: cadastro(Profissional, lido.profissional_id, :profissional),
        especialidade: cadastro(Especialidade, lido.especialidade_id, :especialidade),
        estabelecimento: cadastro(Estabelecimento, lido.estabelecimento_id, :estabelecimento),
      }
    end

    def cadastro(modelo, id, chave)
      return cadastros[chave] if id == DO_DOCUMENTO
      return if id.blank?

      modelo.da_conta(user).find(id)
    end
  end
end
