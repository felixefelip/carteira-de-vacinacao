require 'rails_helper'
require 'capybara/rspec'

describe 'Lendo documentos com IA', type: :feature do
  include ActiveJob::TestHelper

  let(:user) { FactoryBot.create(:user) }
  let(:documento) { FactoryBot.create(:documento, pessoa: user.pessoa_titular, tipo: :receita) }
  let(:dados) { FactoryBot.attributes_for(:leitura_de_documento, :aguardando_revisao)[:dados] }
  let(:leitor) { instance_double(LeitorDeDocumentos, ler: { dados:, modelo: 'claude-sonnet-5-5', uso: {} }) }

  before do
    FactoryBot.create(:especialidade, nome: 'Cardiologia')
    allow(LeitorDeDocumentos).to receive(:new).and_return(leitor)
    visit new_user_session_path
    fill_in 'E-mail', with: user.email
    fill_in 'Senha', with: '123456'
    click_button 'Entrar'
  end

  it 'lê uma receita, deixa revisar e registra o atendimento e os medicamentos', :aggregate_failures do
    visit documento_path(documento)
    check 'Autorizo o envio dos arquivos'
    click_button 'Ler com IA'

    expect(page).to have_content 'Lendo o documento'
    perform_enqueued_jobs
    visit current_path

    expect(page).to have_content 'Paciente no documento: Maria'
    expect(page).to have_field('Nome', with: 'Dra. Ana Souza')
    expect(page).to have_select('Atendimento', selected: 'Criar novo atendimento')
    fill_in 'Posologia do medicamento 1', with: '1 comprimido após o café'
    click_button 'Salvar documento revisado'

    expect(page).to have_content 'Leitura revisada e salva.'
    expect(page).to have_content('Dra. Ana Souza').and have_content('Clínica Vida')
    expect(page).to have_content('Losartana').and have_content('1 comprimido após o café')
    expect(documento.reload.atendimentos.sole).to be_realizado
    expect(user.reload.leitura_por_ia_autorizada_em).to be_present
  end

  it 'cria como agendados os atendimentos marcados no documento', :aggregate_failures do
    documento.update!(tipo: :agendamento)
    dados.merge!(
      tipo_identificado: 'agendamento', medicamentos: [],
      agendamentos: [
        { motivo: 'Consulta de Cardiologia', tipo: 'consulta', data: '2026-09-10', horario: '8:15',
          profissional_nome: nil, especialidade: 'Cardiologia', estabelecimento: nil },
        { motivo: 'Eletrocardiograma', tipo: 'exame', data: '2026-09-10', horario: '9:00', profissional_nome: nil,
          especialidade: nil, estabelecimento: nil },
      ]
    )
    visit documento_path(documento)
    check 'Autorizo o envio dos arquivos'
    click_button 'Ler com IA'
    perform_enqueued_jobs
    visit current_path

    expect(page).to have_select('Agendamento 1', selected: 'Criar novo atendimento')
    expect(page).to have_field('Horário do agendamento 1', with: '08:15')
    expect(page).to have_select('Situação do agendamento 1', selected: 'Agendado')
    expect(page).to have_select('Tipo do agendamento 2', selected: 'Exame')
    expect(page).to have_field('Motivo do agendamento 2', with: 'Eletrocardiograma')
    expect(page).to have_no_content('Atendimento da receita')
    click_button 'Salvar documento revisado'

    expect(page).to have_content 'Leitura revisada e salva.'
    expect(page).to have_link('Consulta de Cardiologia').and have_link('Eletrocardiograma')
    atendimentos = documento.reload.atendimentos.order(:inicio_em)
    expect(atendimentos.map(&:inicio_em)).to eq [Time.zone.local(2026, 9, 10, 8, 15), Time.zone.local(2026, 9, 10, 9)]
    expect(atendimentos.map(&:status)).to all(eq 'agendado')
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
