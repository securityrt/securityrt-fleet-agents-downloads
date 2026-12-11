# Fleet Agents v0.1.2

O terminal Windows continua por pipes, sem ConPTY. Esta versao usa
powershell.exe -Command com REPL, leitor de entrada UTF-8 explicito e leitura
binaria incremental da saida. Mantem o eco do agente e encaminha o prompt sem
exigir uma quebra de linha. O protocolo e a URL padrao em Base64 permanecem.

Windows/Linux/macOS: mensagens do terminal e ping nao aguardam o termino de
comandos longos. As execucoes continuam sequenciais. A fila pendente e descartada
ao perder a conexao; a execucao ativa e encerrada conforme o gerenciador local.

Validacao local: 29 testes Unix e 26 testes de distribuicao/publicacao simulada.
O teste de regressao do shell durante um comando longo falhou antes da correcao
e passou depois, com PTY real no Linux e WebSocket em memoria. Os testes
PowerShell incluem prompt sem quebra de linha, Unicode e roteamento durante
execucoes, mas nao foram executados neste ambiente. A validacao nativa no Windows
e no macOS, e a confirmacao no host afetado, continuam pendentes.

Requer reinstalacao no alvo. Publicar esta Release nao atualiza hosts existentes.
As versoes anteriores e seus arquivos permanecem disponiveis.

## Versoes anteriores

### Fleet Agents v0.1.1

A URL padrao do hub agora fica em Base64 nos agentes e no instalador Windows.
Ela e decodificada localmente para conectar; o protocolo e o endereco de destino
permanecem iguais. Os comandos de instalacao podem usar somente o token.
Base64 e reversivel, nao e criptografia. Configuracoes locais continuam legiveis.

Parametros para outro hub e configuracoes existentes continuam suportados.
Instalacoes existentes precisam reinstalar para receber os novos scripts.
O inicio automatico continua por usuario; no Windows a tarefa inicia no login,
com janela oculta, e nao reinicia automaticamente apos falha do processo.

Os pacotes nao incluem tokens ou identidades de hosts. Windows/macOS nao foram
executados nativamente no ambiente Linux de preparacao. Os testes locais usam
protocolo em memoria, processos reais e gerenciadores de servicos simulados;
nao houve validacao com o hub de producao.
Passaram 27 testes Unix e 26 testes de distribuicao e publicacao simulada,
incluindo decodificacao do destino e preservacao de configuracoes existentes.

Os pacotes anteriores permanecem publicados; a codificacao desta versao nao
remove o endereco que ja apareceu nas distribuicoes anteriores.

## Historico

### Fleet Agents v0.1.0

Distribuição inicial dos agentes Windows, Linux e macOS, sem alterações na
lógica de execução. O protocolo fleet permanece na versão 1 e a identificação
interna dos agentes permanece 1.0.0; a versão desta distribuição é v0.1.0.

Arquivos de download:
- Fleet-Agent-PowerShell.zip
- Fleet-Agent-Linux-macOS.zip
- Fleet-Agent-Linux-macOS.tar.gz
- SHA256SUMS.txt

Os pacotes contêm somente os agentes, as instruções de uso e checksums.
Nenhum token, agent_id ou configuração de host é distribuído.

Validação: 26 testes Unix locais aprovados, com processos e PTY reais e
transporte WebSocket em memória. O ambiente bloqueou sockets; não houve teste
TCP/TLS real ou conexão com o hub de produção. A ativação de serviços foi
simulada; systemd teve validação estática. macOS ainda não foi executado
nativamente. Windows teve funcionamento manual relatado pelo usuário; a suíte
automatizada de PowerShell não foi executada neste ambiente Linux.

As versões atuais usam início automático por usuário. Windows não possui uma
política de reinício automático da tarefa após falha do processo. Problemas de
status no dashboard são investigados separadamente e não foram alterados aqui.
