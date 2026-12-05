# SecurityRT Fleet Agents — Downloads

Pacotes públicos dos agentes Windows, Linux e macOS. Este repositório contém
instruções e checksums; os pacotes estão em **Releases**. Os scripts dentro dos
pacotes são legíveis e podem ser baixados sem login.

## Instalar direto pelo terminal

Linux/macOS: requer Python 3.9+, acesso HTTPS e uma sessão de usuário. Execute
sem sudo. O instalador baixa a Release estável mais recente, confere o SHA-256
e instala o serviço usando a conta atual:

```sh
curl -fsSL https://raw.githubusercontent.com/securityrt/securityrt-fleet-agents-downloads/main/install.sh -o /tmp/securityrt-install.sh &&
sh /tmp/securityrt-install.sh --hub-url 'wss://fleet.securityrt.com/api/fleet/ws' --token 'SEU_TOKEN'
```

Também pode usar `SECURITYRT_AGENT_TOKEN` no lugar de `--token`.
Para uma versão específica, acrescente `--release-version v0.1.0`.
No Linux, o serviço precisa de systemd por usuário; no macOS, uma sessão com
LaunchAgent. A instalação permite fechar o terminal. O início automático usa
a sessão do usuário; não é um serviço de sistema antes do login.

Windows: abra PowerShell como Administrador. Baixe e execute o instalador,
conforme a política de execução permitida na sua máquina:

```powershell
$installer = Join-Path $env:TEMP 'SecurityRT-install.ps1'
Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/securityrt/securityrt-fleet-agents-downloads/main/install.ps1' -OutFile $installer
Unblock-File -LiteralPath $installer
& $installer -HubUrl 'wss://fleet.securityrt.com/api/fleet/ws' -Token 'SEU_TOKEN'
```

A tarefa Windows usa o nome `\SecurityRT\FleetAgentPS1` e inicia com janela
oculta. `Unblock-File` não altera a política de execução da máquina. Se scripts
estiverem desabilitados, é necessário permitir sua execução pela política local.
Para fixar a versão no Windows, use `-ReleaseVersion v0.1.0`.
Os instaladores não incluem tokens e não fazem atualizações automáticas.

## Download manual

| Plataforma | Pacote mais recente | Requisito |
| --- | --- | --- |
| Windows | [ZIP](https://github.com/securityrt/securityrt-fleet-agents-downloads/releases/latest/download/Fleet-Agent-PowerShell.zip) | Windows PowerShell 5.1 ou PowerShell 7 |
| Linux/macOS | [tar.gz](https://github.com/securityrt/securityrt-fleet-agents-downloads/releases/latest/download/Fleet-Agent-Linux-macOS.tar.gz) · [ZIP](https://github.com/securityrt/securityrt-fleet-agents-downloads/releases/latest/download/Fleet-Agent-Linux-macOS.zip) | Python 3.9+ |

[SHA-256 dos pacotes](https://github.com/securityrt/securityrt-fleet-agents-downloads/releases/latest/download/SHA256SUMS.txt)

Compare o SHA-256 do arquivo baixado com a entrada correspondente no manifesto.

```powershell
Get-FileHash .\Fleet-Agent-PowerShell.zip -Algorithm SHA256
```

```sh
sha256sum Fleet-Agent-Linux-macOS.tar.gz  # Linux
shasum -a 256 Fleet-Agent-Linux-macOS.tar.gz  # macOS
```

## Windows

Extraia o ZIP e abra PowerShell na pasta `Fleet-Agent-PS1`. Informe seu token:

```powershell
$secure = Read-Host 'Token do hub' -AsSecureString
$credential = New-Object System.Net.NetworkCredential('', $secure)
$env:SECURITYRT_AGENT_TOKEN = $credential.Password
```

Em uma janela como Administrador, na mesma conta:

```powershell
.\Fleet-Agent.ps1 install -HubUrl 'wss://SEU_HUB/api/fleet/ws' -TaskName '\SecurityRT\FleetAgentPS1'
.\Fleet-Agent.ps1 status
```

A tarefa inicia no logon com janela oculta. Consulte `LEIA-ME.txt` para
políticas de execução, configuração, limites e diagnóstico.

## Linux e macOS

Extraia o pacote e abra o terminal na pasta `Fleet-Agent-Unix`. Mantenha o `.sh`
e o `.py` juntos. Execute sem sudo, usando a conta que executará o agente:

```sh
chmod +x fleet-agent.sh
export SECURITYRT_AGENT_TOKEN='SEU_TOKEN'
./fleet-agent.sh install --hub-url 'wss://SEU_HUB/api/fleet/ws'
unset SECURITYRT_AGENT_TOKEN
./fleet-agent.sh status
```

O serviço roda por usuário: systemd no Linux e LaunchAgent no macOS. Pode
fechar o terminal após instalar. Não é uma instalação root antes do login.
Linux sem systemd pode usar a ação `run` ou instalar com `--no-autostart`.

## Remover

Os comandos abaixo usam os caminhos padrão da instalação, inclusive quando
feita pelo instalador do terminal. Para consultar o estado, troque a ação
`uninstall` por `status` e retire a opção de apagar a configuração.

Windows, como Administrador:

```powershell
& "$env:ProgramFiles\SecurityRT Fleet Agent PowerShell\Fleet-Agent.ps1" uninstall -PurgeConfig
```

Linux, com a mesma conta da instalação:

```sh
"${XDG_DATA_HOME:-$HOME/.local/share}/securityrt-fleet-agent/fleet-agent.sh" uninstall --purge-config
```

macOS, com a mesma conta da instalação:

```sh
"$HOME/Library/Application Support/SecurityRT/FleetAgent/fleet-agent.sh" uninstall --purge-config
```

## Identidade e validação

Cada máquina precisa de um `agent_id` exclusivo. Os pacotes não incluem um ID,
um token de hub ou uma configuração instalada. Não distribua esses dados entre
hosts. Registros com prefixo `test-` são testes temporários que desconectam.

Distribuição inicial com validação parcial. Os testes Unix locais incluem
processos e PTY reais e protocolo em memória. A ativação nativa dos serviços,
o handshake TCP/TLS real e a execução em macOS ainda precisam de homologação.
O Windows teve funcionamento manual relatado, sem execução da suíte automática
no ambiente Linux de preparação. Estado incorreto no dashboard segue em análise
separada; esta publicação não modifica o hub.
