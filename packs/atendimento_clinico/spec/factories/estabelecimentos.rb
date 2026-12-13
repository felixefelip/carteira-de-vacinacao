FactoryBot.define do
  factory :estabelecimento do
    user
    sequence(:nome) { |numero| "Clínica #{numero}" }
  end
end
