FactoryBot.define do
  factory :atendimento do
    pessoa
    motivo { 'Consulta de rotina' }
    inicio_em { 1.week.from_now.change(sec: 0) }
    duracao_minutos { 60 }
    status { :agendado }

    trait :realizado do
      status { :realizado }
      tipo { :consulta }
      inicio_em { Time.zone.local(2026, 9, 20, 14, 30) }
    end
  end
end
