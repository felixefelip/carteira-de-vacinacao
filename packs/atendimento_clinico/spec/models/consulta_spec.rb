require 'rails_helper'

RSpec.describe Consulta, type: :model do
  describe 'associations' do
    it { should belong_to(:pessoa).required }
    it { should belong_to(:agendamento).optional }
    it { should belong_to(:especialidade).optional }
    it { should belong_to(:profissional).optional }
    it { should belong_to(:estabelecimento).optional }
    it { should have_many(:prescricoes).dependent(:destroy) }
    it { should have_many(:documentos).dependent(:nullify) }
  end

  it 'usa a especialidade do profissional selecionado' do
    profissional = FactoryBot.create(:profissional)
    outra_especialidade = FactoryBot.create(:especialidade)
    consulta = FactoryBot.build(:consulta, profissional:, especialidade: outra_especialidade)

    consulta.validate

    expect(consulta.especialidade).to eq(profissional.especialidade)
  end

  describe 'validations' do
    it { should validate_presence_of(:motivo) }
    it { should validate_presence_of(:realizada_em) }

    it 'recusa profissional e estabelecimento de outra conta', :aggregate_failures do
      consulta = FactoryBot.build(
        :consulta,
        profissional: FactoryBot.create(:profissional),
        estabelecimento: FactoryBot.create(:estabelecimento),
      )

      expect(consulta).to be_invalid
      expect(consulta.errors[:profissional]).to include('precisa pertencer à mesma conta')
      expect(consulta.errors[:estabelecimento]).to include('precisa pertencer à mesma conta')
    end

    it 'aceita somente um registro por agendamento', :aggregate_failures do
      agendamento = FactoryBot.create(:agendamento)
      FactoryBot.create(:consulta, pessoa: agendamento.pessoa, agendamento:)

      outra_consulta = FactoryBot.build(:consulta, pessoa: agendamento.pessoa, agendamento:)

      expect(outra_consulta).to be_invalid
      expect(outra_consulta.errors[:agendamento_id]).to be_present
    end

    it 'exige que o agendamento pertença à mesma pessoa', :aggregate_failures do
      consulta = FactoryBot.build(
        :consulta,
        pessoa: FactoryBot.create(:pessoa),
        agendamento: FactoryBot.create(:agendamento),
      )

      expect(consulta).to be_invalid
      expect(consulta.errors[:agendamento]).to include('precisa pertencer à mesma pessoa')
    end
  end

  it 'reúne os próprios documentos e os do agendamento' do
    agendamento = FactoryBot.create(:agendamento)
    consulta = FactoryBot.create(:consulta, pessoa: agendamento.pessoa, agendamento:)
    do_agendamento = FactoryBot.create(:documento, pessoa: agendamento.pessoa, agendamentos: [agendamento],
                                                   tipo: :agendamento)
    da_consulta = FactoryBot.create(:documento, pessoa: agendamento.pessoa, consulta:)

    expect(consulta.todos_os_documentos).to contain_exactly(da_consulta, do_agendamento)
  end

  it 'marca o agendamento vinculado como realizado ao ser registrada' do
    agendamento = FactoryBot.create(:agendamento, status: :agendado)

    FactoryBot.create(:consulta, pessoa: agendamento.pessoa, agendamento:)

    expect(agendamento.reload).to be_realizado
  end
end
