#!/bin/sh
# settings.json e keybindings.json não precisam de backup: em ~/.config/VSCodium/User eles são links
# para ~/dotfiles/.config/codium (ver Install.sh). Só a lista de extensões é salva aqui.

echo "Salvando a lista de extensões..."
codium --list-extensions > ~/dotfiles/.config/codium/extensions_list.txt
echo "Backup concluído!"
