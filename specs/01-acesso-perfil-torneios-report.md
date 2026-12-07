# 01 · Acesso, perfil, torneios e match report

Status: **implementada, aguardando revisão do dev**
Branch: `feat/acesso-torneios-report`
Trello: _(sem card)_
Protótipo: [BeybladeRP — Protótipos](https://claude.ai/artifact/JBhk9TT7RWj39pCQQFFixm) (linhas "Acesso e perfil", "Marca" e "Torneios e match report")

## Objetivo

1. Base do app: Firebase, tema LRB, rotas, splash e ícone (logo C).
2. Login e cadastro por e-mail/senha e com Google, completar cadastro e perfil com foto em base64.
3. Torneios: lista, criação e encerramento (admin), jogadores (admin) e link da LBB.
4. Match report: escolha de jogadores e rodada, placar MD3 com finishes do Beyblade X, envio e consulta pelos admins.

## Fora do escopo

- Check-in e deck-check (próxima spec).
- Editar ou excluir reports. O admin só marca ou desmarca como lançado.
- Vincular um jogador sem conta a uma conta criada depois.
- Persistir uma partida em andamento: se o app fechar, o report se perde (débito 2 do contexto).
- Plataformas além de Android.

## 1. Configuração (já feita)

- Package Android: `com.lrb.beybladerp` (`namespace` e `applicationId`), `minSdk = 23`.
- App Android registrado no Firebase `beybladerp-813c1` via `flutterfire configure`: `lib/firebase_options.dart` e `android/app/google-services.json` gerados.
- SHA-1 e SHA-256 do keystore de debug cadastrados no app.
- Firestore `(default)` em `southamerica-east1`. `firestore.rules`, `firestore.indexes.json`, `firebase.json` e `.firebaserc` na raiz.
- **Pendente no console (dev)**: ativar os provedores **E-mail/senha** e **Google** em Authentication › Sign-in method. Depois de ativar o Google, baixar de novo o `google-services.json` (passa a ter `oauth_client`), ou rodar `flutterfire configure` outra vez.
- Primeiro admin: no console, adicionar `is_admin: true` no documento `users/{email}`.

## 2. Dependências

`firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in` (7.x, mesma API do ForgeBase), `google_fonts`, `image_picker`, `url_launcher`, `intl` (datas em pt-BR). Dev: `flutter_native_splash`, `flutter_launcher_icons`.

## 3. Marca: logo C (Moldura)

- Hexágono dourado `#B8954A` com contorno duplo, coroa no alto, "beyblade" em Saira Condensed itálico 900 e "RIO PRETO" em Montserrat espaçado.
- Assets em `assets/brand/` (**já gerados**), a partir dos HTML de `tool/brand/` com `bash tool/brand/render.sh` (Chrome headless, fontes locais em `tool/brand/fonts/`):
  - `icon_foreground.png` (1024²): hexágono, coroa e "RP" brancos na zona segura do ícone adaptativo, fundo transparente. Fundo do ícone: `#0E3B3A`.
  - `icon.png` (1024²): o mesmo sobre `#0E3B3A`, para o ícone legado.
  - `splash.png` (1152²): o logo C completo (texto branco, moldura e coroa douradas) dentro do círculo visível do Android 12+, fundo transparente.
  - `logo_light.png` (500×600, texto verde-petróleo, para fundo papel) e `logo_dark.png` (texto branco, para fundo verde-petróleo/escuro). No app, o `BrandMark` usa esses PNGs.
- Saira Condensed não tem itálico: o itálico dos títulos é sintético (o Flutter inclina a fonte, como o navegador no protótipo).
- `flutter_native_splash`: `color` `#0E3B3A` (e `android_12.color`), `image` e `android_12.image` = `splash.png`, `branding` não usado.
- `flutter_launcher_icons`: `adaptive_icon_background: "#0E3B3A"`, `adaptive_icon_foreground: assets/brand/icon_foreground.png`, `image_path: assets/brand/icon.png`.
- O label do app (`android:label`) passa a ser `BeybladeRP`.

## 4. Tema e componentes

Tokens da seção 8 do contexto, em `lib/theme.dart` (`LrbColors` e `lrbTheme`). Fontes via `google_fonts`: `GoogleFonts.sairaCondensed(fontStyle: italic, fontWeight: w900)` para títulos, `montserrat` para chamadas e `inter` para o corpo.

Componentes em `lib/components/`:

| Componente | Uso |
|---|---|
| `PageTitle` | Chamada opcional (Montserrat 300, maiúscula, espaçada) + título em Saira itálico 900 minúsculo + filete dourado com losango |
| `LrbTextField` | Rótulo em Montserrat 600 maiúsculo + campo branco com borda `#C5CCCA`, raio 12, altura 50–52. Variante de senha com botão de mostrar |
| `PrimaryButton` | Verde-petróleo, texto Saira itálico 800 maiúsculo, altura 54, com estado de loading que bloqueia toque duplo |
| `AccentButton` | Ciano `#4FD1DC` com texto `#0B2524`, usado sobre a barra escura |
| `GoogleButton` | Branco, borda escura, ícone do Google |
| `BottomActionBar` | Faixa `#121716` fixa no rodapé com uma ação |
| `LrbNavBar` | Navbar flutuante escura com as abas Torneios e Perfil; a ativa fica com fundo verde-petróleo e texto ciano |
| `UserAvatar` | Foto em base64 ou iniciais, com anel dourado opcional |
| `StatusPill` | Selo arredondado (HOJE, ADMIN, NOVO, LANÇADO, ENCERRADO) |
| `BrandMark` | Logo C (`logo_light.png` ou `logo_dark.png`, conforme o fundo), usado no login, no cadastro e nos cabeçalhos |

## 5. Rotas

Iguais à tabela da seção 4 do contexto, com `MaterialApp.onGenerateRoute` para as que recebem argumentos (`tournamentId`, `reportId`, dados do report).

Rota inicial (`main.dart`): sem usuário → `/login`; usuário sem `users/{email}` → `/complete-profile`; senão `/tournaments`.

## 6. Acesso e perfil

Mesmo comportamento da spec 07 do ForgeBase, adaptado:

- **Cadastro**: nome (obrigatório, até 100), e-mail, senha (mín. 6) e confirmação. Cria o usuário no Auth, `updateDisplayName`, cria `users/{email}` com `user`, `name`, `user_image: ''`, `created_at: serverTimestamp()` e vai para `/tournaments`.
- **Login por e-mail**: `signInWithEmailAndPassword` com o e-mail em `trim().toLowerCase()`. Erros do Auth viram mensagens em pt-BR num `SnackBar`. "Esqueci minha senha" usa o e-mail digitado e `sendPasswordResetEmail`.
- **Google**: `signInWithGoogle` (cancelar não mostra aviso). Se `users/{email}` existir → `/tournaments`; senão → `/complete-profile`.
- **Completar cadastro**: mostra a conta Google, o nome editável e a opção "Usar a foto da conta Google no perfil" (ligada). Ao concluir, cria o documento. Se a opção estiver ligada e houver `photoURL`, baixa a imagem (`http`/`HttpClient`, `photoURL` com `=s256` para vir pequena), e grava em base64 se tiver menos de 1 MiB; se falhar, segue sem foto. "Sair e usar outra conta" faz logout do Firebase e do Google.
- **Perfil**: foto (com botão de câmera), nome, e-mail, linhas Nome (editável por diálogo), Acesso (Google ou E-mail) e Membro desde (`created_at`), "Trocar foto de perfil" e "Sair da conta". Admin mostra o selo ADMIN ao lado do nome.
- **Foto**: folha com "Escolher da galeria", "Tirar foto", "Remover foto" e "Cancelar". `pickImage(maxWidth: 512, maxHeight: 512, imageQuality: 80)`; se os bytes passarem de 1 MiB, `SnackBar` e nada é gravado.
- Trocar o nome atualiza `users.name` e o `displayName`.

## 7. Torneios

- **Lista** (`/tournaments`): stream de `tournaments` ordenado por `date`. Seções: **Acontecendo** (aberto e com data de hoje), **Próximos** (aberto e data futura), **Abertos** (aberto e data passada, que o admin esqueceu de encerrar) e **Encerrados** (`status == 'closed'`, mais recentes primeiro). Cada cartão mostra nome, data/hora, local e quantidade de jogadores. "Novo torneio" só para admin.
- **Novo torneio** (admin): nome, data (`showDatePicker`), horário (`showTimePicker`), local, link da LBB (obrigatório, precisa começar com `http`) e rodadas do suíço (opcional, 1–15). Grava com `status: 'open'`, `player_count: 0`, `created_by`, `created_at` e abre o torneio.
- **Torneio** (`/tournament`):
  - Cabeçalho verde-petróleo com nome, data, local, rodadas e o cartão "Chaves na LBB", que abre o link com `url_launcher` (modo externo).
  - Abas **Jogadores** (todos) e **Reports** (só admin; selo com a quantidade de novos).
  - Jogadores: lista em ordem alfabética, com o selo SEM CONTA quando `user_email == ''`. Admin vê "Adicionar jogadores" e pode remover um jogador (deslizar ou menu, com confirmação).
  - Admin vê, no menu do cabeçalho, "Encerrar torneio" (confirmação; grava `status: 'closed'`, `closed_at` e `closed_by`) e "Reabrir torneio".
  - Barra fixa "Iniciar report de match" só com o torneio aberto e pelo menos 2 jogadores.
- **Adicionar jogadores** (admin): campo de busca com debounce de 400 ms. Busca em `users` por prefixo de nome (`orderBy('name')` + `startAt`/`endAt`, até 20) e, se o texto tiver `@`, pelo e-mail exato. Quem já está no torneio aparece como "No torneio". "Adicionar '<texto>' como jogador sem conta" grava só o nome. Cada inclusão é um `batch`: cria o jogador e incrementa `player_count`. A remoção decrementa.

## 8. Match report

- **Novo report** (`/report/new`): jogador 1 e jogador 2 escolhidos numa folha de busca com os jogadores do torneio. "Sou eu" preenche o jogador 1 com o jogador cujo `user_email` é o do usuário (só aparece se ele estiver no torneio). Os dois precisam ser diferentes. Rodada: botões de 1 a `swiss_rounds`; sem `swiss_rounds`, um seletor numérico de 1 a 15. Aviso de juiz: "Juiz: você (<nome>)". "Começar partida" só com tudo preenchido.
- **Partida** (`/match`):
  - Lógica pura em `lib/utils/match_score.dart`: `enum Finish { xtreme(3), over(2), burst(2), spin(1) }`, `MatchEvent(player, finish)` e `MatchState.fromEvents(List<MatchEvent>)`, que calcula o set atual, o placar do set, os sets vencidos, o placar final de cada set, `isFinished` e `winner`. Regras: set termina quando um jogador chega a 4 ou mais; match termina com 2 sets. Eventos depois do fim são ignorados.
  - A tela guarda só a lista de eventos (`setState`). Layout do protótipo: barra escura com "RODADA N · SET N", placar em duas colunas (jogador 1 em `#0E3B3A`, jogador 2 em `#121716`, sets vencidos em pontos dourados), 4 botões por jogador, "Últimos finishes" (4 mais recentes) e "Desfazer último ponto".
  - Sair no meio (X ou voltar do sistema) pede confirmação ("Descartar partida?").
  - Ao terminar, folha "Fim de partida" com o vencedor, o placar em sets, os sets, o juiz e "Enviar report" / "Desfazer último ponto e corrigir".
  - "Enviar report" grava em `tournaments/{id}/reports` com os campos da seção 5 do contexto e volta ao torneio com `SnackBar` de sucesso. Toque duplo bloqueado.
- **Reports** (aba do torneio, admin): stream de `reports` ordenado por `created_at` desc, com filtros Todos / Novos / Lançados (`where('status')`). Cartão: rodada, "Nome1 S1–S2 Nome2", juiz e hora, selo NOVO ou LANÇADO.
- **Report** (`/report`, admin): cabeçalho com torneio, rodada, placar, juiz e data/hora; um cartão por set com os finishes em ordem (número, jogador, finish +pontos, placar parcial). Botão "Marcar como lançado na LBB" grava `status: 'posted'`, `posted_by`, `posted_at`. Quando lançado, mostra "Lançado na LBB por <nome> às <hora>" e "Desmarcar lançamento" (volta a `new`; `posted_by` e `posted_at` ficam `null`).

## 9. Regras do Firestore

Já escritas em `firestore.rules` (seção 5 do contexto), incluindo: report só pode ser criado com o torneio aberto, `judge_email` igual ao token e jogadores diferentes. Índice composto de `reports` (`status` + `created_at` desc) em `firestore.indexes.json`.

## 10. Testes

- `test/match_score_test.dart`: 2–0, 2–1, placar acima de 4, desfazer o ponto que fechou o set e o que fechou o match, eventos após o fim ignorados.
- Ajustar `test/widget_test.dart` para não depender do Firebase (ou removê-lo).
- `flutter analyze` sem avisos e `flutter test` passando.

## Arquivos previstos

- `pubspec.yaml`, `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml` (label).
- `lib/main.dart`, `lib/app.dart` (MaterialApp e rotas), `lib/theme.dart`.
- `lib/components/*` (seção 4).
- `lib/pages/`: `login.dart`, `register.dart`, `complete_profile.dart`, `profile.dart`, `tournaments.dart`, `new_tournament.dart`, `tournament.dart`, `add_players.dart`, `new_report.dart`, `match.dart`, `report.dart`.
- `lib/utils/`: `auth_service.dart`, `user_repository.dart`, `tournament_repository.dart`, `report_repository.dart`, `match_score.dart`, `formatters.dart`.
- `assets/brand/*`, `tool/brand/*`.
- `specs/00-project-context.md`: estrutura real, componentes e status do torneio.

## Como testar

- **Cadastro e login por e-mail**: criar conta, sair, entrar de novo; senha errada mostra erro; "Esqueci minha senha" envia o e-mail.
- **Google**: primeira vez abre Completar cadastro, com a foto do Google; depois entra direto. Fechar o app no Completar cadastro e abrir volta para ele.
- **Foto**: trocar pela galeria e pela câmera, remover; imagem grande é reduzida antes de gravar.
- **Admin**: com `is_admin: true` no console, aparecem "Novo torneio", "Adicionar jogadores", a aba Reports e "Encerrar torneio". Sem o campo, nada disso aparece e as regras bloqueiam.
- **Torneio**: criar, abrir o link da LBB, adicionar contas e jogadores sem conta, remover um jogador, encerrar e reabrir.
- **Report**: iniciar com "Sou eu", marcar 2–1 com um set passando de 4, desfazer o ponto final e refazer, enviar. Como admin, o report aparece em Novos; abrir mostra a sequência; marcar como lançado e desmarcar.
- **Torneio encerrado**: o botão de report some e as regras recusam a criação.
