require 'rails_helper'
require 'capybara/rspec'

describe 'Lendo documentos com IA', type: :feature do
  include ActiveJob::TestHelper

  let(:user) { FactoryBot.create(:user) }
  let(:documento) { FactoryBot.create(:documento, pessoa: user.pessoa_titular, tipo: :receita) }
  let(:dados) { FactoryBot.attributes_for(:leitura_de_documento, :aguardando_revisao)[:dados] }
  let(:leitor) { instance_double(LeitorDeDocumentos, ler: { dados:, modelo: 'claude-opus-5-5', uso: {} }) }

  before do
    FactoryBot.create(:especialidade, nome: 'Cardiologia')
    allow(LeitorDeDocumentos).to receive_messages(configurado?: true, new: leitor)
    visit new_user_session_path
    fill_in 'E-mail', with: user.email
    fill_in 'Senha', with: '123456'
    click_button 'Entrar'
  end

  it 'lê uma receita, deixa revisar e registra a consulta e os medicamentos', :aggregate_failures do
    visit documento_path(documento)
    check 'Autorizo o envio dos arquivos'
    click_button 'Ler com IA'

    expect(page).to have_content 'Lendo o documento'
    perform_enqueued_jobs
    visit current_path

    expect(page).to have_content 'Paciente no documento: Maria'
    expect(page).to have_field('Nome', with: 'Dra. Ana Souza')
    expect(page).to have_select('Consulta', selected: 'Criar nova consulta')
    fill_in 'Posologia do medicamento 1', with: '1 comprimido após o café'
    click_button 'Salvar documento revisado'

    expect(page).to have_content 'Leitura revisada e salva.'
    expect(page).to have_content('Dra. Ana Souza').and have_content('Clínica Vida')
    expect(page).to have_content('Losartana').and have_content('1 comprimido após o café')
    expect(user.reload.leitura_por_ia_autorizada_em).to be_present
  end

  it 'mostra o erro e permite tentar de novo' do
    allow(leitor).to receive(:ler).and_raise(LeitorDeDocumentos::LeituraImpossivel, 'Arquivo ilegível.')
    visit documento_path(documento)
    check 'Autorizo o envio dos arquivos'
    click_button 'Ler com IA'
    perform_enqueued_jobs
    visit current_path

    expect(page).to have_content('Arquivo ilegível.').and have_button('Tentar novamente')
  end
end
