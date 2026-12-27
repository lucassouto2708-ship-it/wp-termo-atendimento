#!/usr/bin/env bash
# Mantém o projeto do Supabase ativo: abre o site e faz consultas ao banco.
# Só lê: não cria, não altera e não apaga nada.
set -euo pipefail

SITE_URL="${SITE_URL:?Informe o endereço do site em SITE_URL}"
SITE_URL="${SITE_URL%/}"

buscar() {
  curl --fail --silent --show-error --max-time 30 --retry 3 --retry-delay 20 --retry-all-errors "$@"
}

# 1. Abre as páginas do site, como um visitante
buscar -o /dev/null "$SITE_URL/"
buscar -o /dev/null "$SITE_URL/assinar.html"
echo "Site aberto: $SITE_URL"

# 2. Usa o mesmo endereço e a mesma chave pública que o site usa
config="$(buscar "$SITE_URL/js/config.js")"
url="$(sed -n 's/^[[:space:]]*SUPABASE_URL:[[:space:]]*"\([^"]*\)".*/\1/p' <<<"$config")"
chave="$(sed -n 's/^[[:space:]]*SUPABASE_ANON_KEY:[[:space:]]*"\([^"]*\)".*/\1/p' <<<"$config")"
if [[ -z "$url" || -z "$chave" ]]; then
  echo "Não encontrei SUPABASE_URL ou SUPABASE_ANON_KEY em js/config.js" >&2
  exit 1
fi

# 3. Consultas ao banco, as mesmas da página de assinatura, com um link que não existe
consultar() {
  buscar -o /dev/null -X POST "$url/rest/v1/rpc/$1" \
    -H "apikey: $chave" \
    -H "Content-Type: application/json" \
    -d '{"p_token":"00000000-0000-0000-0000-000000000000"}'
  echo "Consulta ao banco OK: $1"
}

for rodada in 1 2 3; do
  consultar termo_para_assinatura
  consultar anexos_para_assinatura
  sleep "${PAUSA:-20}"
done

echo "Pronto: Supabase movimentado em $(date -u '+%d/%m/%Y %H:%M') UTC"
