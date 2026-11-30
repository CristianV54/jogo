#!/bin/bash
# Roda a suíte inteira sem janela, um teste por vez, e sai com 1 se algum falhar.
#   tools/rodar_suite.sh            (todos)
#   tools/rodar_suite.sh teste_mundo teste_caca   (só esses)
# Log de cada teste em tools/capturas/suite/<teste>.log; resumo em tools/capturas/suite/RESUMO.txt
cd "$(dirname "$0")/.." || exit 2
GODOT="${GODOT:-godot}"
SUITE=(teste_missoes teste_cadeia teste_missoes_dados teste_marco3 teste_marco4 teste_marco5 teste_marco6 teste_marco7
	teste_mundo teste_rio teste_medo teste_sono teste_cartaz teste_queda teste_caca teste_solidos teste_simulacao
	teste_rotinas teste_animais_obstaculos teste_fagulha teste_fagulha_ambientes teste_pulo teste_casas
	teste_montaria_dano teste_inventario teste_moveis teste_borda teste_salvar teste_combate teste_forja teste_som
	auditoria_continua auditoria_cercos auditoria_buracos auditoria_logica)
[ $# -gt 0 ] && SUITE=("$@")
OUT=tools/capturas/suite
mkdir -p "$OUT"
: > "$OUT/RESUMO.txt"
falhou=0
for t in "${SUITE[@]}"; do
	[ -f "tools/$t.gd" ] || { echo "$t | NAO EXISTE" | tee -a "$OUT/RESUMO.txt"; falhou=1; continue; }
	ini=$(date +%s)
	timeout 900 "$GODOT" --headless --path . --script "res://tools/$t.gd" > "$OUT/$t.log" 2>&1
	cod=$?
	erros=$(grep -c "SCRIPT ERROR" "$OUT/$t.log")
	[ "$cod" -ne 0 ] || [ "$erros" -ne 0 ] && falhou=1
	estado="PASSOU"; [ "$cod" -ne 0 ] && estado="FALHOU (código $cod)"; [ "$erros" -ne 0 ] && estado="$estado, $erros SCRIPT ERROR"
	echo "$t | $estado | $(( $(date +%s) - ini ))s" | tee -a "$OUT/RESUMO.txt"
done
echo "SUITE $([ $falhou -eq 0 ] && echo 'TUDO PASSOU' || echo 'COM FALHAS')" | tee -a "$OUT/RESUMO.txt"
exit $falhou
