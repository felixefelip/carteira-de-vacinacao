require 'rails_helper'

RSpec.describe 'Isolamento entre contas', type: :request do
  let(:user) { FactoryBot.create(:user) }

  before { post user_session_path, params: { user: { email: user.email, password: '123456' } } }

  it 'não lista cadastros de outra conta', :aggregate_failures do
    FactoryBot.create(:profissional, nome: 'Dr. Alheio')
    FactoryBot.create(:estabelecimento, nome: 'Clínica Alheia')
    FactoryBot.create(:medicamento, nome: 'Remédio Alheio')
    FactoryBot.create(:especialidade, :personalizada, nome: 'Especialidade Alheia')

    [profissionais_path, especialidades_path, estabelecimentos_path, medicamentos_path,
     new_profissional_path, new_atendimento_path].each do |caminho|
      get caminho
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include('Alhei')
    end
  end

  it 'não permite editar cadastros de outra conta', :aggregate_failures do
    %i[profissional estabelecimento medicamento].each do |cadastro|
      get polymorphic_path(FactoryBot.create(cadastro), action: :edit)
      expect(response).to have_http_status(:not_found)
    end
  end

  it 'não permite editar especialidades da lista padrão nem de outra conta', :aggregate_failures do
    [FactoryBot.create(:especialidade), FactoryBot.create(:especialidade, :personalizada)].each do |especialidade|
      patch especialidade_path(especialidade), params: { especialidade: { nome: 'Alterada' } }

      expect(response).to have_http_status(:not_found)
      expect(especialidade.reload.nome).not_to eq('Alterada')
    end
  end

  it 'não permite excluir atendimentos de outra pessoa', :aggregate_failures do
    atendimento = FactoryBot.create(:atendimento)

    delete atendimento_path(atendimento)

    expect(response).to have_http_status(:not_found)
    expect(Atendimento.exists?(atendimento.id)).to be true
  end

  it 'não mostra documentos nem arquivos de outra pessoa', :aggregate_failures do
    documento = FactoryBot.create(:documento)

    get documento_path(documento)
    expect(response).to have_http_status(:not_found)

    get documento_pagina_path(documento, documento.paginas.first)
    expect(response).to have_http_status(:not_found)
  end

  it 'exibe o arquivo somente para quem entrou na conta', :aggregate_failures do
    documento = FactoryBot.create(:documento, pessoa: user.pessoa_titular)
    caminho = documento_pagina_path(documento, documento.paginas.first)

    get caminho
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq('application/pdf')
    expect(response.headers['Cache-Control']).to include('private')

    delete destroy_user_session_path
    get caminho
    expect(response).to redirect_to(new_user_session_path)
  end

  it 'exclui a conta com cadastros e documentos' do
    profissional = FactoryBot.create(:profissional, user:)
    atendimento = FactoryBot.create(:atendimento, :realizado, pessoa: user.pessoa_titular, profissional:)
    receita = FactoryBot.create(:documento, pessoa: user.pessoa_titular, atendimentos: [atendimento], profissional:)
    FactoryBot.create(:prescricao, atendimento:, documento: receita)

    expect { user.destroy! }.to change { [Profissional.count, Documento.count, Medicamento.count] }.to([0, 0, 0])
  end
end
