require 'rails_helper'
require 'capybara/rspec'

describe 'Gerenciando documentos', type: :feature do
  let(:user) { FactoryBot.create(:user) }
  let(:pessoa) { user.pessoa_titular }
  let(:cardiologista) do
    FactoryBot.create(
      :profissional, user:, nome: 'Dra. Ana', especialidade: FactoryBot.create(:especialidade, nome: 'Cardiologia')
    )
  end

  before { entra_na_conta }

  it 'envia uma receita com frente e verso e registra seus medicamentos', :aggregate_failures do
    FactoryBot.create(:medicamento, user:, nome: 'Losartana', principio_ativo: nil, apresentacao: nil)
    FactoryBot.create(
      :consulta, pessoa:, motivo: 'Pressão alta', profissional: cardiologista,
                 realizada_em: Time.zone.local(2026, 9, 10, 9)
    )

    click_link 'Consultas'
    click_link 'Ver consulta'
    click_link 'Adicionar receita'

    expect(page).to have_select('Tipo', selected: 'Receita')
    expect(page).to have_field('Data do documento', with: '2026-09-10')
    expect(page).to have_select('Profissional', selected: 'Dra. Ana · Cardiologia')

    attach_file 'Arquivos', arquivos('comprovante.pdf', 'avatar.png')
    click_button 'Criar Documento'

    expect(page).to have_content 'Documento adicionado com sucesso.'
    expect(page).to have_link('comprovante.pdf').and have_link('avatar.png')

    click_link 'Adicionar prescrição'
    expect(page).to have_select('Receita', selected: 'Receita · 10/09/2026')
    expect(page).to have_field('Início do tratamento', with: '2026-09-10')
    select 'Losartana', from: 'Medicamento'
    fill_in 'Posologia', with: '1 comprimido pela manhã'
    click_button 'Criar Prescrição'

    expect(page).to have_content 'Receita · 10/09/2026'
    expect(page).to have_content 'Losartana'
    expect(Documento.last.prescricoes.count).to eq(1)
  end

  it 'adiciona, reordena e remove arquivos', :aggregate_failures do
    documento = FactoryBot.create(:documento, pessoa:)
    visit edit_documento_path(documento)

    attach_file 'Adicionar arquivos', arquivos('avatar.png', 'pedido-medico.pdf')
    click_button 'Atualizar Documento'
    click_link 'Editar documento'
    fill_in 'Posição de avatar.png', with: '9'
    check 'Remover comprovante.pdf'
    click_button 'Atualizar Documento'

    expect(page).to have_content 'Documento atualizado com sucesso.'
    expect(documento.reload.paginas.map { |pagina| pagina.arquivo.filename.to_s })
      .to eq(%w[pedido-medico.pdf avatar.png])
  end

  it 'mostra por que o arquivo foi recusado' do
    visit new_documento_path
    select 'Exame', from: 'Tipo'
    attach_file 'Arquivos', Rails.root.join('Gemfile')
    click_button 'Criar Documento'

    expect(page).to have_content 'Arquivo Gemfile precisa ser PDF, PNG, JPEG ou WEBP'
  end

  it 'lista e filtra por tipo, profissional e especialidade', :aggregate_failures do
    FactoryBot.create(:documento, pessoa:, profissional: cardiologista, observacoes: 'Receita da pressão')
    FactoryBot.create(:documento, pessoa:, tipo: :exame, observacoes: 'Hemograma')
    FactoryBot.create(:documento, observacoes: 'De outra conta')

    click_link 'Documentos'
    expect(page).to have_content('Receita da pressão').and have_content('Hemograma')
    expect(page).to have_no_content 'De outra conta'

    select 'Receita', from: 'Tipo'
    select 'Dra. Ana · Cardiologia', from: 'Profissional'
    select 'Cardiologia', from: 'Especialidade'
    click_button 'Filtrar'

    expect(page).to have_content 'Receita da pressão'
    expect(page).to have_no_content 'Hemograma'

    select 'Encaminhamento', from: 'Tipo'
    click_button 'Filtrar'
    expect(page).to have_content 'Nenhum documento encontrado com esses filtros.'
  end

  it 'exclui um documento', :aggregate_failures do
    visit documento_path(FactoryBot.create(:documento, pessoa:))
    click_button 'Excluir'

    expect(page).to have_content 'Documento excluído com sucesso.'
    expect(page).to have_content 'Nenhum documento adicionado para esta pessoa.'
  end

  it 'abre a página do agendamento vinculado ao documento', :aggregate_failures do
    agendamento = FactoryBot.create(
      :agendamento, pessoa:, motivo: 'Consulta de Cardiologia', status: :planejado, profissional: cardiologista,
                    inicio_em: Time.zone.local(2026, 12, 20, 9, 30)
    )
    FactoryBot.create(:documento, pessoa:, tipo: :agendamento, agendamentos: [agendamento])

    visit documentos_path
    click_link 'Consulta de Cardiologia'

    expect(page).to have_current_path(agendamento_path(agendamento))
    expect(page).to have_content('20 de dezembro de 2026, 09:30').and have_content('Planejado')
    expect(page).to have_content('Dra. Ana').and have_link('Agendamento')
    expect(page).to have_link('Editar agendamento').and have_link('Registrar consulta')
  end

  def arquivos(*nomes)
    nomes.map { |nome| Rails.root.join('spec/fixtures/files', nome) }
  end

  def entra_na_conta
    visit new_user_session_path
    fill_in 'E-mail', with: user.email
    fill_in 'Senha', with: '123456'
    click_button 'Entrar'
  end
end
