# BeybladeRP: contexto do projeto

Dicionário e guardrail para implementações futuras. Antes de escrever uma spec ou implementar algo, consulte este documento. Se a mudança contrariar algo daqui, atualize o documento junto com o código.

> Levantamento iniciado em 2026-12-07, a partir das conversas com o dev e dos posts da LRB no Instagram. A spec 01 (acesso, perfil, torneios e report) está implementada.

---

## 1. O que é

O BeybladeRP é um app de apoio da **LRB (Liga Riopretense de Beyblade)** para as rotinas dos torneios. Qualquer pessoa pode criar conta. Os **admins** criam os torneios e cadastram os jogadores.

- **Torneios**: o admin cria o torneio com o **link da LBB**, que fica visível na tela do torneio. Todos os usuários veem a lista de torneios.
- **Match report**: dentro do torneio, qualquer usuário pode iniciar o report de uma partida. Ele escolhe os dois jogadores e a rodada do suíço e marca os finishes num placar. O report enviado chega **só para os admins**.
- **Deck check**: [spec 03](03-deck-check.md), implementada (aguardando revisão do dev). O admin registra o deck de 3 beys de cada jogador e o juiz confere no report.
- **Check-in**: planejado, ainda sem definição.

As chaves (pareamentos do suíço) são feitas na plataforma da **LBB**. O app não gera chaves: ele só auxilia e registra os reports, e o admin lança os resultados na LBB.

| Projeto | O que é | Link |
|---|---|---|
| BeybladeRP | Este app | |
| Firebase | Projeto `beybladerp-813c1`. Usa Firestore e Auth | https://console.firebase.google.com/project/beybladerp-813c1/overview |
| LBB | Plataforma onde ficam as chaves e os resultados oficiais dos torneios | _(URL a preencher)_ |
| Protótipos | Canvas no claude.ai com acesso, perfil, marca (3 logos e splash), torneios, match report e deck check | https://claude.ai/artifact/JBhk9TT7RWj39pCQQFFixm |
| ForgeBase | Projeto irmão, que serve de referência para estrutura, autenticação e foto de perfil | `../forgebase` |

---

## 2. Glossário do domínio

| Termo | Significado | Onde aparece no código |
|---|---|---|
| **LRB** | Liga Riopretense de Beyblade, dona do app | Identidade visual |
| **LBB** | Plataforma externa onde ficam as chaves e os resultados oficiais. O torneio guarda o link | `tournaments.lbb_url` |
| **Admin** | Usuário com `is_admin`. Cria torneios, adiciona jogadores e vê/lança os reports | `users.is_admin` |
| **Torneio** | Evento da liga. Tem nome, data, local, link da LBB e jogadores | `tournaments` |
| **Jogador** | Participante de um torneio. Pode ser um usuário do app ou só um nome (jogador **sem conta**) | `tournaments/{id}/players` |
| **Suíço** | Formato das rodadas. O report registra o número da rodada | `reports.round` |
| **Match** | Partida entre dois jogadores, em **MD3** (melhor de 3 sets). Acaba em 2–0 ou 2–1 | `reports` |
| **Set** | Cada "jogo" do MD3. Termina quando um jogador chega a **4 pontos** ou mais | `reports.sets` |
| **Finish** | Forma como uma rodada de batalha termina, e quanto ela vale. Regras do Beyblade X: **Xtreme 3**, **Over 2**, **Burst 2**, **Spin 1** | `reports.events[].finish` |
| **Juiz** | Quem iniciou o report. É registrado automaticamente | `reports.judge_*` |
| **Report** | Registro de uma partida, com rodada, jogadores, juiz e a sequência de finishes | `tournaments/{id}/reports` |
| **Lançado** | Status do report depois que o admin passou o resultado para a LBB | `reports.status` |
| **Check-in** | Confirmação de presença do jogador no torneio | _(a definir)_ |
| **Deck** | Conjunto de exatamente 3 beys completos de um jogador, sem peça repetida e sem ordem | `tournaments/{id}/decks/{playerId}` |
| **Deck check** | Conferência do deck: o admin registra e o juiz confere no report. Ligado por torneio | `tournaments.deck_check`, `reports.deck_check` |
| **Tipo de bey** | BX, UX, CX, BX+, UX+ ou CX+. Define as peças do bey (ver spec 03). Turbo e Operate são ratchets integradas com bit | `BeyLine` em `models/deck.dart` |

