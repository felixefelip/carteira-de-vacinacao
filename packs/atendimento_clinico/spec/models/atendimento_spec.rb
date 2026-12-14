require 'rails_helper'

RSpec.describe Atendimento, type: :model do
  describe 'associations' do
    it { should belong_to(:pessoa).required }
    it { should belong_to(:especialidade).optional }
    it { should belong_to(:profissional).optional }
    it { should belong_to(:estabelecimento).optional }
    it { should have_many(:prescricoes).dependent(:destroy) }
    it { should have_many(:documentos).through(:documento_atendimentos) }
  end

  it 'usa a especialidade do profissional selecionado' do
    profissional = FactoryBot.create(:profissional)
    outra_especialidade = FactoryBot.create(:especialidade)
    atendimento = FactoryBot.build(:atendimento, profissional:, especialidade: outra_especialidade)

    atendimento.validate

    expect(atendimento.especialidade).to eq(profissional.especialidade)
  end

  describe 'validations' do
    it { should validate_presence_of(:motivo) }
    it { should validate_presence_of(:inicio_em) }
    it { should validate_numericality_of(:duracao_minutos).only_integer.is_greater_than(0).allow_nil }
    it { should validate_numericality_of(:valor).is_greater_than_or_equal_to(0).allow_nil }

    it 'recusa profissional e estabelecimento de outra conta', :aggregate_failures do
      atendimento = FactoryBot.build(
        :atendimento,
        profissional: FactoryBot.create(:profissional),
        estabelecimento: FactoryBot.create(:estabelecimento),
      )

      expect(atendimento).to be_invalid
      expect(atendimento.errors[:profissional]).to include('precisa pertencer à mesma conta')
      expect(atendimento.errors[:estabelecimento]).to include('precisa pertencer à mesma conta')
    end

    it 'aceita um atendimento apenas planejado' do
      expect(FactoryBot.build(:atendimento, status: :planejado)).to be_valid.and be_planejado
    end

    it 'começa como agendado e aceita ficar sem tipo' do
      expect(described_class.new).to be_agendado.and have_attributes(tipo: nil)
    end

    it 'aceita apenas os tipos conhecidos', :aggregate_failures do
      atendimento = FactoryBot.build(:atendimento, tipo: 'desconhecido')

      expect(atendimento).to be_invalid
      expect(atendimento.errors[:tipo]).to be_present
    end

    it 'aceita apenas as situações conhecidas', :aggregate_failures do
      atendimento = FactoryBot.build(:atendimento, status: 'desconhecido')

      expect(atendimento).to be_invalid
      expect(atendimento.errors[:status]).to be_present
    end
  end

  describe '#pago?' do
    it 'indica pagamento somente quando há uma data registrada', :aggregate_failures do
      expect(FactoryBot.build(:atendimento, pago_em: nil)).not_to be_pago
      expect(FactoryBot.build(:atendimento, pago_em: Date.current)).to be_pago
    end
  end
end
