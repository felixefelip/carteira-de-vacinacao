FactoryBot.define do
  factory :prescricao do
    consulta
    medicamento { association :medicamento, user: consulta.pessoa.user }
    posologia { '1 comprimido pela manhã' }
    inicio_em { Date.current }
  end
end