---

## 3. Stack

- **Flutter / Dart** (SDK `^3.7.0`).
- **Firebase**: Auth (e-mail/senha e Google, via `google_sign_in`) e Cloud Firestore. Sem Firebase Storage: a foto de perfil vai no documento do usuário, em base64.
- **Plataformas-alvo**: Android _(a confirmar)_. `minSdk 24` (exigido pelo `firebase_auth` 7.x), Kotlin Gradle plugin 2.3.0 e AGP 8.9.1 (os plugins do Firebase trazem metadados Kotlin 2.4).
- **Idioma**: só **pt-BR**. Sem pacote de i18n: os textos ficam direto no código. `flutter_localizations` (só para os seletores de data e hora) fixa o `intl` em 0.19.
- **Dispositivo**: `image_picker` para a foto de perfil e `url_launcher` para abrir o link da LBB.
- **Fontes** (`google_fonts`): Saira Condensed itálico 800/900 nos títulos, Montserrat 300–600 em rótulos e chamadas com espaçamento largo, Inter no texto corrido.
- **Splash**: nativa (`flutter_native_splash`). Lição do ForgeBase: no Android 12+ o ícone central é recortado em círculo (só ~2/3 aparecem), então o logo precisa caber nesse círculo.

---

## 4. Estrutura do código

```
lib/
  main.dart                  Firebase, pt_BR e rota inicial
  app.dart                   MaterialApp, localização pt-BR e onGenerateRoute
  theme.dart                 LrbColors, LrbText e lrbTheme
  firebase_options.dart      Gerado pelo flutterfire
  pages/                     Uma tela por arquivo
  components/                Widgets reutilizáveis (tabela abaixo)
  models/                    AppUser, Tournament (com fase), Player, Report (com deck_check),
                             Deck/Bey/BeyLine/DeckSlot, CatalogPart/PartCatalog
  utils/                     auth_service, user/tournament/report_repository,
                             photo_service (base64), match_score (placar puro),
                             deck_rules (validação do deck, pura), deck_repository,
                             catalog_repository (baixa e filtra o catálogo da LBB, cache no Firestore),
                             formatters, feedback (SnackBar, confirmação, erros do Auth),
                             route_args
assets/
  lrb_logo.png               Logo da LRB (círculo verde-petróleo)
  brand/                     Logo C: ícone, splash, logo_light e logo_dark
specs/                       Specs de features e este documento
test/                        Testes (match_score_test.dart, deck_rules_test.dart e fixtures/)
tool/                        Scripts auxiliares (tool/brand gera os assets da marca)
```

### Rotas

| Rota | Tela | Observação |
|---|---|---|
| `/login` | `LoginPage` | Rota inicial sem usuário logado. E-mail e senha, "Esqueci minha senha", "Entrar com Google" e link para o cadastro |
| `/register` | `RegisterPage` | Nome, e-mail, senha e confirmação, ou "Cadastrar com Google" |
| `/complete-profile` | `CompleteProfilePage` | Primeiro acesso com Google, sem documento em `users`: confirma o nome e se quer usar a foto do Google |
| `/tournaments` | `TournamentsPage` | Rota inicial com usuário logado. Lista dividida em Acontecendo, Próximos e Encerrados. O botão "Novo torneio" só aparece para admin |
| `/tournament/new` | `NewTournamentPage` | Só admin. Nome, data, horário, local, link da LBB, número de rodadas do suíço (opcional) e switch "Deck check" |
| `/tournament` | `TournamentPage` | Recebe o ID. Cabeçalho com o link da LBB, aba **Jogadores** e aba **Reports** (só admin, com filtros Todos/Novos/Lançados). Botão fixo "Iniciar report de match". Menu "⋮" do admin: editar, encerrar/reabrir e excluir torneio |
| `/tournament/edit` | `NewTournamentPage` (modo edição) | Só admin. Recebe o `Tournament`; campos preenchidos, "Salvar alterações" |
| `/tournament/players` | `AddPlayersPage` | Só admin. Busca contas do app ou adiciona jogador sem conta pelo nome |
| `/tournament/deck` | `DeckPage` | Só admin. Recebe `DeckArgs` (torneio e jogador). 3 cartões de bey, escolha de tipo e peças, "Atualizar catálogo" e "Salvar deck" |
| `/report/new` | `NewReportPage` | Jogador 1 (com atalho "Sou eu"), jogador 2 e rodada do suíço. Mostra quem será o juiz. Com deck check, mostra o deck de cada jogador, o checkbox "Deck diferente do registrado" e bloqueia jogador sem deck |
| `/match` | `MatchPage` | Placar: 4 botões de finish por jogador, "Desfazer último ponto", últimos finishes e, ao final, "Enviar report" |
| `/report` | `ReportPage` | Só admin. Resumo e sequência de finishes por set. Aviso de deck divergente com "Refazer deck check de <nome>". Botão "Marcar como lançado na LBB" |
| `/profile` | `ProfilePage` | Foto (com botão de câmera), nome, e-mail, dados da conta, "Trocar foto" e "Sair" |

