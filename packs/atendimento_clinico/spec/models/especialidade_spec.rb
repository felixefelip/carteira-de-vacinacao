require 'rails_helper'

RSpec.describe Especialidade, type: :model do
  describe 'associations' do
    it { should have_one(:user_especialidade).dependent(:destroy) }
    it { should have_many(:profissionais).dependent(:restrict_with_exception) }
    it { should have_many(:agendamentos).dependent(:restrict_with_exception) }
    it { should have_many(:consultas).dependent(:restrict_with_exception) }
  end

  describe 'validations' do
    subject { FactoryBot.build(:especialidade) }

    it { should validate_presence_of(:nome) }

    it 'exige uma conta quando não é padrão', :aggregate_failures do
      expect(described_class.new(nome: 'Medicina do sono')).to be_invalid
      expect(FactoryBot.build(:especialidade, :personalizada)).to be_valid
    end

    it 'recusa um nome da lista padrão ou já usado pela conta', :aggregate_failures do
      FactoryBot.create(:especialidade, nome: 'Cardiologia')
      personalizada = FactoryBot.create(:especialidade, :personalizada, nome: 'Medicina do sono')
      user = personalizada.user_especialidade.user

      expect(described_class.nova_para_conta(user, nome: ' cardiologia ')).to be_invalid
      expect(described_class.nova_para_conta(user, nome: 'medicina do sono')).to be_invalid
    end

    it 'aceita o mesmo nome personalizado em contas diferentes' do
      FactoryBot.create(:especialidade, :personalizada, nome: 'Medicina do sono')

      expect(FactoryBot.build(:especialidade, :personalizada, nome: 'Medicina do sono')).to be_valid
    end
  end

  describe '.da_conta' do
    it 'reúne a lista padrão e as especialidades da própria conta' do
      padrao = FactoryBot.create(:especialidade)
      personalizada = FactoryBot.create(:especialidade, :personalizada)
      FactoryBot.create(:especialidade, :personalizada)

      expect(described_class.da_conta(personalizada.user_especialidade.user)).to contain_exactly(padrao, personalizada)
    end
  end

  it 'não pode ser usada por outra conta', :aggregate_failures do
    especialidade = FactoryBot.create(:especialidade, :personalizada)

    %i[profissional agendamento consulta documento].each do |registro|
      invalido = FactoryBot.build(registro, especialidade:)

      expect(invalido).to be_invalid
      expect(invalido.errors[:especialidade]).to include('precisa ser padrão ou da mesma conta')
    end
  end
end
