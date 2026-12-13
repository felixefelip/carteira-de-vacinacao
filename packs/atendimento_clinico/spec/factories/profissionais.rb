FactoryBot.define do
  factory :profissional do
    user
    sequence(:nome) { |numero| "Profissional #{numero}" }
    especialidade
  end
end