A navbar flutuante tem 2 abas: **Torneios** e **Perfil**. Check-in/deck-check vai entrar quando for definido.

### Componentes

| Componente | Arquivo | Uso |
|---|---|---|
| `PageTitle`, `DiamondDivider` | `page_title.dart`, `diamond_divider.dart` | Chamada + título Saira + filete dourado com losango |
| `LrbTextField` | `lrb_text_field.dart` | Rótulo + campo branco; variantes de senha, somente leitura (data/hora) e validador |
| `LrbButton`, `PrimaryButton`, `AccentButton`, `OutlineActionButton` | `lrb_button.dart` | Botões com loading que bloqueia toque duplo |
| `GoogleButton` | `google_button.dart` | Botão branco com o "G" desenhado em `CustomPaint` |
| `BottomActionBar` | `bottom_action_bar.dart` | Faixa escura fixa no rodapé |
| `LrbNavBar`, `LrbNavScaffold`, `BackChevron` | `lrb_nav_bar.dart` | Navbar flutuante (Torneios e Perfil) e seta de voltar |
| `UserAvatar` | `user_avatar.dart` | Foto base64 ou iniciais, com anel dourado opcional |
| `PlayerAvatar` | `player_avatar.dart` | Avatar de um jogador do torneio: busca a foto em `users/{user_email}` (cache em memória por e-mail, limpo ao trocar a própria foto); jogador sem conta mostra as iniciais |
| `StatusPill` | `status_pill.dart` | Selos HOJE, ADMIN, NOVO, LANÇADO, ENCERRADO, DECK CHECK, DECK OK, SEM DECK, REFAZER, DECK DIVERGENTE |
| `BrandMark`, `BrandHeader` | `brand_mark.dart` | Logo C (claro/escuro), selo redondo `lrb_logo.png` e cabeçalho verde-petróleo |
| `AuthFooter` | `auth_footer.dart` | Rodapé escuro do login, cadastro e completar cadastro |
| `CurrentUserBuilder` | `current_user_builder.dart` | Stream do `users/{email}` logado (nome, foto, `is_admin`) |
| `TournamentCard` | `tournament_card.dart` | Cartão da lista de torneios |
| `PlayersList` | `players_list.dart` | Jogadores do torneio, com remoção para admin. Com deck check (admin): resumo com deck/sem deck/refazer, selo por jogador e toque para registrar o deck |
| `ReportsList` | `reports_list.dart` | Filtros e cartões de reports (admin) |
| `pickPlayer` | `player_picker_sheet.dart` | Folha de busca de jogador do torneio |
| `pickPart` | `part_picker_sheet.dart` | Folha de escolha de peça do deck: busca, desabilitadas "No Bey N" e "Incompatível com <peça>", seção "Integrados com bit" e texto livre |
| `DeckSummary` | `deck_summary.dart` | Deck em linhas compactas (tipo + peças), no novo report e no report |
| `MatchTopBar`, `ScoreBoard`, `FinishButtons`, `RecentFinishes`, `MatchSummarySheet` | `match_widgets.dart` | Peças da tela da partida |

---|---|
| _(a criar)_ | |

---

## 5. Modelo de dados (Firestore)

### `users/{email}`

Segue o padrão do ForgeBase: o ID do documento é o e-mail do token, em minúsculas (`trim().toLowerCase()`).

| Campo | Tipo | Descrição |
|---|---|---|
| `user` | string | E-mail (igual ao ID do documento) |
| `name` | string | Nome de exibição. Também fica no `displayName` do Firebase Auth |
| `user_image` | string | Foto de perfil em base64. Fica `''` quando não há foto |
| `created_at` | timestamp | `serverTimestamp()` na criação ("Membro desde" no perfil) |
| `is_admin` | bool (opcional) | `true` para admins. Gravado **só pelo console do Firebase**, como no ForgeBase. Sem o campo, não é admin |

