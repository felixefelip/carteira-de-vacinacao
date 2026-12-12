require 'rails_helper'

describe LerDocumentoJob do
  let(:leitura) { FactoryBot.create(:leitura_de_documento) }
  let(:leitor) { instance_double(LeitorDeDocumentos) }

  before { allow(LeitorDeDocumentos).to receive(:new).and_return(leitor) }

  it 'guarda os dados lidos para revisão', :aggregate_failures do
    allow(leitor).to receive(:ler).and_return(dados: { 'tipo_identificado' => 'receita' }, modelo: 'm', uso: {})

    described_class.perform_now(leitura)

    expect(leitura.reload).to be_aguardando_revisao
    expect(leitura.extracao.tipo_identificado).to eq 'receita'
  end

  it 'registra a falha de leitura' do
    allow(leitor).to receive(:ler).and_raise(LeitorDeDocumentos::LeituraImpossivel, 'Ilegível')

    described_class.perform_now(leitura)

    expect(leitura.reload).to have_attributes(status: 'falhou', erro: 'Ilegível')
  end

  it 'não lê de novo uma leitura que já terminou' do
    leitura.update!(status: :aplicada)

    described_class.perform_now(leitura)

    expect(LeitorDeDocumentos).not_to have_received(:new)
  end
end
