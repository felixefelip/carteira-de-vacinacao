require 'rails_helper'

describe LeitorDeDocumentos do
  subject(:leitor) { described_class.new(cliente:) }

  let(:documento) { FactoryBot.create(:documento) }
  let(:mensagens) { double }
  let(:cliente) { double(beta: double(messages: mensagens)) }
  let(:enviado) { {} }
  let(:dados) { { 'tipo_identificado' => 'receita', 'medicamentos' => [] } }

  def responde_com(stop_reason: :end_turn, texto: dados.to_json)
    resposta = double(
      stop_reason:, model: :'claude-sonnet-5-5', usage: double(input_tokens: 100, output_tokens: 20),
      content: [double(type: :thinking), double(type: :text, text: texto)]
    )
    allow(mensagens).to receive(:create) do |**parametros|
      enviado.merge!(parametros)
      resposta
    end
  end

  it 'envia os arquivos com o esquema e devolve os dados lidos', :aggregate_failures do
    responde_com

    resultado = leitor.ler(documento, especialidades: %w[Cardiologia Pediatria])

    expect(resultado).to eq(dados:, modelo: 'claude-sonnet-5-5', uso: { entrada: 100, saida: 20 })
    expect(enviado[:model]).to eq(:'claude-sonnet-5-5')
    expect(enviado.dig(:output_config, :format, :schema)).to eq(LeitorDeDocumentos::Esquema::DOCUMENTO)
    blocos = enviado[:messages].first[:content]
    expect(blocos).to include(a_hash_including(type: 'document',
                                               source: a_hash_including(media_type: 'application/pdf')))
    expect(blocos.last[:text]).to include('Tipo informado pela pessoa: Receita', 'Cardiologia; Pediatria')
  end

  it 'não usa campos com mais de um tipo, que a API limita a 16' do
    expect(LeitorDeDocumentos::Esquema::DOCUMENTO.to_json).not_to match(/anyOf|"type":\[/)
  end

  it 'avisa quando a IA recusa a leitura' do
    responde_com(stop_reason: :refusal, texto: '')

    expect { leitor.ler(documento, especialidades: []) }.to raise_error(described_class::LeituraImpossivel)
  end

  it 'avisa quando a resposta não é JSON' do
    responde_com(texto: 'não sei')

    expect { leitor.ler(documento, especialidades: []) }.to raise_error(described_class::LeituraImpossivel)
  end
end