**Foto de perfil**, como no ForgeBase (`uploadUserImage` / `getUserImage`): `image_picker` (galeria ou câmera) → bytes → precisa ter **menos de 1 MiB** → `base64Encode` → `update({'user_image': ...})`. A leitura faz `base64Decode` e trata string vazia ou inválida como "sem foto" (mostra as iniciais). Para a foto caber no limite com folga, a seleção usa `maxWidth`/`imageQuality` do `image_picker`. "Remover foto" grava `''`.

### `tournaments/{id automático}`

| Campo | Tipo | Descrição |
|---|---|---|
| `name` | string | Nome do torneio |
| `date` | timestamp | Data e horário |
| `location` | string | Local |
| `lbb_url` | string | Link do torneio na LBB |
| `swiss_rounds` | number (opcional) | Número de rodadas do suíço. Define os botões de rodada do report; sem ele, o report pede o número |
| `deck_check` | bool | Deck check ligado (padrão `false`). Desligar não apaga os decks |
| `player_count` | number | Contador de jogadores, mantido junto com a subcoleção |
| `status` | string | `open` \| `closed`. Só o admin encerra (e pode reabrir). Torneio encerrado não aceita reports |
| `closed_at`, `closed_by` | timestamp, string | Preenchidos ao encerrar (`closed_by` = e-mail do admin; voltam a `null` ao reabrir) |
| `created_by` | string | E-mail do admin que criou |
| `created_at` | timestamp | `serverTimestamp()` |

### `tournaments/{id}/players/{id automático}`

| Campo | Tipo | Descrição |
|---|---|---|
| `name` | string | Nome exibido. Para um usuário do app, é copiado do perfil |
| `user_email` | string | E-mail da conta. `''` = jogador **sem conta** |
| `added_by` | string | E-mail do admin |
| `added_at` | timestamp | |

### `tournaments/{id}/decks/{playerId}`

O ID é o do documento do jogador. Fica fora de `players` porque a lista de jogadores é lida por todos o tempo todo.

| Campo | Tipo | Descrição |
|---|---|---|
| `beys` | array (sempre 3) | `[{line: 'BX'\|'UX'\|'CX'\|'BX+'\|'UX+'\|'CX+', parts: {blade?, lock_chip?, main_blade?, over_blade?, metal_blade?, assist_blade?, ratchet?, bit?: {id: string\|null, name}}, integrated: bool}]`. `integrated` = ratchet e bit são a mesma peça (Turbo/Operate) |
| `updated_by` | string | E-mail do admin |
| `updated_at` | timestamp | Limpa o selo REFAZER ao ser regravado |

### `catalog/beyblade_x`

Cache do catálogo da LBB (um documento, ~20 KB): `{parts: [{id, name, slot, incompatible_with?, blocks_category?}], source_url, updated_at, updated_by}`. `slot` é a chave de `CatalogSlot` (`blade_bx`, `blade_ux`, `blade_bx_expand`, `blade_ux_expand`, `blade_collab`, `lock_chip`, `main_blade`, `over_blade`, `metal_blade`, `assist_blade`, `ratchet`, `bit`, `ratchet_bit`). Gravado só por admin, em "Atualizar catálogo".

### `tournaments/{id}/reports/{id automático}`

| Campo | Tipo | Descrição |
|---|---|---|
| `round` | number | Rodada do suíço |
| `player1`, `player2` | map | `{player_id, name}` de cada jogador. O nome é gravado para o report não depender da subcoleção |
| `judge_email`, `judge_name` | string | Quem iniciou o report (igual ao token) |
| `events` | array | Sequência de finishes, na ordem: `[{set, player: 1\|2, finish: 'xtreme'\|'over'\|'burst'\|'spin', points}]` |
| `sets` | array | Placar final de cada set: `[{p1, p2}]` |
| `sets_won` | map | `{p1, p2}`. 2–0 ou 2–1 |
| `winner` | number | `1` ou `2` |
| `deck_check` | map (opcional) | Só com deck check: `{p1: {flagged, deck}, p2: {flagged, deck}}`. `deck` é cópia dos 3 beys no momento do report |
| `status` | string | `new` \| `posted` (lançado na LBB) |
| `posted_by`, `posted_at` | string, timestamp | Preenchidos ao marcar como lançado (`posted_by` = e-mail do admin; voltam a `null` ao desmarcar) |
| `created_at` | timestamp | `serverTimestamp()` |

