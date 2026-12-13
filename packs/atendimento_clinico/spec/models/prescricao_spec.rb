require 'rails_helper'

RSpec.describe Prescricao, type: :model do
  describe 'associations' do
    it { should belong_to(:atendimento).required }
    it { should belong_to(:medicamento).required }
    it { should belong_to(:documento).optional }
  end

  describe 'validations' do
    it { should validate_presence_of(:inicio_em) }

    it 'aceita prescrição sem posologia' do
      expect(FactoryBot.build(:prescricao, posologia: nil)).to be_valid
    end

    it 'não permite término anterior ao início', :aggregate_failures do
      prescricao = FactoryBot.build(
        :prescricao,
        inicio_em: Date.new(2026, 9, 10),
        termino_em: Date.new(2026, 9, 9),
      )

      expect(prescricao).to be_invalid
      expect(prescricao.errors[:termino_em]).to include('não pode ser anterior ao início do tratamento')
    end
  end

  describe 'vínculos', :aggregate_failures do
    let(:receita) { FactoryBot.create(:documento, :com_atendimento) }

    it 'aceita várias prescrições na receita do atendimento' do
      FactoryBot.create_list(:prescricao, 2, atendimento: receita.atendimentos.first, documento: receita)

      expect(receita.prescricoes.count).to eq(2)
    end

    it 'recusa uma receita de outro atendimento' do
      prescricao = FactoryBot.build(:prescricao, documento: receita)

      expect(prescricao).to be_invalid
      expect(prescricao.errors[:documento]).to include('precisa ser uma receita deste atendimento')
    end

    it 'recusa um documento que não é receita' do
      exame = FactoryBot.create(:documento, :com_atendimento, tipo: :exame)

      expect(FactoryBot.build(:prescricao, atendimento: exame.atendimentos.first, documento: exame)).to be_invalid
    end

    it 'recusa um medicamento de outra conta' do
      prescricao = FactoryBot.build(:prescricao, medicamento: FactoryBot.create(:medicamento))

      expect(prescricao).to be_invalid
      expect(prescricao.errors[:medicamento]).to include('precisa pertencer à mesma conta')
    end
  end

  describe '.da_pessoa' do
    it 'retorna apenas prescrições dos atendimentos da pessoa' do
      pessoa = FactoryBot.create(:pessoa)
      prescricao = FactoryBot.create(:prescricao, atendimento: FactoryBot.create(:atendimento, pessoa:))
      FactoryBot.create(:prescricao)

      expect(described_class.da_pessoa(pessoa)).to contain_exactly(prescricao)
    end
  end

  describe '#situacao_em' do
    it 'é planejada quando ainda não começou' do
      prescricao = FactoryBot.build(:prescricao, inicio_em: Date.new(2026, 9, 18))

      expect(prescricao.situacao_em(Date.new(2026, 9, 17))).to eq(:planejada)
    end

    it 'está em uso enquanto não terminou' do
      prescricao = FactoryBot.build(:prescricao, inicio_em: Date.new(2026, 9, 1), termino_em: nil)

      expect(prescricao.situacao_em(Date.new(2026, 9, 17))).to eq(:em_uso)
    end

    it 'é encerrada depois da data de término' do
      prescricao = FactoryBot.build(
        :prescricao,
        inicio_em: Date.new(2026, 9, 1),
        termino_em: Date.new(2026, 9, 16),
      )

      expect(prescricao.situacao_em(Date.new(2026, 9, 17))).to eq(:encerrada)
    end
  end
end
