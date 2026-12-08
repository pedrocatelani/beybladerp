# 02 · Editar e excluir torneio, confirmar vencedor do set

Status: **implementada, aguardando revisão do dev**
Branch: `feat/edit-delete-tournament`
Trello: _(sem card)_
Depende de: [01 · Acesso, perfil, torneios e match report](01-acesso-perfil-torneios-report.md)
Protótipo: _(sem protótipo; reaproveita telas e diálogos existentes)_

## Objetivo

1. O admin pode **editar** os dados de um torneio (nome, data, horário, local, link da LBB e rodadas do suíço).
2. O admin pode **excluir** um torneio, junto com seus jogadores e reports.
3. Durante o match report, cada set encerrado pede a **confirmação do vencedor** ("Confirmar" ou "Corrigir").

## Fora do escopo

- Editar ou excluir reports individualmente (continua decidido na spec 01).
- Desfazer uma exclusão de torneio (não há lixeira).
- Editar os dados de um jogador do torneio.

## Diagnóstico

- O torneio só pode ser criado e encerrado/reaberto. O menu "⋮" do cabeçalho (só admin) tem uma única opção.
- `firestore.rules` nega `delete` em `tournaments` e em `reports`. Excluir só o documento do torneio deixaria `players` e `reports` órfãos, porque o Firestore não apaga subcoleções junto.
- Na partida, ao fechar um set o placar zera na hora. Um toque errado no último ponto passa despercebido até o fim, ou até alguém notar no histórico.

## Mudanças

### 1. Menu do torneio (admin)

O `PopupMenuButton` do cabeçalho de `TournamentPage` passa a ter, nesta ordem:

1. **Editar torneio** → `/tournament/edit` com o `Tournament`.
2. **Encerrar torneio** / **Reabrir torneio** (como hoje).
3. **Excluir torneio**, em vermelho (`LrbColors.error`).

O menu usa um `enum` de ações em vez do `bool` atual.

### 2. Editar torneio

- A `NewTournamentPage` recebe um `Tournament? tournament` opcional. Quando vem preenchido:
  - os campos começam com os valores atuais (`_day`, `_hour` e os textos formatados como no picker);
  - o título vira `PageTitle(call: 'EDITAR', title: 'torneio')` e o botão, "Salvar alterações";
  - ao salvar chama `TournamentRepository.update(...)`, mostra o SnackBar "Torneio atualizado." e faz `Navigator.pop`. A tela do torneio já atualiza pelo stream.
  - erro: "Não foi possível salvar o torneio."
- Nova rota `/tournament/edit` (args `Tournament`) em `app.dart`, apontando para `NewTournamentPage(tournament: args)`.
- `TournamentRepository.update(id, name, date, location, lbbUrl, swissRounds)` grava esses campos. Rodadas em branco gravam `swiss_rounds: FieldValue.delete()`.
- Pode editar com o torneio aberto ou encerrado. Diminuir as rodadas não mexe nos reports já enviados.
- As regras de `update` já permitem esses campos; não mudam.

### 3. Excluir torneio

- Ao tocar em "Excluir torneio", abre `confirmAction`:
  - título "Excluir torneio?"
  - mensagem "<nome> será excluído junto com os jogadores e todos os reports. Essa ação não pode ser desfeita."
  - botões "Cancelar" e "Excluir".
- Confirmado: `_busy` liga, chama `TournamentRepository.delete(id)` e, ao terminar, volta para `/tournaments` (`popUntil(ModalRoute.withName('/tournaments'))`, ou `pushNamedAndRemoveUntil('/tournaments', ...)` se ela não estiver na pilha) com o SnackBar "Torneio excluído.". Erro: "Não foi possível excluir o torneio."
- Para não mostrar "Torneio não encontrado" durante a exclusão, a página navega para fora assim que a exclusão termina. Se o stream emitir `null` antes, a tela mostra o loading enquanto `_deleting` estiver ligado.
- `TournamentRepository.delete(id)`:
  1. lê todos os docs de `reports` e `players`;
  2. apaga em `WriteBatch`es de até 450 operações, deixando o documento do torneio no **último** batch. Assim, se algo falhar no meio, o torneio continua aparecendo e o admin pode tentar de novo.
