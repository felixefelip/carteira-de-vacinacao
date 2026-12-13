require 'rails_helper'

RSpec.describe Documento, type: :model do
  def arquivo(nome)
    Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/files', nome))
  end

  describe 'associations' do
    it { should belong_to(:pessoa).required }
    it { should belong_to(:consulta).optional }
    it { should have_many(:agendamentos).through(:documento_agendamentos) }
    it { should have_many(:paginas).dependent(:destroy) }
    it { should have_many(:prescricoes).dependent(:nullify) }
  end

  describe 'validations', :aggregate_failures do
    it 'aceita os tipos conhecidos' do
      described_class.tipos.each_key { |tipo| expect(FactoryBot.build(:documento, tipo:)).to be_valid }
      expect(FactoryBot.build(:documento, tipo: 'desconhecido')).to be_invalid
      expect(FactoryBot.build(:documento, tipo: nil)).to be_valid
      expect(FactoryBot.build(:documento, tipo: '')).to be_valid
    end

    it 'exige pelo menos um arquivo' do
      documento = FactoryBot.create(:documento)

      expect(documento.update(paginas_attributes: [{ id: documento.paginas.first.id, _destroy: '1' }])).to be(false)
      expect(documento.errors[:base]).to include('Envie pelo menos um arquivo')
    end

    it 'recusa atendimentos de outra pessoa' do
      documento = FactoryBot.build(
        :documento, consulta: FactoryBot.create(:consulta), agendamentos: [FactoryBot.create(:agendamento)]
      )

      expect(documento).to be_invalid
      expect(documento.errors[:consulta]).to include('precisa pertencer à mesma pessoa')
      expect(documento.errors[:agendamentos]).to include('precisam pertencer à mesma pessoa')
    end

    it 'recusa um profissional de outra conta' do
      documento = FactoryBot.build(:documento, profissional: FactoryBot.create(:profissional))

      expect(documento).to be_invalid
      expect(documento.errors[:profissional]).to include('precisa pertencer à mesma conta')
    end

    it 'mantém o tipo e a consulta de uma receita com prescrições' do
      receita = FactoryBot.create(:documento, :com_consulta)
      FactoryBot.create(:prescricao, consulta: receita.consulta, documento: receita)

      expect(receita.reload.update(tipo: :exame)).to be(false)
      expect(receita.reload.update(consulta: nil)).to be(false)
      expect(receita.reload.update(observacoes: 'Uso contínuo')).to be(true)
    end
  end

  describe '#arquivos=' do
    it 'cria uma página por arquivo, na ordem de envio', :aggregate_failures do
      documento = FactoryBot.build(:documento, paginas: [])
      documento.update!(arquivos: ['', arquivo('comprovante.pdf'), arquivo('avatar.png')])
      documento.update!(arquivos: [arquivo('pedido-medico.pdf')])

      paginas = documento.reload.paginas
      expect(paginas.map(&:posicao)).to eq([1, 2, 3])
      expect(paginas.map { |pagina| pagina.arquivo.filename.to_s })
        .to eq(%w[comprovante.pdf avatar.png pedido-medico.pdf])
    end
  end

  describe '.recentes' do
    it 'ordena pela data e deixa os documentos sem data por último' do
      sem_data = FactoryBot.create(:documento)
      antigo = FactoryBot.create(:documento, emitido_em: Date.new(2026, 1, 1))
      novo = FactoryBot.create(:documento, emitido_em: Date.new(2026, 9, 1))

      expect(described_class.recentes).to eq([novo, antigo, sem_data])
    end
  end

  it 'mantém as prescrições quando a receita é excluída' do
    receita = FactoryBot.create(:documento, :com_consulta)
    prescricao = FactoryBot.create(:prescricao, consulta: receita.consulta, documento: receita)

    receita.destroy!

    expect(prescricao.reload.documento).to be_nil
  end
end