### Regras de segurança (`firestore.rules`)

Em `firestore.rules`. Resumo:

| Caminho | Regra |
|---|---|
| `users/{email}` | Leitura por qualquer usuário autenticado (a busca de jogadores precisa de nome e e-mail). Criação e atualização só pelo dono, com os campos restritos; `is_admin` nunca é gravado pelo app. Exclusão pelo dono |
| `tournaments/{id}` e `players` | Leitura por qualquer usuário autenticado. Escrita e exclusão só por admin |
| `decks` | Admin lê (inclusive `list`), grava e exclui. Usuário logado só faz `get` (sem `list`) e só com o torneio aberto. Limite: as regras não sabem se o usuário está no report, então a restrição "só durante o report" é do app |
| `catalog` | Leitura por usuário autenticado; escrita só por admin |
| `reports` | Criação por qualquer usuário autenticado, com `judge_email` igual ao token e `status: 'new'`. Leitura só por admin. Atualização só por admin e só de `status`, `posted_by` e `posted_at`. Exclusão só por admin (usada ao excluir o torneio) |
| Qualquer outro caminho | Negado |

Ponto de atenção: com leitura aberta de `users`, a foto em base64 também fica legível para todos. Se isso incomodar, a busca pode usar uma coleção separada só com nome e e-mail.

---

## 6. Integrações externas

- **Google Sign-In**: exige o provedor Google ativo no Firebase Auth, o SHA-1 e o SHA-256 do keystore cadastrados no app Android e o `google-services.json` com `oauth_client` preenchido (ver a spec 07 do ForgeBase).
- **LBB**: só o link é guardado e aberto com `url_launcher`. Não há integração por API.
- **Catálogo da LBB**: `GET https://lbboficial.com/api/catalog/parts` (público, sem contrato, ~930 KB, pacote `http`). O botão "Atualizar catálogo" (admin, tela do deck) baixa, filtra as 13 categorias da geração X (`published != false`, sem repetir nome por categoria, ignorando o bit `BT-PRD-077602-01`; hoje 297 peças) e grava em `catalog/beyblade_x`. O app nunca depende da LBB no ar durante o torneio. `/api/catalog/products` não é usado. Não é API oficial: pedir autorização à LBB (inclusive para as imagens, que o app não usa).

---

## 7. Fluxos principais

1. **Cadastro por e-mail**: nome, e-mail, senha e confirmação → cria o usuário no Auth → `users/{email}` → `/tournaments`.
2. **Login por e-mail**: Auth → `/tournaments`. "Esqueci minha senha" usa `sendPasswordResetEmail`.
3. **Login/cadastro com Google**: se `users/{email}` existe, entra direto. Senão vai para `/complete-profile`, que cria o documento. Se o app for fechado no meio, a abertura verifica o documento e volta para essa tela.
4. **Foto de perfil**: o botão de câmera (ou "Trocar foto de perfil") abre uma folha com "Escolher da galeria", "Tirar foto", "Remover foto" e "Cancelar".
5. **Criar, editar e excluir torneio** (admin): formulário → `tournaments` → abre o torneio. "Editar torneio" (menu "⋮") reabre o formulário preenchido e salva com `update`. "Excluir torneio" pede confirmação e apaga `reports`, `players` e, por último, o torneio, em batches de até 450 operações.
6. **Adicionar jogadores** (admin): busca por nome/e-mail em `users` → "Adicionar". Se não achar, "Adicionar '<texto>' como jogador sem conta" grava só o nome.
7. **Match report** (qualquer usuário):
   1. "Iniciar report de match" → escolhe o jogador 1 (atalho "Sou eu" se o usuário estiver no torneio), o jogador 2 (diferente do 1) e a rodada.
   2. O placar começa em 0–0 no set 1. Cada botão soma ao jogador os pontos do finish (Xtreme 3, Over 2, Burst 2, Spin 1).
   3. Quando um jogador chega a **4 ou mais pontos**, ele vence o set e o placar zera para o próximo. O placar do set pode passar de 4 (ex.: 3 + Xtreme = 6). Se o match não acabou, abre o diálogo "Confirmar vencedor?" (não dispensável): "Confirmar" segue para o próximo set e "Corrigir" desfaz o último ponto.
   4. Quem vence **2 sets** vence o match. Os botões de ponto travam e aparece o resumo (não dispensável) com "Enviar report" e "Corrigir", que faz o papel da confirmação do último set.
   5. "Desfazer último ponto" remove o último finish, inclusive o que fechou um set ou o match. O placar é sempre recalculado a partir da lista de eventos.
   6. O report fica só no aparelho até "Enviar report". Só depois disso ele é gravado em `reports` com `status: 'new'`.
