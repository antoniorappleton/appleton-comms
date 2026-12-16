# Melhorias do Appleton Comms

Este ficheiro diz o que já foi melhorado e o que falta fazer, por ordem de
prioridade. Os pormenores de cada versão estão no [CHANGELOG](../CHANGELOG.md).

Última revisão: 2026-12-06, versão 1.5.0 (relógio 1.5.0, Android 1.3.0).

## Já feito

| Versão | Melhoria |
|---|---|
| 1.0.0 | Fork do Handsfree com nome e loja próprios. SMS a partir do relógio: mensagens rápidas (editadas no telemóvel) e teclado. APK assinada. |
| 1.1.0 | Pesquisa em todos os contactos do telemóvel. |
| 1.2.0 | Enviar a localização GPS por SMS. |
| 1.3.1 | O relógio mostra o resultado real do envio (ou o motivo da falha). Teclado mais rápido: atalhos, foco inteligente, sugestão de palavras e da palavra seguinte. |
| 1.5.0 | Menos cliques: "Repetir" a última mensagem, o menu abre na última ação usada e as mensagens rápidas aparecem pelas mais usadas. Interface toda em português, sem texto cortado no ecrã do Instinct. Testes unitários. |

## O que falta testar

- [ ] **1.5.0 no relógio.** No simulador está tudo testado. No relógio falta ver:
  "Repetir" com uma mensagem rápida que tenha emojis (devem chegar ao destinatário),
  e os ecrãs novos com luz e sem luz.
- [ ] **Teclado no relógio.** Os gestos longos nunca foram verificados no aparelho:
  manter DOWN (salta 3), manter BACK (apaga a palavra) e manter UP (sair).
  Frases de referência, com o valor "t/c" do rodapé a anotar (bom: abaixo de 2,5):
  `bom dia`, `estou a caminho`, `chego em 10 min`, `ok obrigado!`.

## A melhorar

### Prioridade alta (correções)

1. **[feito 1.5.1] Gravar a memória só depois de enviar.** Hoje a app grava a memória do
   contacto e a contagem das mensagens rápidas *antes* de enviar a SMS. Se essa
   gravação falhar (por exemplo, com o Storage cheio), a SMS não é enviada.
   Correção: enviar primeiro e gravar depois, protegido com `try/catch`
   (`sendMessage` em `Messaging.mc`).
2. **[feito 1.5.1] Exportar o `.iq` da loja em modo "prod".** O `.iq` é exportado com
   `jungle/versioning/local.jungle`. Com ele ficam ativos alguns logs
   (`testDebug = true`) e as funções auxiliares dos testes. Correção: usar
   `jungle/versioning/prod.jungle` no export. Isto já afetava as versões anteriores.

### Prioridade média

3. **[feito 1.5.1] O limite de 30 contactos apaga um ao acaso.** A memória dos contactos remove
   `keys()[0]` quando passa de 30. Num dicionário essa ordem é arbitrária, por isso
   pode sair o contacto mais usado. Correção: guardar a ordem de uso e remover o
   mais antigo.
4. **[feito 1.5.1] O mesmo contacto com dois formatos de número.** A memória usa o número tal
   como aparece ("+351 912…" nos favoritos, "912…" nos recentes). O "Repetir"
   pode não passar de uma lista para a outra. Correção: comparar os últimos 9
   dígitos. Ainda por confirmar no relógio.
5. **Dois nomes de opções pouco claros.** "Ao tocar" deve passar a
   **"Abrir ao tocar"**, porque a opção abre a app quando o telemóvel toca.
   "Chamadas rápidas" deve passar a **"Ecrã imediato"**, porque a opção mostra o
   ecrã da chamada antes de o telemóvel confirmar.
6. **Rodapé do teclado.** Está em y=164, a altura onde o texto era cortado noutros
   ecrãs, e mostra a métrica de desenvolvimento "x.x t/c". Depois dos testes do
   teclado, deve mostrar só os caracteres ("12/160") ou nada. O rótulo "Espaco"
   deve passar a "Espaço", se a fonte tiver o "ç" (as outras palavras com "ç" já
   aparecem bem).

### Experiência de utilização (próximas versões)

7. **App Android em português.** Hoje só existe em inglês e russo. Precisa de uma
   nova APK. Com ela, os nomes das opções no relógio ("Text messages"...) também
   passam a português.
8. **Símbolos claros nos recentes,** em vez de `>` `<` `?` `!` (confirmar se a
   fonte do Instinct tem setas).
9. **Teclado com as frases reais do utilizador.** Medir os toques por carácter
   com as mensagens mais escritas, e ajustar o dicionário e os pares de palavras.
10. **Localização mais rápida e com menos bateria:** usar a posição do telemóvel,
    ou ligar o GPS do relógio só uma vez.
11. **Resultado da SMS com menos espera:** sem telemóvel, a falha "Sem ligação"
    demora ~30 s a aparecer (são as repetições do envio).

