#!/bin/sh
# Instala as extensões e liga as configs do VSCodium às dos dotfiles com symlinks:
# ~/.config/VSCodium/User/{settings,keybindings}.json -> ~/dotfiles/.config/codium/

if ! command -v codium >/dev/null 2>&1; then
  echo "VSCodium não instalado!"
  exit 1
fi

DOTS="$HOME/dotfiles/.config/codium"
USER_DIR="$HOME/.config/VSCodium/User"
mkdir -p "$USER_DIR"

echo "Instalando extensões..."
xargs -L 1 codium --install-extension < "$DOTS/extensions_list.txt"

for f in settings.json keybindings.json; do
  # guarda um arquivo de verdade que já exista (não um link) antes de trocar pelo link
  if [ -f "$USER_DIR/$f" ] && [ ! -L "$USER_DIR/$f" ]; then
    mv "$USER_DIR/$f" "$USER_DIR/$f.bak"
  fi
  ln -sfn "$DOTS/$f" "$USER_DIR/$f"
done

echo "Configurações instaladas!"
