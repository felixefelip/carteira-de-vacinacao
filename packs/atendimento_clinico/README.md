# Atendimento clínico

Package responsável por agendamentos, consultas, documentos, medicamentos e prescrições.

As classes não usam um namespace Ruby do package. Por exemplo, o modelo público é
`Agendamento`, e não `AtendimentoClinico::Agendamento`.

## Dependências

O package depende da infraestrutura compartilhada do package raiz e das pessoas mantidas
pelo package Identidade. Ele não depende dos domínios de Vacinação ou Financeiro.

O valor guardado no agendamento é a fotografia do valor previsto ou combinado. Quando o
contexto Financeiro for implementado, ele será responsável pelo ciclo financeiro completo.

## Documentos

`Documento` guarda receitas, agendamentos, prescrições de exame, exames, encaminhamentos e
outros registros de uma pessoa. Ele pode apontar para uma consulta ou um agendamento, e cada
arquivo é uma `Documento::Pagina` ordenada (frente e verso são duas páginas).

Uma receita reúne várias prescrições pela coluna `prescricoes.documento_id`. A receita e suas
prescrições precisam ser da mesma consulta.

Os arquivos são servidos por `DocumentoPaginasController`, que exige login e confere a pessoa
ativa. Não use `rails_blob_path` para documentos: o link assinado abre sem login.

## Leitura de documentos por IA

Na página de um documento, "Ler com IA" envia os arquivos para o Claude (`LeitorDeDocumentos`,
modelo `claude-sonnet-5-5`, saída estruturada pelo esquema em `LeitorDeDocumentos::Esquema`). Na primeira
vez a conta autoriza o envio, e a data fica em `users.leitura_por_ia_autorizada_em`.

- A leitura roda em `LerDocumentoJob` (Solid Queue em produção) e fica em `leituras_de_documento`.
- `RevisaoDeLeitura::Preenchimento` casa o que foi lido com os cadastros da conta
  (`CorrespondenciaDeCadastros`: registro do profissional, nomes sem acento e sem "Dr./Dra.") e sugere
  "Cadastrar novo" quando não há um único cadastro correspondente.
- Nada é gravado antes da revisão. Ao salvar, `RevisaoDeLeitura::Aplicacao` atualiza o documento e, se
  for receita, usa ou cria a consulta e registra as prescrições, tudo numa transação.
- Em documentos de agendamento, a IA lista cada atendimento marcado. Cada um vira um agendamento planejado
  novo ou é vinculado a um existente do mesmo dia (`documento_agendamentos`: um documento pode ter vários
  agendamentos).
- A chave vem de `credentials.anthropic.api_key` ou de `ANTHROPIC_API_KEY`.

## Cadastros por conta

Profissionais, estabelecimentos e medicamentos pertencem a um `User`. Consulte-os sempre por
`da_conta(Current.user)`.

Especialidades têm uma lista fixa (`padrao`), mantida em `config/especialidades_padrao.yml` e
cadastrada por `CadastraEspecialidadesPadrao` no seed. Cada conta pode criar as próprias, ligadas
a ela por `user_especialidades`. `Especialidade.da_conta(Current.user)` reúne as duas.
