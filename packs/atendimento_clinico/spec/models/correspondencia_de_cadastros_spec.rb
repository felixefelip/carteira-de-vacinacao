require 'rails_helper'

describe CorrespondenciaDeCadastros do
  subject(:correspondencia) { described_class.new(user) }

  let(:user) { FactoryBot.create(:user) }

  it 'encontra o profissional pelo registro, ignorando a formatação' do
    profissional = FactoryBot.create(:profissional, user:, nome: 'Ana', registro: 'CRM/SP 12.345')

    expect(correspondencia.profissional(nome: 'Outra', registro: 'crm-sp 12345')).to eq profissional
  end

  it 'encontra o profissional pelo nome sem títulos nem acentos' do
    profissional = FactoryBot.create(:profissional, user:, nome: 'Dra. Ana Souza')

    expect(correspondencia.profissional(nome: 'ANA SOUZA', registro: nil)).to eq profissional
  end

  it 'não escolhe entre profissionais com o mesmo nome' do
    FactoryBot.create_list(:profissional, 2, user:, nome: 'Ana Souza') do |item, indice|
      item.especialidade = nil if indice.zero?
    end

    expect(correspondencia.profissional(nome: 'Ana Souza', registro: nil)).to be_nil
  end

  it 'não usa cadastros de outra conta', :aggregate_failures do
    FactoryBot.create(:profissional, nome: 'Ana Souza')
    FactoryBot.create(:estabelecimento, nome: 'Clínica Vida')

    expect(correspondencia.profissional(nome: 'Ana Souza', registro: nil)).to be_nil
    expect(correspondencia.estabelecimento('Clínica Vida')).to be_nil
  end

  it 'prefere o medicamento com a mesma apresentação' do
    FactoryBot.create(:medicamento, user:, nome: 'Losartana', apresentacao: '25 mg')
    certo = FactoryBot.create(:medicamento, user:, nome: 'Losartana', apresentacao: '50 mg')

    expect(correspondencia.medicamento(nome: 'losartana', apresentacao: '50 MG')).to eq certo
  end
end
