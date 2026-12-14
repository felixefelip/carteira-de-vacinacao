class RevisaoDeLeitura
  class Aplicacao
    def initialize(revisao)
      @revisao = revisao
      @documento = revisao.documento
      @user = documento.pessoa.user
    end

    def aplicar!
      cadastros = resolver_cadastros
      atendimento = resolver_atendimento(cadastros) if revisao.receita?

      documento.update!(**campos_do_documento, atendimentos: atendimentos_com(cadastros, atendimento), **cadastros)
      registrar_prescricoes(atendimento) if revisao.receita?
    end

    private

    attr_reader :revisao, :documento, :user

    def atendimentos_com(cadastros, atendimento_da_receita)
      atendimentos = documento.atendimentos.to_a | [atendimento_da_receita].compact
      return atendimentos unless revisao.agendamento?

      atendimentos | AplicacaoDeAgendamentos.new(revisao, cadastros).atendimentos
    end

    def campos_do_documento
      revisao.attributes.slice('emitido_em', 'observacoes').symbolize_keys.merge(tipo: revisao.tipo.presence)
    end

    def resolver_cadastros
      profissional = resolver_profissional
      {
        profissional:,
        especialidade: resolver_especialidade || profissional&.especialidade,
        estabelecimento: resolver_estabelecimento,
      }
    end

    def resolver_profissional
      case revisao.profissional_id
      when nil, '' then nil
      when NOVO
        Profissional.create!(user:, nome: revisao.profissional_nome, registro: revisao.profissional_registro.presence,
                             especialidade: resolver_especialidade)
      else completar_registro(Profissional.da_conta(user).find(revisao.profissional_id))
      end
    end

    def completar_registro(profissional)
      if profissional.registro.blank? && revisao.profissional_registro.present?
        profissional.update!(registro: revisao.profissional_registro)
      end
      profissional
    end

    def resolver_especialidade
      return if revisao.especialidade_id.blank?

      @resolver_especialidade ||= Especialidade.da_conta(user).find(revisao.especialidade_id)
    end

    def resolver_estabelecimento
      case revisao.estabelecimento_id
      when nil, '' then nil
      when NOVO then Estabelecimento.find_or_create_by!(user:, nome: revisao.estabelecimento_nome.squish)
      else Estabelecimento.da_conta(user).find(revisao.estabelecimento_id)
      end
    end

    def resolver_atendimento(cadastros)
      return marcar_como_realizado(revisao.atendimento_id) unless revisao.atendimento_id == NOVO

      Atendimento.create!(
        pessoa: documento.pessoa, tipo: :consulta, status: :realizado, motivo: revisao.atendimento_motivo,
        inicio_em: revisao.atendimento_data.in_time_zone, **cadastros
      )
    end

    def marcar_como_realizado(id)
      atendimento = Atendimento.da_pessoa(documento.pessoa).find(id)
      atendimento.realizado! unless atendimento.realizado?
      atendimento
    end

    def registrar_prescricoes(atendimento)
      revisao.itens.select(&:incluir).each do |item|
        Prescricao.create!(
          atendimento:, documento:, medicamento: resolver_medicamento(item),
          **item.attributes.slice(*%w[posologia via_administracao inicio_em termino_em orientacoes]).symbolize_keys
        )
      end
    end

    def resolver_medicamento(item)
      return Medicamento.da_conta(user).find(item.medicamento_id) unless item.medicamento_id == NOVO

      Medicamento.create!(
        user:, nome: item.medicamento_nome, principio_ativo: item.principio_ativo.presence,
        apresentacao: item.apresentacao.presence
      )
    end
  end
end
