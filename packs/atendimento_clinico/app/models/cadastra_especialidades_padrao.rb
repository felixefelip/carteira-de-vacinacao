class CadastraEspecialidadesPadrao
  LISTA = 'packs/atendimento_clinico/config/especialidades_padrao.yml'.freeze

  def self.call
    YAML.load_file(Rails.root.join(LISTA)).each do |nome|
      Especialidade.padrao.find_or_create_by!(nome:)
    end
  end
end
