require 'rails_helper'

RSpec.describe Documento::Pagina, type: :model do
  def pagina_com(conteudo, nome, tipo)
    FactoryBot.build(:documento_pagina, documento: FactoryBot.build(:documento), arquivo: nil).tap do |pagina|
      pagina.arquivo.attach(io: StringIO.new(conteudo), filename: nome, content_type: tipo)
    end
  end

  it { should belong_to(:documento).required }
  it { should validate_numericality_of(:posicao).only_integer.is_greater_than(0) }

  it 'exige um arquivo' do
    expect(described_class.new(posicao: 1)).to be_invalid.and have_attributes(errors: include(:arquivo))
  end

  it 'recusa formatos não aceitos', :aggregate_failures do
    pagina = pagina_com('texto', 'texto.txt', 'text/plain')

    expect(pagina).to be_invalid
    expect(pagina.errors.full_messages).to include('Arquivo texto.txt precisa ser PDF, PNG, JPEG ou WEBP')
  end

  it 'recusa arquivos acima do limite', :aggregate_failures do
    pagina = pagina_com("%PDF-1.4\n#{'a' * 10.megabytes}", 'grande.pdf', 'application/pdf')

    expect(pagina).to be_invalid
    expect(pagina.errors.full_messages).to include('Arquivo grande.pdf precisa ter no máximo 10 MB')
  end
end
