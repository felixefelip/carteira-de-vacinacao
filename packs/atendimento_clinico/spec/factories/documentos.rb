FactoryBot.define do
  factory :documento do
    pessoa
    tipo { :receita }
    paginas { [association(:documento_pagina, documento: instance)] }

    trait :com_atendimento do
      atendimentos { [association(:atendimento, :realizado, pessoa:)] }
    end
  end

  factory :documento_pagina, class: 'Documento::Pagina' do
    documento
    posicao { 1 }
    arquivo do
      Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/files/comprovante.pdf'), 'application/pdf')
    end
  end
end
