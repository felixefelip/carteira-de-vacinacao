require 'rails_helper'

RSpec.describe Agendamento, type: :model do
  describe 'associations' do
    it { should belong_to(:pessoa).required }
    it { should belong_to(:especialidade).optional }
    it { should belong_to(:profissional).optional }
    it { should belong_to(:estabelecimento).optional }
    it { should have_one(:consulta).dependent(:nullify) }
    it { should have_many(:documentos).through(:documento_agendamentos) }
  end

  it 'usa a especialidade do profissional selecionado' do
    profissional = FactoryBot.create(:profissional)
    outra_especialidade = FactoryBot.create(:especialidade)
    agendamento = FactoryBot.build(:agendamento, profissional:, especialidade: outra_especialidade)

    agendamento.validate

    expect(agendamento.especialidade).to eq(profissional.especialidade)
  end

  describe 'validations' do
    it { should validate_presence_of(:motivo) }
    it { should validate_presence_of(:inicio_em) }
    it { should validate_numericality_of(:duracao_minutos).only_integer.is_greater_than(0).allow_nil }
    it { should validate_numericality_of(:valor).is_greater_than_or_equal_to(0).allow_nil }

    it 'recusa profissional e estabelecimento de outra conta', :aggregate_failures do
      agendamento = FactoryBot.build(
        :agendamento,
        profissional: FactoryBot.create(:profissional),
        estabelecimento: FactoryBot.create(:estabelecimento),
      )

      expect(agendamento).to be_invalid
      expect(agendamento.errors[:profissional]).to include('precisa pertencer à mesma conta')
      expect(agendamento.errors[:estabelecimento]).to include('precisa pertencer à mesma conta')
    end

    it 'aceita um atendimento apenas planejado' do
      expect(FactoryBot.build(:agendamento, status: :planejado)).to be_valid.and be_planejado
    end

    it 'aceita apenas as situações conhecidas', :aggregate_failures do
      agendamento = FactoryBot.build(:agendamento, status: 'desconhecido')

      expect(agendamento).to be_invalid
      expect(agendamento.errors[:status]).to be_present
    end
  end

  describe '#pago?' do
    it 'indica pagamento somente quando há uma data registrada', :aggregate_failures do
      expect(FactoryBot.build(:agendamento, pago_em: nil)).not_to be_pago
      expect(FactoryBot.build(:agendamento, pago_em: Date.current)).to be_pago
    end
  end
end
