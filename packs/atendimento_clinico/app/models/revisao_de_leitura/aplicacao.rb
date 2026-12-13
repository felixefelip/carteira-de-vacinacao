class RevisaoDeLeitura
  class Aplicacao
    def initialize(revisao)
      @revisao = revisao
      @documento = revisao.documento
      @user = documento.pessoa.user
    end

    def aplicar!
      cadastros = resolver_cadastros
      consulta = revisao.receita? ? resolver_consulta(cadastros) : documento.consulta

      documento.update!(**campos_do_documento, consulta:, agendamentos: agendamentos_com(cadastros), **cadastros)
      registrar_prescricoes(consulta) if revisao.receita?
    end

    private

    attr_reader :revisao, :documento, :user

    def agendamentos_com(cadastros)
      return documento.agendamentos.to_a unless revisao.agendamento?

      AplicacaoDeAgendamentos.new(revisao, cadastros).agendamentos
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

    def resolver_consulta(cadastros)
      return Consulta.where(pessoa: documento.pessoa).find(revisao.consulta_id) unless revisao.consulta_id == NOVO

      Consulta.create!(
        pessoa: documento.pessoa, motivo: revisao.consulta_motivo, realizada_em: data_da_consulta,
        agendamento: agendamento_livre, **cadastros
      )
    end

    def data_da_consulta
      revisao.consulta_data.in_time_zone
    end

    def agendamento_livre
      return if revisao.agendamento_id.blank?

      Agendamento.where(pessoa: documento.pessoa).where.missing(:consulta).find(revisao.agendamento_id)
    end

    def registrar_prescricoes(consulta)
      revisao.itens.select(&:incluir).each do |item|
        Prescricao.create!(
          consulta:, documento:, medicamento: resolver_medicamento(item),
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
