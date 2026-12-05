# Configs do Windows

Arquivos de configuração dos apps do Windows. Cada um é **ligado por link simbólico** ao
lugar onde o app procura a config: editar aqui é editar a config em uso, e o que o app
grava (pela interface de configurações, por exemplo) cai direto aqui.

## Links

| App | Arquivo usado pelo app | Arquivo no dotfiles |
|---|---|---|
| GlazeWM | `%USERPROFILE%\.glzr\glazewm\config.yaml` | `glazewm/config.yaml` |
| YASB | `%USERPROFILE%\.config\yasb\config.yaml` | `yasb/config.yaml` |
| YASB | `%USERPROFILE%\.config\yasb\styles.css` | `yasb/styles.css` |
| Windows Terminal | `%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json` | `windowsTerminal/settings.json` |
Os links são por arquivo, não por pasta, para os logs dos apps (`yasb.log`, `errors.log`
do GlazeWM) e o `state.json` do Windows Terminal ficarem fora do repositório.

## Instalação nova do Windows

1. Clone o repositório em `%USERPROFILE%\dotfiles`.
2. Instale os apps (GlazeWM, YASB, Windows Terminal) e abra cada um uma vez, para criarem
   as pastas de config.
3. Rode:

   ```powershell
   pwsh -File $HOME\dotfiles\.scripts\windows\symlinks.ps1
   ```

O script ([`.scripts/windows/symlinks.ps1`](../../.scripts/windows/symlinks.ps1)):

- cria os links da tabela acima; os que já estão certos são pulados;
- se o app tiver criado um arquivo comum no lugar, guarda como `<nome>.antes-do-link`
  antes de trocar pelo link;
- precisa do Modo Desenvolvedor ou de administrador para criar links; sem nenhum dos dois,
  se reabre como admin (um UAC);
- recarrega o GlazeWM se ele estiver aberto.

Para só conferir o estado dos links, sem mudar nada:

```powershell
pwsh -File $HOME\dotfiles\.scripts\windows\symlinks.ps1 -Verificar
```

## Adicionar um app novo

1. Mova a config do app para uma pasta aqui (`.config/Windows/<app>/`).
2. Acrescente a linha em `$Links` no `symlinks.ps1` e na tabela acima.
3. Rode o `symlinks.ps1`.

## Fora dos links

- **Perfil do PowerShell**: fica em `Documentos\PowerShell` dentro do OneDrive, que já
  sincroniza; não é link.
- **Tema do Gruvbox** (Zebar, `%USERPROFILE%\.glzr\zebar\gruvbox`) e o estado do
  `tema.ps1` (`%LOCALAPPDATA%\tema`): locais, fora do repositório.
- **WezTerm** (`.config/wezterm`): desinstalado em 05/12/2026, trocado pelo Windows
  Terminal. A config ficou no repositório só como referência e não é ligada.