8. **Deck check** (torneio com `deck_check`):
   1. O admin liga o switch ao criar/editar o torneio. O cabeçalho mostra o selo DECK CHECK.
   2. Ao adicionar um jogador, abre `/tournament/deck`; "Voltar" sem salvar deixa o jogador sem deck. Na aba Jogadores, o admin toca num jogador para registrar/editar.
   3. Cada bey tem um tipo (BX, UX, CX, BX+, UX+, CX+); trocar o tipo mantém as peças dos slots em comum, menos a Blade. Turbo/Operate preenchem Ratchet e Bit. "Salvar deck" só com 3 beys completos, sem peça repetida e sem incompatibilidade (`utils/deck_rules.dart`).
   4. No novo report, o app busca (`get`) o deck de cada jogador escolhido. Jogador sem deck bloqueia "Começar partida" (admin tem o atalho "Registrar deck"). "Deck diferente do registrado" não bloqueia e vai em `reports.deck_check` com cópia do deck.
   5. Aba Jogadores (admin): DECK OK, SEM DECK ou REFAZER (existe report criado depois de `deck.updated_at` marcando o jogador). Salvar o deck de novo limpa o selo. O report mostra o aviso e "Refazer deck check de <nome>".
   6. Remover o jogador apaga o deck no mesmo batch; excluir o torneio apaga `decks` também.
9. **Reports** (admin): aba Reports do torneio, com filtros Todos/Novos/Lançados e um selo com os novos. Cada item mostra a rodada, os jogadores, o placar em sets, o juiz e o horário. Ao abrir, mostra os finishes de cada set, em ordem, com o placar parcial. "Marcar como lançado na LBB" grava `status: 'posted'`, e o admin pode desmarcar.

---

## 8. Convenções e guardrails

### Gerais
- Siga o `CLAUDE.md`: specs em `/specs`, poucos comentários, sem commits/PRs automáticos.
- **README da feature = descrição do PR**, que segue o modelo `.github/pull_request_template.md`: link do card no Trello, natureza, mudanças, como testar, dependências e como o Claude testou. Quando pedido, preencha esse modelo de forma objetiva.
- Cada spec deve referenciar o card do Trello correspondente quando houver.
- Commits no padrão Conventional Commits com escopo: `feat(lib/)`, `fix(userPage)`, `refactor(components)`.
- Textos só em pt-BR, direto no código.

### Regras do placar
- A lógica de pontuação fica isolada em `utils/` (função pura: lista de eventos → sets, placar atual, vencedor) e tem teste unitário. A UI não guarda o placar à parte.
- Pontos dos finishes: Xtreme 3, Over 2, Burst 2, Spin 1. Set até 4 pontos, match MD3. Mudar isso exige atualizar este documento.

### Identidade visual (posts da LRB)
- **Fundo papel** `#ECECE7` nas telas; cartões e campos em `#FFFFFF` com borda `#C5CCCA`.
- **Verde-petróleo** `#0E3B3A`: cor principal (logo, botões primários, cabeçalhos, títulos, lado do jogador 1 no placar).
- **Faixa escura** `#121716`: rodapés, navbar, barra de ação fixa e lado do jogador 2 no placar.
- **Ciano** `#4FD1DC`: destaque só sobre fundo escuro (links no rodapé, aba ativa, ações principais na barra escura, selo "Novo").
- **Dourado** `#B8954A`: filetes e molduras finas (anel da foto, divisor com losango, "VS", sets vencidos).
- **Erro** `#B3261E`.
- **Títulos** em Saira Condensed itálico 900, em minúsculas (`blader!`, `torneios`, `report de match`), imitando o letreiro "beyblade day!" e "champion". **Chamadas** em Montserrat 300, maiúsculas e espaçamento largo (`BEM-VINDO,`).
- Botão primário: verde-petróleo, texto em Saira Condensed itálico 800 maiúsculo. Botão do Google: branco com borda escura.
- Não use logos oficiais de terceiros (Beyblade X, Takara Tomy) no app.

