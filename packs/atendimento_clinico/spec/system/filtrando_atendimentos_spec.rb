require 'rails_helper'
require 'capybara/rspec'

describe 'Filtrando atendimentos', type: :feature do
  let(:cenario) do
    user = FactoryBot.create(:user)
    cardiologia = FactoryBot.create(:especialidade, nome: 'Cardiologia')
    neurologia = FactoryBot.create(:especialidade, nome: 'Neurologia')
    {
      user:,
      cardiologista: FactoryBot.create(:profissional, user:, nome: 'Dra. Ana', especialidade: cardiologia),
      neurologista: FactoryBot.create(:profissional, user:, nome: 'Dr. Caio', especialidade: neurologia),
      clinica: FactoryBot.create(:estabelecimento, user:, nome: 'Clínica Central'),
      hospital: FactoryBot.create(:estabelecimento, user:, nome: 'Hospital Municipal'),
    }
  end

  before { entra_na_conta }

  it 'filtra atendimentos por período, cadastros clínicos, situação e pagamento', :aggregate_failures do
    cria_agendamentos
    visit atendimentos_path

    preenche_periodo
    select 'Dra. Ana · Cardiologia', from: 'Profissional'
    select 'Cardiologia', from: 'Especialidade'
    select 'Clínica Central', from: 'Estabelecimento'
    select 'Realizado', from: 'Situação'
    select 'Pago', from: 'Pagamento'
    click_button 'Filtrar'

    expect(page).to have_content 'Retorno cardiológico'
    expect(page).to have_no_content 'Avaliação neurológica'
    expect(page).to have_link 'Limpar filtros'

    click_link 'Limpar filtros'
    expect(page).to have_content('Retorno cardiológico').and have_content('Avaliação neurológica')
  end

  it 'filtra atendimentos pelo tipo', :aggregate_failures do
    cria_agendamentos
    visit atendimentos_path

    select 'Exame', from: 'Tipo'
    click_button 'Filtrar'

    expect(page).to have_content 'Avaliação neurológica'
    expect(page).to have_no_content 'Retorno cardiológico'
  end

  def cria_agendamentos
    cria_agendamento_cardiologico
    cria_agendamento_neurologico
  end

  def cria_agendamento_cardiologico
    FactoryBot.create(
      :atendimento,
      **referencias_cardiologicas,
      motivo: 'Retorno cardiológico',
      tipo: :retorno,
      inicio_em: Time.zone.local(2026, 9, 20, 14),
      status: :realizado,
      pago_em: Date.new(2026, 9, 20),
    )
  end

  def cria_agendamento_neurologico
    FactoryBot.create(
      :atendimento,
      **referencias_neurologicas,
      motivo: 'Avaliação neurológica',
      tipo: :exame,
      inicio_em: Time.zone.local(2026, 10, 20, 14),
    )
  end

  def referencias_cardiologicas
    profissional = cenario.fetch(:cardiologista)
    { pessoa:, profissional:, especialidade: profissional.especialidade, estabelecimento: cenario.fetch(:clinica) }
  end

  def referencias_neurologicas
    profissional = cenario.fetch(:neurologista)
    { pessoa:, profissional:, especialidade: profissional.especialidade, estabelecimento: cenario.fetch(:hospital) }
  end

  def pessoa
    cenario.fetch(:user).pessoa_titular
  end

  def preenche_periodo
    fill_in 'Data inicial', with: '2026-09-01'
    fill_in 'Data final', with: '2026-09-30'
  end

  def entra_na_conta
    visit new_user_session_path
    fill_in 'E-mail', with: cenario.fetch(:user).email
    fill_in 'Senha', with: '123456'
    click_button 'Entrar'
  end
end
