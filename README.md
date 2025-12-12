# LocalLink 🔗

Um aplicativo nativo para macOS (menu bar) que permite expor serviços locais para a internet através de túneis SSH Remote Forward.

## 🎯 O que faz

LocalLink funciona como um **ngrok self-hosted**. Ele cria túneis SSH do tipo Remote Forward (`ssh -R`) para expor portas locais (como um servidor de desenvolvimento) através de um servidor remoto.

```
[Seu Mac :3000] ─────SSH────▶ [Servidor :80] ◀──── [Internet]
```

## ✨ Funcionalidades

- 📍 **Menu bar app** - Roda discretamente na barra de menu do macOS
- 🔍 **Detecção automática** - Escaneia portas locais em uso (Node, Python, etc.)
- 🚇 **Túneis Remote Forward** - Expõe serviços locais via SSH
- 💾 **Persistência** - Salva configurações em `~/.locallink/`
- 🔔 **Notificações** - Avisa quando túneis conectam/desconectam
- 🚀 **Auto-start** - Pode iniciar com o macOS
- 🎨 **UI moderna** - Design limpo com SwiftUI

## 📁 Estrutura do Projeto

```
LocalLink/
├── LocalLink.xcodeproj/           # Projeto Xcode
└── LocalLink/
    ├── LocalLinkApp.swift         # Entry point + Menu Bar (NSStatusItem)
    ├── LocalLink.entitlements     # Permissões (network, files)
    ├── Models/
    │   ├── Server.swift           # Modelo de servidor SSH
    │   ├── Tunnel.swift           # Modelo de túnel (porta local → remota)
    │   └── LocalService.swift     # Serviço local detectado
    ├── Managers/
    │   ├── AppState.swift         # Estado global (ObservableObject)
    │   ├── SSHTunnelManager.swift # Gerencia processos SSH
    │   ├── PortScanner.swift      # Detecta portas com lsof
    │   └── PersistenceManager.swift # Salva/carrega JSON
    ├── Views/
    │   ├── MenuBarView.swift      # UI principal do popover
    │   ├── ServerFormView.swift   # Formulário de servidor
    │   ├── TunnelFormView.swift   # Formulário de túnel
    │   └── PreferencesView.swift  # Preferências
    └── Resources/
        └── Assets.xcassets/       # Ícones e cores
```

## 🛠️ Tecnologias

| Componente | Tecnologia |
|------------|------------|
| UI | SwiftUI |
| Menu Bar | NSStatusItem + NSPopover |
| SSH | `/usr/bin/ssh` (binário do sistema) |
| Persistência | JSON em `~/.locallink/` |
| Scan de portas | `lsof -iTCP -sTCP:LISTEN` |
| Auto-start | SMAppService |

## 🚀 Como Executar

### Requisitos

- macOS 13.0+ (Ventura ou superior)
- Xcode 15+

### Compilar e Executar

```bash
cd /Users/willians/proxy/LocalLink

# Aceitar licença do Xcode (se necessário)
sudo xcodebuild -license

# Inicializar Xcode (se necessário)
xcodebuild -runFirstLaunch

# Compilar em Debug
xcodebuild -scheme LocalLink -configuration Debug build

# Executar
open ~/Library/Developer/Xcode/DerivedData/LocalLink-*/Build/Products/Debug/LocalLink.app
```

### Instalar em /Applications

```bash
# Compilar em Release
xcodebuild -scheme LocalLink -configuration Release build

# Copiar para Applications
cp -R ~/Library/Developer/Xcode/DerivedData/LocalLink-*/Build/Products/Release/LocalLink.app /Applications/

# Executar
open /Applications/LocalLink.app
```

## 📖 Como Usar

1. **Adicionar Servidor**: Clique no ícone 🔗 → "Adicionar" → "Novo Servidor"
   - Preencha: nome, host, usuário, chave SSH

2. **Criar Túnel**: 
   - Opção A: Clique em um serviço detectado → escolha servidor
   - Opção B: "Adicionar" → "Novo Túnel"

3. **Gerenciar Túneis**: 
   - ▶️ Play/Pause para iniciar/parar
   - ⋯ Menu para excluir

## ⚙️ Configuração do Servidor

O servidor SSH precisa permitir Remote Forward:

```bash
# /etc/ssh/sshd_config
GatewayPorts yes
```

Depois: `sudo systemctl restart sshd`

## 💾 Dados

Configurações salvas em:
```
~/.locallink/servers.json    # Servidores
~/.locallink/tunnels.json    # Túneis
```

Preferências em `UserDefaults`.

## 🔧 Arquitetura

```
┌─────────────────────────────────────────────────────────┐
│                    LocalLinkApp                         │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐  │
│  │ AppDelegate │──│  AppState   │──│ SSHTunnelManager│  │
│  │ (NSStatus   │  │ (Published  │  │ (Process spawn) │  │
│  │  Item)      │  │  state)     │  │                 │  │
│  └─────────────┘  └─────────────┘  └─────────────────┘  │
│         │               │                   │           │
│         ▼               ▼                   ▼           │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐  │
│  │ MenuBarView │  │ Persistence │  │   PortScanner   │  │
│  │ (SwiftUI)   │  │ Manager     │  │   (lsof)        │  │
│  └─────────────┘  └─────────────┘  └─────────────────┘  │
└─────────────────────────────────────────────────────────┘
```

## 🐛 Debug

Ver logs no Console.app ou:
```bash
log stream --predicate 'process == "LocalLink"' --level debug
```

## 📝 Notas de Implementação

- **SSH via Process**: Usa o binário `/usr/bin/ssh` do sistema, respeitando `~/.ssh/config`
- **Template Icon**: Ícone usa `isTemplate = true` para adaptar ao tema do menu bar
- **Sandbox desabilitado**: Necessário para executar subprocessos SSH
- **Port scan**: Usa `lsof` com filtro para portas ≥ 1024

## 🔮 Possíveis Melhorias Futuras

- [ ] Suporte a autenticação por senha
- [ ] Múltiplas chaves SSH por servidor
- [ ] Logs de conexão detalhados
- [ ] Atalhos de teclado globais
- [ ] Widget para Control Center
- [ ] Distribuição via Homebrew Cask