### Organização do projeto

12. **[feito 1.5.1] Guardar os scripts de teste no repositório.** O build para o Instinct 3
    (árvore `l/` com as alterações locais por cima) e os scripts que controlam o
    simulador (cliques nos botões, capturas de ecrã, fechar a janela "no data
    connection") estão só numa pasta temporária. Devem ir para `WatchApp/Scripts/`.
13. **Apagar o ramo `phase0-own-ids`.** Já está todo no `main`:
    `git branch -d phase0-own-ids` e `git push origin --delete phase0-own-ids`.
14. **Cópia de segurança da chave Android.** Guardar
    `Desktop/Garmin/appleton-comms-release.jks` e `AndroidApp/keystore.properties`
    (tem a palavra-passe) fora deste PC. Sem eles não é possível publicar
    atualizações da APK.

## Como testar

- **Testes unitários:** compilar com `monkeybrains -t` e correr
  `monkeydo.bat <test.prg> instinct3solar45mm /t` (a partir do PowerShell).
  Estão em `WatchApp/source/Tests/`.
- **Ecrãs no simulador:** o teste `MessagingTests.seedUiData` cria contactos,
  mensagens rápidas e a informação da app do telemóvel. Abrir a app em
  `Settings > Glance Launch Mode`, depois DOWN e GPS.
- **No relógio:** ficheiros de instalação em `Desktop/Garmin/Releases/AppletonComms/`.

## Avaliação de 2026-12-16

Revisão de tudo o que está acima, mais o que ainda não estava escrito.

### Estado da lista

Nenhum dos 14 pontos foi feito desde 06/12. Os 3 primeiros foram confirmados no
código: `sendMessage` (`WatchApp/source/BusinessLogic/Messaging.mc:93-98`) ainda
grava antes de enviar, e a memória ainda remove `keys()[0]` (linha 250). Os testes
no relógio (1.5.0 e gestos do teclado) também continuam por fazer.

### Ordem recomendada

1. **Versão 1.5.1, só correções (≈1 h):** pontos 1, 2, 3 e 4. Não mexem no ecrã, e
   os testes unitários que já existem cobrem a memória dos contactos. O ponto 2
   (exportar em `prod`) tem de ser feito antes da próxima submissão à loja, seja qual for.
2. **Testar no relógio** a 1.5.1 junto com os testes da 1.5.0 que faltam. Só depois
   mexer no rodapé do teclado (ponto 6), porque ele depende dessa medição.
3. **Ponto 7 (Android em português).** É o que mais melhora o uso diário, porque o
   resto já está em português. Também é a altura de fazer o ponto 5 (nomes das opções).
4. Arrumar o projeto (pontos 12, 13 e 14). O 14 é o mais urgente: sem a chave
   não há mais atualizações da APK. Leva 5 minutos.

### Pontos novos

15. **Responder a SMS recebidas.** Hoje a app envia SMS, mas não deixa responder a
    uma SMS que chegou. O relógio mostra a notificação, mas a resposta rápida da
    Garmin no Android é limitada. A app do telemóvel podia mandar ao relógio o
    remetente da última SMS recebida, e o menu ganhava "Responder a <nome>". Precisa
    de `RECEIVE_SMS`, que é mais uma permissão sensível. Avaliar se compensa.
16. **Google Play fica fora de questão com estas permissões.** `SEND_SMS`,
    `READ_CALL_LOG` e `CALL_PHONE` só são aceites no Play para apps que são o
    marcador ou a app de SMS por omissão. A distribuição continua por APK assinada.
    A descrição da loja Connect IQ deve explicar onde se obtém a APK e porquê.
17. **Aviso quando a app do telemóvel está desatualizada.** O relógio já recebe a
    informação da app do telemóvel. Se a versão for anterior à 1.3.0, o resultado
    real da SMS não chega. Mostrar "Atualize a app do telemóvel" em vez de esperar
    os ~30 s da falha.
18. **SMS de emergência com localização.** Um atalho no glance (ou o primeiro item
    do menu) que envia a posição a um contacto fixo, com 2 cliques no total. Junta
    os pontos 1.2.0 e 1.5.0 ("Repetir"). Combina com o Socorro Perto, mas as duas
    apps não podem chamar-se uma à outra no Connect IQ, por isso tem de ficar aqui.
19. **Ramo de trabalho.** O `appleton-comms-messages` e o `main` estão iguais. O
    `upstream` (Handsfree) não tem nada novo desde 16/09. Pode trabalhar-se só no
    `main` e apagar também este ramo, quando já não for preciso.

### Dúvidas em aberto

- A 1.5.0 já foi aprovada na loja e instalada no relógio?
- Há interesse em responder a SMS (ponto 15), mesmo com mais uma permissão?

## 2026-12-16: 1.5.1 (segurança do relógio e dos dados)

**Pedido:** fazer as melhorias com cuidado sobretudo com a segurança do relógio e dos dados.

**Verificado:**
- O `keystore.properties` (palavra-passe da chave Android) nunca foi para o git.
- A chave `appleton-comms-release.jks` **está** num commit local: um ponto de restauro de
  uma sessão de agente de 04/12 (`refs/agents/a6076172…/checkpoints/turn/0`, commit
  d6a71980). Não está no GitHub: o `ls-remote` só mostra `main`, o
  `appleton-comms-messages` e as tags, e o `push` normal não envia `refs/agents`. Mas um
  `git push --mirror` publicava-a, e o repositório é público. **Por decidir:** apagar esse
  ponto de restauro (`git update-ref -d refs/agents/a6076172-86d6-4358-9193-3f71f2fedfc6/checkpoints/turn/0`).
- A 1.5.0 da loja levava o grupo "Developer settings" (`traits/dev`, `developerEnabled`),
  porque foi exportada com a configuração local.

**Feito (pontos 1 a 4 e 12):**
1. `sendMessage` envia primeiro e só depois grava. `rememberContact` e `countQuickMessage`
   gravam com `storeMemory` (`try/catch`). Assim, com a memória cheia, nem a SMS nem a
   chamada ficam bloqueadas. A chamada também gravava antes de ligar.
2. O `.iq` da loja usa a configuração prod completa do projeto original (`dist/prod`,
   `prod-lm`, `versioning/prod`): sem logs, sem `testDebug`, sem funções de teste e sem as
   definições de programador. Verificado no pacote: ID `15e9d7bf…` (o da loja do Appleton
   Comms), e o `developerEnabled` desapareceu das definições.
3. A memória guarda a ordem de uso (`[ação, texto, ordem]`) e, acima de 30, sai o contacto
   usado há mais tempo.
4. A chave da memória são os últimos 9 dígitos do número. As entradas da 1.5.0 (número
   tal como vinha) continuam a ser lidas e passam à chave nova quando o contacto é usado.
12. `WatchApp/Scripts/build-instinct.sh`: compila a partir da cópia de trabalho.
    - `.prg`: `build-instinct.sh saída.prg`
    - testes: `build-instinct.sh saída.prg test`, depois `monkeydo … /t`
    - `.iq`: `build-instinct.sh saída.iq`

    A chave vem de `DEVELOPER_KEY` ou de `Desktop/Garmin/developer_key`.

**Testado:** 10/10 testes unitários no simulador, incluindo 3 novos (formatos de número, sai o
usado há mais tempo, entradas da 1.5.0).

**Ficheiros:** `Desktop/Garmin/Releases/AppletonComms/v1.5.1/` (`.iq` para a loja e `.prg`
para instalar por cabo).

**Falta no relógio:** os testes da 1.5.0 que ainda faltavam, mais "Repetir" a partir dos
recentes de um contacto que está nos favoritos. Depois, a tag `v1.5.1`.

### 2026-12-16: chave .jks fora do repositório local

**Decidido:** apagar o ponto de restauro local que continha a chave `.jks` e guardá-la no PC.

**Feito:**
- Verifiquei que o `.jks` do ponto de restauro era o mesmo que o da app (sha256 `0b2c1ddc…`).
- Cópias de segurança em `Desktop/Garmin/Chaves-backup/`: `AppletonComms/` (`.jks` e
  `keystore.properties`), `Garmin-Desktop/` e `Garmin-OneDrive/` (chaves de programador),
  com um `LEIA-ME.txt`.
- Ref apagada (`git update-ref -d refs/agents/…/checkpoints/turn/0`), depois `reflog expire`
  e `gc --prune=now`. O objeto já não existe no repositório. Nunca tinha sido enviado.

**Recomendado:** copiar `Chaves-backup` para fora do PC (pen ou cofre de palavras-passe).
Sem a `.jks` não há atualizações da app Android; sem a `developer_key` não há atualizações
na loja Connect IQ.

### 2026-12-16 (revisão): faltava proteger o teclado

**Encontrado na revisão:** ao carregar em enviar no teclado, a app grava as palavras
aprendidas (`recordWords`) e a contagem de teclas (`saveMetric`) *antes* de enviar. Estas
eram as gravações maiores (até `wordHistoryMaxCount` palavras e pares) e ainda usavam
`Storage.setValue` sem proteção: com a memória cheia, a SMS não saía. O ponto 1 só tinha
tratado a memória dos contactos e das mensagens rápidas.

**Feito:** as 4 gravações passam por `storeMemory` (`try/catch`). 10/10 testes no simulador.
`.iq` e `.prg` da 1.5.1 gerados outra vez em `Desktop/Garmin/Releases/AppletonComms/v1.5.1/`.

**Fica por fazer (baixa prioridade):** as restantes gravações (`CallState`, `HitsCount`,
`OptimisticCallStates`, `TemporalBroadcasting`, contadores de mensagens) continuam sem
`try/catch`. São valores pequenos que se reescrevem, com pouco risco de encher a memória.
