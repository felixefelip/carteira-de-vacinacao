FactoryBot.define do
  factory :prescricao do
    atendimento factory: %i[atendimento realizado]
    medicamento { association :medicamento, user: atendimento.pessoa.user }
    posologia { '1 comprimido pela manhã' }
    inicio_em { Date.current }
  end
end
