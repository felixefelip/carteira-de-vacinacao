FactoryBot.define do
  factory :medicamento do
    user
    nome { 'Losartana' }
    principio_ativo { 'Losartana potássica' }
    apresentacao { 'Comprimido 50 mg' }
  end
end
