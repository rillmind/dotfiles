#!/bin/bash

. ~/.scripts/linux/clean/colors.sh

# Apaga as pastas target/ (binários e artefatos de compilação do cargo) dos projetos em ~/dev.
# Só entra na conta a pasta que tem o CACHEDIR.TAG criado pelo cargo: o target/ do Maven e
# outras pastas com esse nome ficam intactas. O próximo `cargo build` recompila do zero.
DEV="${DEV_DIR:-$HOME/dev}"

echo -e "${AMARELO}Passo 4.1: Limpeza dos binários do Cargo em ${DEV/#$HOME/\~}${NC}"

if [ ! -d "$DEV" ]; then
    echo "Pasta $DEV não existe, nada a limpar."
    exit 0
fi

total=0
while IFS= read -r -d '' tag; do
    grep -q 'created by cargo' "$tag" 2>/dev/null || continue
    alvo=$(dirname "$tag")
    kb=$(du -sk "$alvo" 2>/dev/null | cut -f1)
    total=$((total + ${kb:-0}))
    echo -e "${VERDE}>> $(du -sh "$alvo" 2>/dev/null | cut -f1)\t${alvo/#$HOME/\~}${NC}"
    rm -rf "$alvo"
done < <(find "$DEV" \( -name node_modules -o -name .git \) -prune -o -name CACHEDIR.TAG -type f -print0 2>/dev/null)

if [ "$total" -eq 0 ]; then
    echo "Nenhuma pasta target/ do cargo encontrada."
else
    echo -e "\nLiberados $(numfmt --to=iec --from-unit=1024 "$total")."
fi

echo -e "\n${AMARELO}Limpeza dos binários do Cargo concluída!${NC}"
echo -e "${CIANO}-----------------------------------------------------${NC}\n"
