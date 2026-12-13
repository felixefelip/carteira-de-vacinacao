require 'rails_helper'

describe RevisaoDeLeitura do
  let(:user) { FactoryBot.create(:user) }
  let(:pessoa) { user.pessoa_titular }
  let(:documento) { FactoryBot.create(:documento, pessoa:, tipo: :receita) }
  let(:leitura) { FactoryBot.create(:leitura_de_documento, :aguardando_revisao, documento:) }
  let!(:cardiologia) { FactoryBot.create(:especialidade, nome: 'Cardiologia') }

  describe '.preenchida' do
    it 'sugere cadastros novos, um atendimento novo e os medicamentos lidos', :aggregate_failures do
      revisao = described_class.preenchida(leitura)

      expect(revisao).to have_attributes(
        emitido_em: Date.new(2026, 9, 10), profissional_id: 'novo', profissional_nome: 'Dra. Ana Souza',
        especialidade_id: cardiologia.id.to_s, estabelecimento_id: 'novo', atendimento_id: 'novo',
        atendimento_motivo: 'Consulta de Cardiologia'
      )
      expect(revisao.itens.first).to have_attributes(
        incluir: true, medicamento_id: 'novo', posologia: '1 comprimido pela manhã',
        inicio_em: Date.new(2026, 9, 10), termino_em: Date.new(2026, 10, 9)
      )
    end

    it 'reaproveita o atendimento do mesmo dia e os cadastros existentes', :aggregate_failures do
      profissional = FactoryBot.create(:profissional, user:, nome: 'Ana Souza', registro: 'CRM-SP 12345')
      FactoryBot.create(:atendimento, pessoa:, status: :cancelado, inicio_em: Time.zone.local(2026, 9, 10, 8))
      atendimento = FactoryBot.create(:atendimento, pessoa:, inicio_em: Time.zone.local(2026, 9, 10, 15))
      medicamento = FactoryBot.create(:medicamento, user:, nome: 'Losartana', apresentacao: '50 mg')

      revisao = described_class.preenchida(leitura)

      expect(revisao.profissional_id).to eq profissional.id.to_s
      expect(revisao.atendimento_id).to eq atendimento.id.to_s
      expect(revisao.itens.first.medicamento_id).to eq medicamento.id.to_s
    end
  end

  describe '#salvar' do
    it 'cria os cadastros, o atendimento realizado e as prescrições da receita', :aggregate_failures do
      revisao = described_class.preenchida(leitura)

      expect(revisao.salvar).to be true

      documento.reload
      expect(documento.profissional).to have_attributes(nome: 'Dra. Ana Souza', registro: 'CRM-SP 12345', user:)
      expect(documento.especialidade).to eq cardiologia
      expect(documento.estabelecimento.nome).to eq 'Clínica Vida'
      expect(documento.atendimentos.sole).to have_attributes(
        pessoa:, motivo: 'Consulta de Cardiologia', status: 'realizado', tipo: 'consulta',
        profissional: documento.profissional
      )
      expect(documento.prescricoes.sole).to have_attributes(
        atendimento: documento.atendimentos.sole, posologia: '1 comprimido pela manhã',
        termino_em: Date.new(2026, 10, 9)
      )
      expect(documento.prescricoes.sole.medicamento).to have_attributes(nome: 'Losartana', user:)
      expect(leitura.reload).to be_aplicada
    end

    it 'marca como realizado o atendimento agendado escolhido para a receita', :aggregate_failures do
      atendimento = FactoryBot.create(:atendimento, pessoa:, inicio_em: Time.zone.local(2026, 9, 10, 15))

      expect(described_class.preenchida(leitura).salvar).to be true
      expect(atendimento.reload).to be_realizado
      expect(documento.reload.atendimentos).to eq [atendimento]
      expect(documento.prescricoes.sole.atendimento).to eq atendimento
      expect(Atendimento.count).to eq 1
    end

    it 'só atualiza o documento quando não é uma receita', :aggregate_failures do
      revisao = described_class.preenchida(leitura)
      revisao.tipo = 'agendamento'

      expect(revisao.salvar).to be true
      expect(documento.reload).to have_attributes(tipo: 'agendamento')
      expect(documento.atendimentos).to be_empty
      expect(Atendimento.count).to eq 0
      expect(Prescricao.count).to eq 0
    end

    it 'não salva nada quando um medicamento está incompleto', :aggregate_failures do
      revisao = described_class.preenchida(leitura)
      revisao.itens.first.inicio_em = nil

      expect(revisao.salvar).to be false
      expect(revisao.errors.full_messages).to include('Medicamento 1: Início do tratamento não pode ficar em branco')
      expect(Profissional.count).to eq 0
      expect(leitura.reload).to be_aguardando_revisao
    end

    it 'recusa cadastros de outra conta' do
      revisao = described_class.preenchida(leitura)
      revisao.estabelecimento_id = FactoryBot.create(:estabelecimento).id.to_s

      expect(revisao.salvar).to be false
    end
  end

  context 'with um documento que marca dois agendamentos' do
    let(:documento) { FactoryBot.create(:documento, pessoa:, tipo: :agendamento) }
    let(:leitura) do
      dados = FactoryBot.attributes_for(:leitura_de_documento, :aguardando_revisao)[:dados]
      agendamentos = [
        { motivo: 'Consulta de Cardiologia', tipo: 'consulta', data: '2026-09-10', horario: '14:30',
          profissional_nome: 'Ana Souza', especialidade: 'Cardiologia', estabelecimento: nil },
        { motivo: 'Ecocardiograma', tipo: 'exame', data: '2026-09-17', horario: '8:00',
          profissional_nome: 'Dr. Paulo Lima', especialidade: nil, estabelecimento: 'Hospital Central' },
      ]
      FactoryBot.create(
        :leitura_de_documento, :aguardando_revisao,
        documento:, dados: dados.merge(tipo_identificado: 'agendamento', medicamentos: [], agendamentos:)
      )
    end

    it 'sugere um atendimento agendado para cada um lido', :aggregate_failures do
      primeiro, segundo = described_class.preenchida(leitura).agendamentos

      expect(primeiro).to have_attributes(
        vinculado_id: 'novo', data: Date.new(2026, 9, 10), horario: '14:30', status: 'agendado', tipo: 'consulta',
        profissional_id: 'documento', estabelecimento_id: 'documento', especialidade_id: cardiologia.id.to_s
      )
      expect(segundo).to have_attributes(
        motivo: 'Ecocardiograma', tipo: 'exame', horario: '08:00', profissional_id: nil,
        profissional_lido: 'Dr. Paulo Lima', estabelecimento_lido: 'Hospital Central'
      )
    end

    it 'cria os dois atendimentos agendados e vincula ao documento', :aggregate_failures do
      expect(described_class.preenchida(leitura).salvar).to be true

      primeiro, segundo = documento.reload.atendimentos.order(:inicio_em)
      expect(primeiro).to have_attributes(
        pessoa:, status: 'agendado', tipo: 'consulta', motivo: 'Consulta de Cardiologia',
        inicio_em: Time.zone.local(2026, 9, 10, 14, 30), profissional: documento.profissional,
        estabelecimento: documento.estabelecimento, especialidade: cardiologia
      )
      expect(segundo).to have_attributes(
        motivo: 'Ecocardiograma', tipo: 'exame', inicio_em: Time.zone.local(2026, 9, 17, 8), profissional: nil,
        estabelecimento: nil
      )
    end

    it 'vincula o atendimento que já existe no dia e cria só o outro', :aggregate_failures do
      existente = FactoryBot.create(:atendimento, pessoa:, inicio_em: Time.zone.local(2026, 9, 10, 9))
      revisao = described_class.preenchida(leitura)

      expect(revisao.agendamentos.map(&:vinculado_id)).to eq [existente.id.to_s, 'novo']
      expect(revisao.salvar).to be true
      expect(documento.reload.atendimentos).to include(existente)
      expect(Atendimento.count).to eq 2
    end

    it 'usa o tipo identificado pela IA quando o documento foi enviado sem tipo', :aggregate_failures do
      documento.update!(tipo: nil)
      revisao = described_class.preenchida(leitura)

      expect(revisao.tipo).to eq 'agendamento'
      expect(revisao.salvar).to be true
      expect(documento.reload.atendimentos.count).to eq 2
    end

    it 'deixa de fora o agendamento desmarcado' do
      revisao = described_class.preenchida(leitura)
      revisao.agendamentos.last.incluir = false
      revisao.salvar

      expect(documento.reload.atendimentos.map(&:motivo)).to eq ['Consulta de Cardiologia']
    end
  end
end
