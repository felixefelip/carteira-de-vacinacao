class CorrespondenciaDeCadastros
  TITULOS = /\b(dra?|doutora?|prof[aª]?|professora?)\b\.?/

  def self.normalizar(texto)
    I18n.transliterate(texto.to_s).downcase.gsub(TITULOS, ' ').gsub(/[^a-z0-9]+/, ' ').squish
  end

  def self.normalizar_registro(registro)
    registro.to_s.upcase.gsub(/[^A-Z0-9]/, '').presence
  end

  def initialize(user)
    @user = user
  end

  def profissional(nome:, registro:)
    profissionais = Profissional.da_conta(user).to_a
    registro = self.class.normalizar_registro(registro)
    por_registro = profissionais.select { |item| registro && self.class.normalizar_registro(item.registro) == registro }

    unico(por_registro) || unico_por_nome(profissionais, nome)
  end

  def especialidade(nome)
    unico_por_nome(Especialidade.da_conta(user), nome)
  end

  def estabelecimento(nome)
    unico_por_nome(Estabelecimento.da_conta(user), nome)
  end

  def medicamento(nome:, apresentacao:)
    medicamentos = Medicamento.da_conta(user).select { |item| mesmo_nome?(item.nome, nome) }
    exatos = medicamentos.select { |item| mesmo_nome?(item.apresentacao, apresentacao) }

    unico(exatos) || unico(medicamentos)
  end

  private

  attr_reader :user

  def unico_por_nome(registros, nome)
    unico(registros.select { |registro| mesmo_nome?(registro.nome, nome) })
  end

  def mesmo_nome?(nome, outro)
    self.class.normalizar(nome) == self.class.normalizar(outro)
  end

  def unico(registros)
    registros.first if registros.one?
  end
end