- `firestore.rules`:
  - `tournaments/{id}`: `allow delete: if isAdmin();`
  - `reports/{id}`: `allow delete: if isAdmin();`
  - `players` já permite exclusão por admin.
  - Publicar com `firebase deploy --only firestore:rules`.

### 4. Confirmar vencedor do set

Em `MatchPage._add`, depois de somar o evento:

- Se o evento **fechou um set e o match não acabou** (o número de `sets` aumentou e `isFinished` é falso), abre um `showDialog` com `barrierDismissible: false` e `PopScope(canPop: false)`:
  - título: "Confirmar vencedor?"
  - conteúdo: nome do vencedor em destaque (Saira, verde-petróleo) e, abaixo, "Set N · <p1>–<p2>" com o placar daquele set;
  - ações: **Corrigir** (`TextButton`) e **Confirmar** (`FilledButton` verde-petróleo).
  - Corrigir chama `_undo()`, que remove o finish que fechou o set e volta o placar ao estado anterior.
  - Confirmar só fecha o diálogo, e o set seguinte começa.
- Se o evento **fechou o match**, o próprio resumo (`MatchSummarySheet`) faz o papel da confirmação. Não abre um segundo diálogo. O resumo passa a abrir com `isDismissible: false` e `enableDrag: false`, e o botão secundário vira "Corrigir", com o mesmo efeito de antes (desfaz o último ponto).
- O widget do diálogo fica em `match_widgets.dart` como `SetWinnerDialog`.

## Arquivos previstos

- `lib/utils/tournament_repository.dart`: `update` e `delete`.
- `lib/pages/new_tournament.dart`: modo edição.
- `lib/pages/tournament.dart`: menu com ações, editar e excluir.
- `lib/app.dart`: rota `/tournament/edit`.
- `lib/pages/match.dart`: confirmação por set e resumo não dispensável.
- `lib/components/match_widgets.dart`: `SetWinnerDialog` e o texto "Corrigir" no resumo.
- `firestore.rules`: exclusão de torneio e de reports por admin.
- `specs/00-project-context.md`: rotas, regras, fluxos 5 e 7 e decisões.

## Riscos e decisões

1. A exclusão é feita pelo app em vários batches (o Firestore não apaga subcoleções). Uma falha no meio pode deixar parte dos reports ou jogadores apagados. Por isso o torneio é apagado por último e a operação pode ser repetida.
2. Abrir a regra de `delete` em `reports` para admin vale para qualquer report, não só na exclusão do torneio. O app só usa isso ao excluir o torneio.
3. O último set não ganha um diálogo próprio: o resumo do fim de partida já mostra o vencedor e oferece "Corrigir". Assim não aparecem duas confirmações seguidas.
4. Um torneio é pequeno (dezenas de jogadores, poucas centenas de reports), então ler tudo antes de apagar é aceitável.

## Como testar

- **Editar**: como admin, no menu "⋮" do torneio, escolha "Editar torneio". Os campos vêm preenchidos. Mude o nome, a data e o link e salve: o cabeçalho atualiza na hora. Apague as rodadas: o cabeçalho deixa de mostrar "Suíço em N rodadas", e o novo report passa a usar o contador de rodada.
- **Excluir**: crie um torneio de teste com jogadores e um report. Escolha "Excluir torneio" e confirme: o app volta para a lista, o torneio some e, no console, `players` e `reports` também somem. Cancelar não altera nada.
- **Não admin**: o menu "⋮" não aparece.
- **Set**: numa partida, feche o set 1. Aparece "Confirmar vencedor?" com o nome e o placar. "Corrigir" volta o placar para antes do último ponto; "Confirmar" zera o placar para o set 2. Tocar fora do diálogo ou usar o voltar do Android não o fecha.
- **Fim de partida**: feche o 2º set do vencedor. Só o resumo aparece, sem diálogo extra, e não fecha ao arrastar. "Corrigir" desfaz o último ponto.
