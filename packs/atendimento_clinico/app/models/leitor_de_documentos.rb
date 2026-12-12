class LeitorDeDocumentos
  MODELO = :'claude-opus-5-5'
  TAMANHO_MAXIMO_EM_BASE64 = 10.megabytes

  class LeituraImpossivel < StandardError; end

  def self.chave_de_api
    Rails.application.credentials.dig(:anthropic, :api_key).presence || ENV['ANTHROPIC_API_KEY'].presence
  end

  def self.configurado?
    chave_de_api.present?
  end

  def initialize(cliente: nil)
    @cliente = cliente || Anthropic::Client.new(api_key: self.class.chave_de_api)
  end

  def ler(documento, especialidades:)
    resposta = cliente.beta.messages.create(**requisicao(documento, especialidades))
    conferir_parada!(resposta)

    { dados: JSON.parse(texto_da(resposta)), modelo: resposta.model.to_s, uso: uso_da(resposta) }
  rescue JSON::ParserError
    raise LeituraImpossivel, 'A resposta da IA veio em um formato inesperado. Tente novamente.'
  end

  private

  attr_reader :cliente

  def requisicao(documento, especialidades)
    {
      model: MODELO,
      max_tokens: 16_000,
      thinking: { type: :adaptive },
      betas: ['server-side-fallback-2026-07-01'],
      fallbacks: 'default',
      system_: Instrucoes::TEXTO,
      output_config: { format: { type: :json_schema, schema: Esquema::DOCUMENTO } },
      messages: [{ role: 'user', content: conteudo(documento, especialidades) }],
    }
  end

  def conteudo(documento, especialidades)
    arquivos = documento.paginas.each.with_index(1).flat_map do |pagina, numero|
      [{ type: 'text', text: "Arquivo #{numero} de #{documento.paginas.size}:" }, bloco_do(pagina)]
    end

    arquivos << { type: 'text', text: contexto(documento, especialidades) }
  end

  def bloco_do(pagina)
    arquivo = pagina.arquivo
    dados = Base64.strict_encode64(arquivo.download)
    if dados.bytesize > TAMANHO_MAXIMO_EM_BASE64
      raise LeituraImpossivel, "#{arquivo.filename} é grande demais para a leitura por IA. Envie imagens de até 7 MB."
    end

    tipo = arquivo.content_type == 'application/pdf' ? 'document' : 'image'
    { type: tipo, source: { type: 'base64', media_type: arquivo.content_type, data: dados } }
  end

  def contexto(documento, especialidades)
    tipo = I18n.t(documento.tipo, scope: 'activerecord.attributes.documento.tipos')

    "Tipo informado pela pessoa: #{tipo}.\nEspecialidades disponíveis: #{especialidades.join('; ')}."
  end

  def conferir_parada!(resposta)
    case resposta.stop_reason
    when :refusal then raise LeituraImpossivel, 'A IA não conseguiu ler este documento.'
    when :max_tokens then raise LeituraImpossivel, 'O documento é longo demais para uma leitura só.'
    end
  end

  def texto_da(resposta)
    resposta.content.select { |bloco| bloco.type == :text }.map(&:text).join
  end

  def uso_da(resposta)
    { entrada: resposta.usage.input_tokens, saida: resposta.usage.output_tokens }
  end
end
