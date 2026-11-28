#!/bin/sh
# Script de testes
# Na VM cliente, repete os testes da seção 4 do relatório 
# e mostra OK ou FALHOU em cada um.

SENHA="${SENHA:-cardeal}"
TAG="teste-$(date +%H%M%S)"
OK=0
FALHA=0

passou() { OK=$((OK + 1)); printf '  [ OK ]     %s\n' "$1"; }
falhou() { FALHA=$((FALHA + 1)); printf '  [FALHOU]   %s  (obtido: %s)\n' "$1" "$2"; }
# Teste, valor obtido, valor esperado
igual() { if [ "$2" = "$3" ]; then passou "$1"; else falhou "$1" "$2"; fi; }
# Teste, texto obtido, trecho que deve aparecer
contem() { case "$2" in *"$3"*) passou "$1" ;; *) falhou "$1" "$(printf '%s' "$2" | tr '\n' ' ' | cut -c1-80)" ;; esac; }

echo "== DHCP"
IP=$(ip -4 -o addr show scope global | awk '{print $4}' | head -1)
case "$IP" in
    192.168.10.1[0-9][0-9]/24|192.168.10.200/24) passou "endereço na faixa dinâmica ($IP)" ;;
    *) falhou "endereço na faixa dinâmica .100-.200" "$IP" ;;
esac
igual "rota padrão via gw" "$(ip route show default | awk '{print $3}' | head -1)" "192.168.10.1"
contem "DNS recebido por DHCP" "$(grep nameserver /etc/resolv.conf)" "192.168.10.10"

echo "== DNS (BIND9 na ns)"
igual "www.cardeal.local"   "$(dig +short www.cardeal.local)"   "192.168.10.20"
igual "mail.cardeal.local"  "$(dig +short mail.cardeal.local)"  "192.168.10.20"
igual "files.cardeal.local" "$(dig +short files.cardeal.local)" "192.168.10.10"
igual "registro MX"         "$(dig +short cardeal.local MX)"    "10 mail.cardeal.local."
igual "zona reversa .20"    "$(dig +short -x 192.168.10.20)"    "srv.cardeal.local."
contem "resposta autoritativa (flag aa)" "$(dig www.cardeal.local | grep flags)" " aa"
contem "nsswitch usa o DNS para .local" "$(getent hosts www.cardeal.local)" "192.168.10.20"
R=$(dig +short ufpel.edu.br | tail -1)
if [ -n "$R" ]; then passou "nome externo pelo forwarder (ufpel.edu.br = $R)"; else falhou "nome externo pelo forwarder" "vazio"; fi

echo "== Gateway e NAT"
if ping -c 2 -W 3 8.8.8.8 >/dev/null 2>&1; then passou "ping 8.8.8.8"; else falhou "ping 8.8.8.8" "sem resposta"; fi
if ping -c 2 -W 3 google.com >/dev/null 2>&1; then passou "ping google.com"; else falhou "ping google.com" "sem resposta"; fi

echo "== Web (Apache na srv)"
igual "HTTP 200 em www.cardeal.local" "$(curl -s -o /dev/null -w '%{http_code}' http://www.cardeal.local/)" "200"
contem "título da página" "$(curl -s http://www.cardeal.local/)" "<title>Cardeal Ltda</title>"

echo "== Arquivos (Samba na ns)"
ARQ=$(mktemp)
echo "arquivo de teste $TAG" > "$ARQ"
contem "enviar e listar arquivo em //files.cardeal.local/publico" \
    "$(smbclient //files.cardeal.local/publico -U "ana%$SENHA" -c "put $ARQ $TAG.txt; ls" 2>&1)" "$TAG.txt"
rm -f "$ARQ"

echo "== E-mail (Postfix e Dovecot na srv)"
contem "envio SMTP ana -> bruno" \
    "$(swaks --server mail.cardeal.local --from ana@cardeal.local --to bruno@cardeal.local \
        --header "Subject: $TAG" --body "mensagem de teste automatico" 2>&1)" "250 2.0.0 Ok: queued"
sleep 2
R=$(curl -s --user "bruno:$SENHA" imap://mail.cardeal.local/INBOX -X "SEARCH SUBJECT $TAG")
case "$R" in
    *"SEARCH "[0-9]*) passou "mensagem chegou na caixa do bruno (IMAP)" ;;
    *) falhou "mensagem chegou na caixa do bruno (IMAP)" "$R" ;;
esac
R=$(curl -s --user "bruno:$SENHA" pop3://mail.cardeal.local/)
if [ -n "$R" ]; then passou "listagem POP3 ($(echo "$R" | wc -l) mensagens)"; else falhou "listagem POP3" "vazio"; fi

echo
echo "Resultado: $OK OK, $FALHA falharam."
[ "$FALHA" -eq 0 ]
