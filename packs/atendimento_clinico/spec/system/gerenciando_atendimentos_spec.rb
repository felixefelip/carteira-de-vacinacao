require 'rails_helper'
require 'capybara/rspec'

describe 'Gerenciando atendimentos', type: :feature do
  it 'agenda um atendimento e depois registra sua realização e pagamento', :aggregate_failures do
    cadastra_a_conta
    cadastra_referencias_clinicas

    click_link 'Atendimentos'

    expect(page).to have_content 'Nenhum atendimento cadastrado para esta pessoa.'

    click_link 'Novo agendamento'

    expect(page).to have_select('Situação', selected: 'Agendado')
    select 'Consulta', from: 'Tipo'
    fill_in 'Motivo do atendimento', with: 'Consulta de rotina'
    fill_in 'Data e horário', with: '2026-09-20T14:30'
    fill_in 'Duração em minutos', with: '60'
    select 'Dra. Ana · Cardiologia', from: 'Profissional'
    select 'Clínica Central', from: 'Estabelecimento'
    fill_in 'Valor', with: '250.00'
    click_button 'Criar Atendimento'

    expect(page).to have_content 'Atendimento cadastrado com sucesso.'
    expect(page).to have_content 'Consulta de Felipe.'
    expect(page).to have_css('.badge-warning', text: 'Agendado')
    expect(page).to have_content('R$ 250,00').and have_content('Não pago')

    click_link 'Editar atendimento'
    select 'Realizado', from: 'Situação'
    fill_in 'Pago em', with: '2026-09-20'
    fill_in 'Resumo clínico', with: 'Paciente em bom estado geral.'
    click_button 'Atualizar Atendimento'

    expect(page).to have_content 'Atendimento atualizado com sucesso.'
    expect(page).to have_css('.badge-success', text: 'Realizado')
    expect(page).to have_content('Pago em 20/09/2026').and have_content('Paciente em bom estado geral.')

    click_link 'Voltar para atendimentos'
    expect(page).to have_content 'Consulta · Cardiologia · Dra. Ana · Clínica Central'

    atendimento = Atendimento.find_by!(motivo: 'Consulta de rotina')
    expect(atendimento.pessoa).to eq(User.last.pessoa_titular)
    expect(atendimento).to have_attributes(tipo: 'consulta', valor: 250, pago_em: Date.new(2026, 9, 20))

    FactoryBot.create(:pessoa, user: User.last, nome: 'João')

    click_link 'Gerenciar pessoas', visible: :all
    within('tr', text: 'João') { click_button 'Ver caderneta' }
    click_link 'Atendimentos'

    expect(page).to have_content 'Atendimentos de João'
    expect(page).to have_content 'Nenhum atendimento cadastrado para esta pessoa.'
    expect(page).to have_no_content 'Consulta de rotina'
  end

  it 'registra direto um atendimento já realizado', :aggregate_failures do
    cadastra_a_conta

    click_link 'Atendimentos'
    click_link 'Registrar atendimento realizado'

    expect(page).to have_select('Situação', selected: 'Realizado')
    fill_in 'Motivo do atendimento', with: 'Atendimento anterior'
    fill_in 'Data e horário', with: '2026-08-10T09:00'
    click_button 'Criar Atendimento'

    expect(page).to have_css('.badge-success', text: 'Realizado')
    expect(Atendimento.last).to have_attributes(motivo: 'Atendimento anterior', status: 'realizado', tipo: nil)
  end

  it 'exclui o atendimento e suas prescrições, mantendo os documentos', :aggregate_failures do
    cadastra_a_conta
    atendimento = FactoryBot.create(:atendimento, :realizado, pessoa: User.last.pessoa_titular, motivo: 'Retorno')
    FactoryBot.create(:prescricao, atendimento:)
    documento = FactoryBot.create(:documento, pessoa: atendimento.pessoa, atendimentos: [atendimento])

    visit atendimento_path(atendimento)
    click_button 'Excluir'

    expect(page).to have_current_path(atendimentos_path)
    expect(page).to have_content 'Atendimento excluído com sucesso.'
    expect(page).to have_content 'Nenhum atendimento cadastrado para esta pessoa.'
    expect(Prescricao.count).to eq 0
    expect(documento.reload.atendimentos).to be_empty
  end

  it 'abre e exclui atendimentos pelas ações da lista', :aggregate_failures do
    cadastra_a_conta
    pessoa = User.last.pessoa_titular
    FactoryBot.create(:atendimento, pessoa:, motivo: 'Retorno', inicio_em: Time.zone.local(2026, 9, 20, 14))
    FactoryBot.create(:atendimento, pessoa:, motivo: 'Ecocardiograma', inicio_em: Time.zone.local(2026, 10, 5, 8))

    click_link 'Atendimentos'
    within('tr', text: 'Retorno') { click_link 'Ver' }
    expect(page).to have_css('h1', text: 'Retorno')

    click_link 'Voltar para atendimentos'
    within('tr', text: 'Ecocardiograma') { click_button 'Excluir' }

    expect(page).to have_content 'Atendimento excluído com sucesso.'
    expect(page).to have_content('Retorno').and have_no_content('Ecocardiograma')
  end

  def cadastra_a_conta
    visit '/users/sign_up'

    within('#new_user') do
      fill_in 'E-mail', with: 'paciente@example.com'
      fill_in 'Seu nome', with: 'Felipe'
      fill_in 'Sua data de nascimento', with: '01/01/1990'
      fill_in 'Senha', with: '123456'
      fill_in 'Confirme sua senha', with: '123456'
      click_button 'Cadastrar'
    end
  end

  def cadastra_referencias_clinicas
    especialidade = FactoryBot.create(:especialidade, nome: 'Cardiologia')
    FactoryBot.create(:profissional, nome: 'Dra. Ana', user: User.last, especialidade:)
    FactoryBot.create(:estabelecimento, nome: 'Clínica Central', user: User.last)
  end
end
