resources :agendamentos, except: %i[show destroy]
resources :consultas, except: :destroy do
  resources :prescricoes, except: %i[index show destroy]
end
resources :prescricoes, only: :index
resources :documentos do
  resources :paginas, only: :show, controller: 'documento_paginas'
  resource :leitura, only: %i[show create update], controller: 'leituras_de_documento'
end
resources :medicamentos, except: %i[show destroy]
resources :especialidades, except: %i[show destroy]
resources :profissionais, except: %i[show destroy]
resources :estabelecimentos, except: %i[show destroy]
