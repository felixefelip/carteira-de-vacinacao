class LerDocumentoJob < ApplicationJob
  queue_as :default

  def perform(leitura)
    return unless leitura.pendente?

    leitura.processando!
    resultado = LeitorDeDocumentos.new.ler(leitura.documento, especialidades: especialidades_de(leitura))
    leitura.update!(**resultado, status: :aguardando_revisao, erro: nil)
  rescue LeitorDeDocumentos::LeituraImpossivel => e
    leitura.falhar!(e.message)
  rescue Anthropic::Errors::Error => e
    Rails.logger.error("Leitura #{leitura.id} falhou: #{e.class}: #{e.message}")
    leitura.falhar!('Não foi possível falar com a IA agora. Tente novamente em alguns minutos.')
  end

  private

  def especialidades_de(leitura)
    Especialidade.da_conta(leitura.documento.pessoa.user).order(:nome).pluck(:nome)
  end
end
