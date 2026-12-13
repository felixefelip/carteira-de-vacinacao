require 'rails_helper'

describe ExtracaoDeDocumento do
  it 'trata textos vazios da IA como ausentes', :aggregate_failures do
    extracao = described_class.new(
      'paciente_nome' => '', 'data' => '', 'profissional' => { 'nome' => ' ', 'registro' => 'CRM-SP 1' },
      'medicamentos' => [{ 'nome' => 'Losartana', 'posologia' => '', 'duracao_em_dias' => 0 }]
    )

    expect(extracao.paciente_nome).to be_nil
    expect(extracao.data).to be_nil
    expect(extracao.profissional).to eq('nome' => nil, 'registro' => 'CRM-SP 1')
    expect(extracao.medicamentos.first).to include('posologia' => nil, 'duracao_em_dias' => 0)
  end
end
