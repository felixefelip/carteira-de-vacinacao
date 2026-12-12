require 'rails_helper'

RSpec.describe FiltroDeDocumentos do
  let(:pessoa) { FactoryBot.create(:pessoa) }
  let(:profissional) { FactoryBot.create(:profissional, user: pessoa.user) }
  let!(:receita) { FactoryBot.create(:documento, pessoa:, profissional:) }
  let!(:exame) { FactoryBot.create(:documento, pessoa:, tipo: :exame) }

  def filtrar(filtros)
    described_class.new(Documento.all, filtros.stringify_keys).resultado
  end

  it 'filtra por tipo, profissional e especialidade', :aggregate_failures do
    expect(filtrar(tipo: 'exame')).to contain_exactly(exame)
    expect(filtrar(profissional_id: profissional.id)).to contain_exactly(receita)
    expect(filtrar(especialidade_id: profissional.especialidade_id)).to contain_exactly(receita)
  end

  it 'combina os filtros' do
    expect(filtrar(tipo: 'exame', profissional_id: profissional.id)).to be_empty
  end

  it 'ignora filtros em branco' do
    expect(filtrar(tipo: '')).to contain_exactly(receita, exame)
  end
end
