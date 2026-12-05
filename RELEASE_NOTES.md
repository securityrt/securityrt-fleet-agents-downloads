# Fleet Agents v0.1.0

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
