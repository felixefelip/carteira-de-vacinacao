require 'rails_helper'

RSpec.describe CadastraEspecialidadesPadrao do
  it 'cadastra a lista uma única vez', :aggregate_failures do
    described_class.call

    expect(Especialidade.padrao.pluck(:nome)).to include('Cardiologia', 'Pediatria', 'Psicologia')
    expect { described_class.call }.not_to change(Especialidade, :count)
  end
end
