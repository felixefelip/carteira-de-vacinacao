FactoryBot.define do
  factory :especialidade do
    sequence(:nome) { |numero| "Especialidade #{numero}" }
    padrao { true }

    trait :personalizada do
      padrao { false }
      user_especialidade { association(:user_especialidade, especialidade: instance) }
    end
  end

  factory :user_especialidade do
    user
    especialidade { association(:especialidade, :personalizada, user_especialidade: instance) }
  end
end
