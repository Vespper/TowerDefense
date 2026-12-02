#!/usr/bin/env bash
# Joue une partie automatique par mode de difficulté, avec et sans « rush », en parallèle.
# N'affiche que les lignes « Résultat ». À lancer après un changement d'équilibrage.
# Usage : tools/balance.sh [modes=« 0 1 2 »]
source "$(dirname "$0")/_godot.sh"
modes="${1:-0 1 2}"
tmp="$(mktemp -d)"
for m in $modes; do
	for style in normal rush; do
		extra=("mode=$m")
		[[ "$style" == rush ]] && extra+=(rush)
		("$GODOT" --headless --path . --fixed-fps 60 -s res://tests/test_game.gd -- "${extra[@]}" 2>&1 \
			| grep -E 'Résultat|SCRIPT ERROR|Parse Error' | sed "s/^/[$style] /" > "$tmp/$m-$style.txt") &
	done
done
wait
cat "$tmp"/*.txt
rm -rf "$tmp"
