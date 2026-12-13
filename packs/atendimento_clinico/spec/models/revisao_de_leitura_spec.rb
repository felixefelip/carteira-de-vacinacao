require 'rails_helper'

describe RevisaoDeLeitura do
  let(:user) { FactoryBot.create(:user) }
  let(:pessoa) { user.pessoa_titular }
  let(:documento) { FactoryBot.create(:documento, pessoa:, tipo: :receita) }
  let(:leitura) { FactoryBot.create(:leitura_de_documento, :aguardando_revisao, documento:) }
  let!(:cardiologia) { FactoryBot.create(:especialidade, nome: 'Cardiologia') }

  describe '.preenchida' do
    it 'sugere cadastros novos, uma consulta nova e os medicamentos lidos', :aggregate_failures do
      revisao = described_class.preenchida(leitura)

      expect(revisao).to have_attributes(
        emitido_em: Date.new(2026, 9, 10), profissional_id: 'novo', profissional_nome: 'Dra. Ana Souza',
        especialidade_id: cardiologia.id.to_s, estabelecimento_id: 'novo', consulta_id: 'novo',
        consulta_motivo: 'Consulta de Cardiologia'
      )
      expect(revisao.itens.first).to have_attributes(
        incluir: true, medicamento_id: 'novo', posologia: '1 comprimido pela manhã',
        inicio_em: Date.new(2026, 9, 10), termino_em: Date.new(2026, 10, 9)
      )
    end

    it 'reaproveita a consulta do mesmo dia e os cadastros existentes', :aggregate_failures do
      profissional = FactoryBot.create(:profissional, user:, nome: 'Ana Souza', registro: 'CRM-SP 12345')
      consulta = FactoryBot.create(:consulta, pessoa:, realizada_em: Time.zone.local(2026, 9, 10, 15))
      medicamento = FactoryBot.create(:medicamento, user:, nome: 'Losartana', apresentacao: '50 mg')

      revisao = described_class.preenchida(leitura)

      expect(revisao.profissional_id).to eq profissional.id.to_s
      expect(revisao.consulta_id).to eq consulta.id.to_s
      expect(revisao.itens.first.medicamento_id).to eq medicamento.id.to_s
    end
  end

  describe '#salvar' do
    it 'cria os cadastros, a consulta e as prescrições da receita', :aggregate_failures do
      revisao = described_class.preenchida(leitura)

      expect(revisao.salvar).to be true

      documento.reload
      expect(documento.profissional).to have_attributes(nome: 'Dra. Ana Souza', registro: 'CRM-SP 12345', user:)
      expect(documento.especialidade).to eq cardiologia
      expect(documento.estabelecimento.nome).to eq 'Clínica Vida'
      expect(documento.consulta).to have_attributes(pessoa:, motivo: 'Consulta de Cardiologia',
                                                    profissional: documento.profissional)
      expect(documento.prescricoes.sole).to have_attributes(
        consulta: documento.consulta, posologia: '1 comprimido pela manhã', termino_em: Date.new(2026, 10, 9),
      )
      expect(documento.prescricoes.sole.medicamento).to have_attributes(nome: 'Losartana', user:)
      expect(leitura.reload).to be_aplicada
    end

    it 'só atualiza o documento quando não é uma receita', :aggregate_failures do
      revisao = described_class.preenchida(leitura)
      revisao.tipo = 'agendamento'

      expect(revisao.salvar).to be true
      expect(documento.reload).to have_attributes(tipo: 'agendamento', consulta: nil)
      expect(Consulta.count).to eq 0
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
end
