# 03 · Deck check

Status: **implementada, aguardando revisão do dev**
Branch: `feat/deck-check`
Trello: _(sem card)_
Depende de: [02 · Editar e excluir torneio, confirmar vencedor do set](02-editar-excluir-torneio-confirmar-set.md)
Protótipo: [canvas de protótipos, linha "Deck check"](https://claude.ai/artifact/JBhk9TT7RWj39pCQQFFixm)

## Objetivo

1. O admin pode ligar o **deck check** ao criar (ou editar) um torneio.
2. Com o deck check ligado, o admin registra o **deck** de cada jogador: 3 beys, sem peças repetidas, escolhidas de um catálogo da geração X.
3. No "Iniciar report", ao escolher os jogadores, o juiz vê os dois decks e pode marcar **"Deck diferente do registrado"** para cada jogador. A marcação não impede a partida, mas jogador **sem deck registrado** impede.
4. O report mostra ao admin quem teve deck divergente, com atalho para **refazer o deck check** daquele jogador.

## Fora do escopo

- Validar o deck contra uma banlist ou contra as regras de formato da LBB.
- Registro do deck pelo próprio jogador (só o admin registra).
- Ordem de lançamento dos beys: o deck é um conjunto, sem ordem fixa.
- Check-in (fica para outra spec).
- Integração oficial com a LBB (ver "Catálogo de peças").

## Domínio

### Tipos de bey e peças

O tipo do bey (a "linha") define quais peças ele tem:

| Tipo | Peças |
|---|---|
| **BX**, **UX**, **BX+** | Blade, Ratchet, Bit |
| **CX** | Lock Chip, Main Blade, Assist Blade, Ratchet, Bit |
| **UX+** | Blade, Bit |
| **CX+** | Lock Chip, Over Blade, Metal Blade, Assist Blade, Ratchet, Bit |

**Turbo** e **Operate** são ratchets integradas com bit: escolher uma delas preenche Ratchet **e** Bit, e o slot vira "Ratchet + Bit".

### Regras do deck

- Exatamente **3 beys**, cada um completo para o seu tipo.
- **Nenhuma peça repete** no deck, Lock Chip incluído. A comparação é por papel (Blade, Lock Chip, Ratchet, Bit…) e nome normalizado (sem diferenciar maiúsculas e espaços). A mesma peça em outra cor conta como repetida, já que o deck guarda a peça e não a variação de cor. Turbo/Operate contam como Ratchet e como Bit.
- **Compatibilidade da LBB** dentro de cada bey (ver "Regras de compatibilidade").
- A validação é uma função pura em `utils/deck_rules.dart`, com teste unitário, como a do placar.

### Regras de compatibilidade

O catálogo da LBB traz, em algumas peças, regras que valem **dentro de um mesmo bey**:

| Campo da LBB | Significado | Casos hoje |
|---|---|---|
| `incompatibleWith` | IDs de peças que não podem estar no mesmo bey | Seize Jaguar, Bison Valor e Hells Nether × Turbo/Operate; assist Gravity × main blade Eclipse |
| `blocksCategory` | Categoria que o bey não pode ter | Rampart Aegis, Glory Valkyrie, Cutter Shinobi, Bison Valor e Bullet Griffon bloqueiam "Ratchet Integrated Bit"; Hells Nether bloqueia "Ratchets" |
| `requiresCategory` | Categoria obrigatória no bey | Nenhum caso hoje (sempre vazio) |
| `locksRoles` | Papéis que a peça ocupa | Repete o que a tabela de tipos já define (UX+ sem ratchet nem assist; Turbo/Operate = ratchet + bit). Não é usado |

- As regras valem nos dois sentidos: Turbo com Hells Nether é inválido, seja qual for a peça escolhida primeiro.
- Na folha de escolha, a peça incompatível com outra do mesmo bey aparece desabilitada com "Incompatível com <peça>".
- Se um deck salvo ficar inválido depois de uma atualização do catálogo, ele continua salvo e a tela de registrar mostra o erro na próxima edição.
- Hoje quase todos os casos já são barrados pelos tipos (UX+ não tem slot de ratchet). O único que muda algo na prática é Gravity × Eclipse, mas as regras são aplicadas de forma genérica, para valerem quando a LBB cadastrar outras.

## Catálogo de peças

### O que a LBB expõe (pesquisa de 2026-12-09)

Dois endpoints públicos, sem autenticação, em JSON (`{"data": [...]}`):

| Endpoint | Conteúdo | Tamanho |
|---|---|---|
| `GET https://lbboficial.com/api/catalog/parts` | **2.174 peças** de todas as gerações (Bakuten, Metal, Burst, X). As ~380 da geração X trazem metadados de compatibilidade (`line`, `locksRoles`, `blocksCategory`, `incompatibleWith`) | ~930 KB |
| `GET https://lbboficial.com/api/catalog/products` | **341 produtos** (combos de fábrica) com `system` e a lista `parts` de cada um | ~1 MB |

Outros caminhos testados (`/api/catalog`, `/api/parts`, `/api/catalog/blades` etc.) dão 404.

**Fonte escolhida: `/api/catalog/parts`**, filtrando por `category`. Com o filtro, sobram **298 peças** (~21 KB só com id, nome e categoria):

| Slot | `category` na LBB | Qtde |
|---|---|---|
| Blade BX | `Blades BX` + `Blades Collabs` | 56 + 30 |
| Blade UX | `Blades UX` + `Blades Collabs` | 22 + 30 |
| Blade BX+ | `Blades BX Expand` | 5 |
| Blade UX+ | `Blades UX Expand` | 8 |
| Lock Chip | `Lock Chip` | 32 |
| Main Blade | `Main Blades CX` | 16 |
| Over Blade | `Over Blades CX` | 8 |
| Metal Blade | `Metal Blades CX` | 8 |
| Assist Blade | `Assist Blade` | 19 |
| Ratchet | `Ratchets` | 38 |
| Bit | `Bits` | 54 |
| Ratchet + Bit | `Ratchet Integrated Bit` (Turbo, Operate) | 2 |

Filtro: as 13 categorias acima, `published != false`, sem repetir nome dentro da categoria (nome normalizado). As outras categorias são de gerações antigas (Burst, Metal) ou acessórios, e repetem nomes (o "Operate" em `Drivers` é um driver da Burst).

- Só parte das peças (~380 do catálogo todo) tem os metadados curados (`line`, regras de compatibilidade). As outras são peças reais da geração X, só sem esses campos (Emperor, Might, Eclipse, 6-70, Victory Valkyrie…). Por isso o filtro **não** pode exigir `line`.
- As collabs entram como blade de BX e de UX, porque nem todas têm `line`.

Inconsistências encontradas, que o filtro precisa tolerar:
- `Blades BX Expand` vem com `line: UX Expand` em 4 dos 5 itens. Por isso o filtro usa `category`, não `line`.
- No `/products`, a mesma peça aparece com IDs diferentes e com nomes invertidos (`Horus Shatter` / `Shatter Horus`), e o campo `type` das peças varia (`lockchip` e `lock-chip`). Por isso o `/products` não serve de fonte.
- Existe um bit com nome de código (`BT-PRD-077602-01`), que deve ser ignorado ou corrigido pela LBB.

### Como o app usa o catálogo

- O catálogo fica em cache no Firestore, em **`catalog/beyblade_x`** (um documento, ~30 KB): `{parts: [{id, name, slot, incompatible_with?, blocks_category?}], source_url, updated_at, updated_by}`. Todo usuário logado lê; só admin grava.
- O admin atualiza o cache pelo botão **"Atualizar catálogo"** (na tela de registrar deck), que baixa o `/api/catalog/parts`, filtra e grava. Assim o app não depende da LBB estar no ar durante o torneio.
- Se a peça não estiver no catálogo, o admin pode digitar o nome em **texto livre** ("Não achou? Usar '…' como texto livre"). A peça fica salva sem `id`.
- O app guarda no deck o **nome** e o `id` da LBB, não só o `id`: o deck continua legível se o catálogo mudar.
- As imagens (`imageUrl`) ficam no Storage da LBB. O protótipo não as usa; usá-las depende de autorização (ver Riscos).

## Mudanças

### 1. Torneio com deck check

- `NewTournamentPage` ganha o cartão **"Deck check"** com um switch, abaixo de "Rodadas do suíço". Também aparece em "Editar torneio".
- Campo novo `tournaments.deck_check` (bool, padrão `false`).
- O cabeçalho do torneio mostra o selo **DECK CHECK** quando ligado.
- Desligar o deck check depois não apaga os decks: só esconde a funcionalidade.

### 2. Registrar deck (admin)

- Rota nova **`/tournament/deck`** (`DeckPage`), só admin, recebe o torneio e o jogador.
- Entradas:
  - Em `AddPlayersPage`, ao adicionar um jogador num torneio com deck check, abre o registro do deck dele. "Voltar" sem salvar deixa o jogador **sem deck**.
  - Na aba **Jogadores**, o admin toca num jogador para registrar ou editar o deck.
- Tela: cartão do jogador e 3 cartões "Bey 1–3". Cada um tem os 6 tipos (BX, UX, CX, BX+, UX+, CX+) e os slots do tipo escolhido. Trocar o tipo mantém as peças dos slots que o novo tipo também tem, menos a Blade (cada tipo tem a sua lista de blades).
- Tocar num slot abre a folha **"escolher <peça>"** com busca, só com as peças daquele slot. Peças já usadas em outro bey aparecem desabilitadas com "No Bey N", e as incompatíveis com outra peça do mesmo bey, com "Incompatível com <peça>". No slot Ratchet, a seção "Integrados com bit" lista Turbo e Operate.
- Peça repetida ou incompatível deixa o slot e o cartão em vermelho, com a mensagem "<peça> já está no Bey N" ou "<peça> não combina com <peça>".
- "Salvar deck" só fica ativo com os 3 beys completos, sem repetição e sem incompatibilidade.
- O jogador pode ser adicionado sem deck e ter o deck registrado depois (selo SEM DECK).

### 3. Status do deck na lista de jogadores (admin)

Com deck check ligado, cada jogador da aba Jogadores mostra, só para admin:

| Selo | Quando |
|---|---|
| **DECK OK** | Deck registrado e nenhum report posterior com divergência |
| **SEM DECK** | Nenhum deck registrado |
| **REFAZER** | Algum report criado **depois** de `updated_at` do deck marcou divergência para ele |

O "REFAZER" é calculado no app a partir dos decks e dos reports (o admin lê os dois). Salvar o deck de novo atualiza `updated_at` e limpa o selo, sem mexer nos reports. Um resumo no topo conta "com deck / sem deck / refazer". O jogador comum não vê selo nem deck nesta lista.

### 4. Conferência no report (juiz)

- Em `NewReportPage`, com deck check ligado, cada jogador escolhido mostra o **deck registrado** (uma linha por bey: tipo + peças) e o checkbox **"Deck diferente do registrado"**.
- É o **único lugar** em que um usuário comum vê um deck: o app só busca o deck de um jogador quando ele é escolhido como jogador 1 ou 2, e não guarda os decks em cache.
- **Jogador sem deck bloqueia a partida**: o cartão dele fica em vermelho com "Sem deck registrado. A partida só começa depois que um admin registrar o deck.", sem checkbox, e "Começar partida" fica desativado com "<nome> sem deck registrado". Se quem está no report for admin, o cartão mostra o atalho "Registrar deck".
- A marcação de divergência não bloqueia "Começar partida". A barra de baixo avisa "Deck divergente marcado: <nome>".
- As marcações vão junto com o report em memória até "Enviar report".

### 5. Report (admin)

- Campo novo `reports.deck_check`: `{p1: {flagged, deck}, p2: {flagged, deck}}`. `deck` é uma **cópia** do deck registrado no momento do report, para o admin ver o que o juiz conferiu mesmo que o deck mude depois.
- O cartão do report na lista ganha o selo **DECK DIVERGENTE** quando algum jogador foi marcado.
- `ReportPage` mostra, acima dos sets, o aviso com o nome do jogador, o deck registrado e o botão **"Refazer deck check de <nome>"**, que abre `/tournament/deck`.

### 6. Modelo de dados

`tournaments/{id}`: + `deck_check` (bool).

**`tournaments/{id}/decks/{playerId}`** (novo; o ID é o mesmo do documento do jogador). Fica fora de `players` porque a lista de jogadores é lida por todos o tempo todo; separado, o deck só é baixado quando alguém precisa dele.

```
{
  beys: [
    { line: 'BX'|'UX'|'CX'|'BX+'|'UX+'|'CX+',
      parts: { blade?, lock_chip?, main_blade?, over_blade?, metal_blade?,
               assist_blade?, ratchet?, bit?: {id: string|null, name: string} },
      integrated: bool }   // true = ratchet e bit são a mesma peça (Turbo/Operate)
  ],                       // sempre 3
  updated_by: string,      // e-mail do admin
  updated_at: timestamp
}
```

- Remover o jogador apaga o deck dele no mesmo batch.
- Excluir o torneio (spec 02) passa a apagar também `decks`, antes do torneio.

`tournaments/{id}/reports/{id}`: + `deck_check` (map, opcional), como no item 5.

`catalog/beyblade_x`: como em "Como o app usa o catálogo".

### 7. Regras do Firestore

- `decks/{playerId}`: admin lê (inclusive `list`), grava e exclui. Usuário logado só faz **`get`** (um documento por vez, sem `list`) e só com o torneio aberto.
- `reports.create`: aceitar a chave `deck_check` no `hasOnly`.
- `catalog/{doc}`: leitura por usuário logado; escrita só por admin.

**Limite**: as regras do Firestore não sabem se o usuário "está sendo juiz" agora. A restrição "só durante o report" é garantida pelo **app**; pelas regras, qualquer usuário logado que conheça o ID de um jogador (e os IDs são legíveis) consegue ler aquele deck pela API, enquanto o torneio estiver aberto. Para fechar isso de verdade seria preciso uma Cloud Function que entrega os decks só a quem abre um report (exige o plano Blaze). Fica registrado como débito técnico.

## Traduções novas

Não se aplica: o app é só pt-BR, com textos direto no código.

## Arquivos previstos

- `pubspec.yaml`: dependência `http` (baixar o catálogo).
- `lib/models/deck.dart` (novo): `BeyLine`, `DeckSlot`, `Bey`, `Deck`, com `fromMap`/`toMap`.
- `lib/models/catalog_part.dart` (novo).
- `lib/utils/deck_rules.dart` (novo): slots por tipo, completude, peças repetidas e compatibilidade (função pura).
- `lib/utils/catalog_repository.dart` (novo): baixar e filtrar o catálogo da LBB, ler e gravar o cache.
- `lib/utils/deck_repository.dart` (novo): ler (um jogador ou todos, admin), salvar e apagar decks.
- `lib/utils/tournament_repository.dart`: `deck_check`; apagar `decks` ao remover jogador e ao excluir torneio.
- `lib/models/tournament.dart`, `report.dart`: campos novos.
- `lib/pages/new_tournament.dart`: switch de deck check.
- `lib/pages/deck.dart` (novo): registrar deck.
- `lib/components/part_picker_sheet.dart` (novo): folha de escolha de peça.
- `lib/components/deck_summary.dart` (novo): deck em linhas compactas (novo report e report).
- `lib/pages/add_players.dart`: abrir o registro do deck depois de adicionar.
- `lib/components/players_list.dart`: selos de status do deck e resumo.
- `lib/pages/new_report.dart`, `lib/pages/match.dart`, `lib/utils/route_args.dart`: decks, marcações e envio.
- `lib/components/reports_list.dart`, `lib/pages/report.dart`: selo, aviso e "Refazer deck check".
- `lib/pages/tournament.dart`: selo DECK CHECK no cabeçalho.
- `lib/app.dart`: rota `/tournament/deck`.
- `firestore.rules`: `decks`, `reports.deck_check` e `catalog`.
- `test/deck_rules_test.dart` (novo).
- `specs/00-project-context.md`: glossário (deck, tipo de bey), modelo de dados, rotas, componentes, integração com a LBB e decisões.

## Riscos e decisões

### Decididas (2026-12-09)

1. Todo jogador pode ver os decks, mas **só durante o report**, quando é juiz da partida (ver o limite no item 7).
2. O jogador pode ser adicionado sem deck e ter o deck registrado depois.
3. A mesma peça em outra cor conta como repetida, e Lock Chip também não pode repetir.
4. Jogador sem deck registrado **impede** o início da partida.
5. As regras de compatibilidade da LBB são aplicadas já.
6. O deck é um conjunto de 3 beys sem ordem.

### Riscos

1. **API da LBB não é oficial.** Os endpoints não têm documentação nem contrato e podem mudar ou ser fechados. O cache no Firestore e o texto livre deixam o app funcionando nesse caso. Recomendação: falar com a LBB para pedir autorização de uso (e das imagens) e, se possível, um endpoint estável só com as peças da geração X.
2. **Deck legível pela API** por qualquer usuário logado, com o torneio aberto (item 7). Mitigado por `get` sem `list` e pela UI; resolver exige Cloud Function.
3. **Jogador sem deck trava a mesa**: se o admin esquecer um deck, nenhum report daquele jogador começa. O selo SEM DECK e o resumo da aba Jogadores servem para o admin conferir antes da rodada 1.
4. O "REFAZER" é derivado dos reports, não gravado, porque o juiz não tem permissão de escrita em `decks` nem em `players`.
5. O report guarda uma cópia do deck. Isso aumenta o documento em ~1 KB, bem abaixo do limite.
6. O catálogo depende de um admin atualizar o cache quando sair peça nova.

## Questões em aberto

Nenhuma no momento.

## Como testar

- **Criar torneio com deck check**: ligar o switch, criar → cabeçalho mostra DECK CHECK. Editar e desligar → selo some, decks continuam salvos.
- **Registrar deck válido**: BX + CX com Turbo + UX+, salvar → jogador fica DECK OK.
- **Peça repetida**: usar 3-60 no Bey 1 e no Bey 3 → slot e cartão em vermelho, "Salvar deck" desativado. Na folha de ratchet do Bey 3, 3-60 aparece "No Bey 1".
- **Mesma peça, outra cor**: Lock Chip Dran no Bey 1 e no Bey 2 → acusado como repetido.
- **Incompatibilidade**: CX com main blade Eclipse → na folha de assist, Gravity aparece "Incompatível com Eclipse". Com Gravity escolhida antes, trocar a main blade para Eclipse marca o erro.
- **Trocar tipo**: Bey em CX completo → trocar para CX+ → Lock Chip, Assist, Ratchet e Bit continuam; Over e Metal Blade ficam vazios.
- **Texto livre**: buscar uma peça que não existe e usar como texto livre → salva sem `id`.
- **Atualizar catálogo**: com o cache vazio, "Atualizar catálogo" → a folha lista as peças da LBB. Sem internet → mensagem de erro e o cache anterior continua.
- **Jogador sem deck**: no novo report, escolher um jogador sem deck → cartão vermelho, sem checkbox, "Começar partida" desativado. Admin registra o deck → ao voltar, o report libera.
- **Visibilidade**: usuário comum não vê deck nem selo na aba Jogadores; vê os dois decks só no novo report. Pelas regras, `list` em `decks` é recusado para não admin, e `get` é recusado com o torneio encerrado.
- **Remover jogador / excluir torneio**: o deck some junto.
- **Report com divergência**: juiz marca "deck diferente" para o jogador 2, joga e envia → report com DECK DIVERGENTE, aviso e deck copiado; jogador 2 vira REFAZER. Admin refaz o deck → volta para DECK OK.
- **Sem deck check**: torneio sem deck check → nada muda nas telas de jogadores, novo report e report.
- **Regras**: usuário comum não grava em `catalog`; report com chave fora da lista continua sendo recusado.
- `flutter analyze` e `flutter test` limpos.