### UI e navegação
- Use os componentes existentes antes de criar novos.
- Alvos de toque com no mínimo 44 px. No placar, os botões de finish têm 62 px de altura.
- O que é só de admin fica escondido para quem não é admin, e as regras do Firestore também bloqueiam.
- Feedback ao usuário via `SnackBar`. Depois de `await`, cheque `mounted` antes de usar o `context`.
- Ao ligar o loading de ações assíncronas, faça guarda contra toque duplo (principalmente em "Enviar report").

### Testes e validação
- Rode `flutter analyze` e `flutter test` antes de entregar.

---

## 9. Débitos técnicos e riscos conhecidos

Registrados para que nenhuma implementação piore estes pontos sem perceber. Corrigi-los exige spec própria.

| # | Ponto | Onde |
|---|---|---|
| 1 | Foto de perfil em base64 dentro do documento (limite de 1 MiB do Firestore), herdado do padrão do ForgeBase | `users.user_image` |
| 2 | Report em andamento fica só na memória: se o app fechar no meio da partida, ele se perde | `MatchPage` |
| 3 | Deck legível pela API por qualquer usuário logado que conheça o ID do jogador, com o torneio aberto (as regras não sabem quem é o juiz). Fechar exige Cloud Function (plano Blaze) | `decks` |
| 4 | API da LBB não é oficial e pode mudar. Cache no Firestore e texto livre mantêm o app funcionando | `catalog` |

---

## 10. Decisões e questões em aberto

### Decididas (2026-12-07)
- Qualquer pessoa pode criar conta. Admins (`is_admin`, definido pelo console) criam torneios e adicionam jogadores.
- App só em pt-BR.
- Firestore como banco. Login por e-mail/senha e com Google.
- Foto de perfil salva como string base64 no documento do usuário, como no ForgeBase.
- A estética segue os posts da LRB no Instagram (seção 8). Protótipo de acesso e perfil aprovado.
- Jogadores do torneio podem ser contas do app ou só um nome (sem conta).
- O juiz do report é quem o iniciou.
- Placar só com os 4 finishes (Xtreme, Over, Burst, Spin) e "desfazer"; sem penalidade nem empate.
- Report tem status Novo / Lançado na LBB, marcado pelo admin.
- Navbar com Torneios e Perfil. Depois do login, o app abre em Torneios.
- **Logo C (Moldura)** é a marca do app: ícone, splash e cabeçalhos.
- Jogador sem conta que depois cria conta **não** é vinculado.
- Report errado: o admin só desmarca o lançamento; não edita nem exclui.
- O **admin encerra** o torneio manualmente (`status: 'closed'`); a data só ordena e separa Hoje/Próximos.
- Firebase: projeto `beybladerp-813c1`, Firestore em `southamerica-east1`, app Android `com.lrb.beybladerp`.
- Usuário identificado por `users/{email}`, como no ForgeBase.
- Foto do Google baixada e salva em base64 no primeiro acesso, se o usuário quiser.
- O admin pode editar (inclusive encerrado) e excluir torneios. A exclusão apaga `players` e `reports` pelo app, em batches, com o torneio por último; não há lixeira.
- Admin pode excluir reports pelas regras, mas o app só usa isso ao excluir o torneio. Report individual continua sem edição nem exclusão.
- Cada set encerrado (exceto o que fecha o match) pede confirmação do vencedor ("Confirmar" ou "Corrigir"); o resumo do fim de partida faz esse papel no último set.

### Em aberto
1. **Plataformas**: só Android?
2. **Check-in**: a definir.
3. **Deck check**: implementado (spec 03). Falta só a conversa com a LBB sobre o uso da API e das imagens.

### Decididas (2026-12-09, deck check)
- Deck check ligado por torneio. Deck de 3 beys sem ordem; peça repetida (por papel e nome normalizado, Lock Chip incluso, mesma peça em outra cor) é erro; regras de compatibilidade da LBB valem dentro do bey, nos dois sentidos.
- Jogador pode ser adicionado sem deck, mas sem deck não começa partida. Divergência marcada não bloqueia.
- Decks em subcoleção própria (`decks`), baixados só quando necessários; REFAZER é calculado no app a partir de decks e reports.
- Catálogo da LBB em cache no Firestore, com texto livre para peças fora dele.
