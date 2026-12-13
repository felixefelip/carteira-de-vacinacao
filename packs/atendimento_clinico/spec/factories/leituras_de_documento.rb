FactoryBot.define do
  factory :leitura_de_documento do
    documento
    status { :pendente }

    trait :aguardando_revisao do
      status { :aguardando_revisao }
      dados do
        {
          tipo_identificado: 'receita', paciente_nome: 'Maria', data: '2026-09-10',
          profissional: { nome: 'Dra. Ana Souza', registro: 'CRM-SP 12345', especialidade: 'Cardiologia' },
          estabelecimento: 'Clínica Vida', observacoes: nil, campos_incertos: [],
          medicamentos: [
            {
              nome: 'Losartana', principio_ativo: 'Losartana potássica', apresentacao: '50 mg',
              posologia: '1 comprimido pela manhã', via_administracao: 'Oral', duracao_em_dias: 30,
              uso_continuo: false, orientacoes: nil
            },
          ]
        }
      end
    end
  end
end
