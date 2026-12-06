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

1. **Gravar a memória só depois de enviar.** Hoje a app grava a memória do
   contacto e a contagem das mensagens rápidas *antes* de enviar a SMS. Se essa
   gravação falhar (por exemplo, com o Storage cheio), a SMS não é enviada.
   Correção: enviar primeiro e gravar depois, protegido com `try/catch`
   (`sendMessage` em `Messaging.mc`).
2. **Exportar o `.iq` da loja em modo "prod".** O `.iq` é exportado com
   `jungle/versioning/local.jungle`. Com ele ficam ativos alguns logs
   (`testDebug = true`) e as funções auxiliares dos testes. Correção: usar
   `jungle/versioning/prod.jungle` no export. Isto já afetava as versões anteriores.

### Prioridade média

3. **O limite de 30 contactos apaga um ao acaso.** A memória dos contactos remove
   `keys()[0]` quando passa de 30. Num dicionário essa ordem é arbitrária, por isso
   pode sair o contacto mais usado. Correção: guardar a ordem de uso e remover o
   mais antigo.
4. **O mesmo contacto com dois formatos de número.** A memória usa o número tal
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

12. **Guardar os scripts de teste no repositório.** O build para o Instinct 3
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
