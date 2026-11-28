# Cardeal Ltda: infraestrutura de rede

Trabalho de Redes de Computadores (UFPel, 2026/2). A rede interna da Cardeal
Ltda, uma empresa fictícia, roda em quatro máquinas virtuais no VirtualBox com
Debian 12: um gateway, dois servidores e um cliente usado nos testes e nas
capturas.

## Máquinas e endereços

| VM      | IP                              | Serviços                                  |
| ------- | ------------------------------- | ----------------------------------------- |
| gw      | 192.168.10.1                    | gateway com NAT (nftables) e DHCP         |
| ns      | 192.168.10.10                   | DNS (BIND9) e arquivos (Samba)            |
| srv     | 192.168.10.20                   | Web (Apache) e e-mail (Postfix e Dovecot) |
| cliente | 192.168.10.100 a .200, via DHCP | Wireshark, Thunderbird e Firefox          |

Rede: 192.168.10.0/24. Os nomes `www` e `mail` apontam para a srv, e
`files` aponta para a ns. Só o gw tem uma placa em NAT (a WAN); as outras VMs
saem para a internet passando por ele.

## Como montar

1. Instalar o VirtualBox e baixar a ISO netinst do Debian 12.
2. No Windows, rodar `vms\criar-vms.ps1 -Iso caminho\da\iso`. As VMs começam
   com a placa em NAT para conseguir baixar os pacotes.
3. Rodar `vms\instalar-debian.ps1 -Iso caminho\da\iso`, que instala o Debian
   sozinho em cada VM usando as respostas de `vms\preseed.cfg`. O hostname é
   o nome da VM, o domínio é `cardeal.local` e o usuário é `caio`, com senha
   `cardeal` (a mesma do root). Só o cliente leva interface gráfica (XFCE).
4. Em cada VM, clonar este repositório e rodar como root, nesta ordem:
   - gw: `gateway/setup-gateway.sh` e depois `dhcp/setup-dhcp.sh`
   - ns: `samba/setup-samba.sh` e depois `dns/setup-dns.sh`
   - srv: `email/setup-email.sh` e depois `web/setup-web.sh`
   - cliente: `cliente/setup-cliente.sh usuario`
5. Desligar ns, srv e cliente e rodar `vms\ligar-na-lan.ps1`, que passa a
   placa delas para a rede interna `cardeal-lan`.

Para entrar nas VMs a partir do Windows, cada uma tem um redirecionamento
de porta do SSH: `ssh -p 2201 caio@127.0.0.1` (gw), 2202 (ns), 2203 (srv) e
2204 (cliente). Depois do passo 5 só o do gw continua valendo, e as outras
são alcançadas através dele: `ssh -J caio@127.0.0.1:2201 caio@192.168.10.10`.

## Testes

No cliente, já na rede interna, `sh cliente/testar-tudo.sh` repete os testes
da seção 4 do relatório (DHCP, DNS, NAT, Web, Samba e e-mail) e mostra OK ou
FALHOU em cada um.

Os usuários de teste são ana e bruno, com a senha definida pela variável
`SENHA` (`cardeal` por padrão).

## Pastas

Cada pasta de serviço guarda os arquivos de configuração e o script que os
instala. Em `relatorio/` ficam a primeira entrega, com o estudo de
viabilidade, e o relatório final (`relatorio.pdf`, com o texto-fonte em
`relatorio.md`). As capturas do Wireshark feitas no cliente estão em
`wireshark/`: `dhcp.pcapng`, `dns.pcapng`, `http.pcapng` e `email.pcapng`. O
desenho da rede está em `topologia/topologia.png`.

## Autoria

Caio Garcez Ribeiro e Otávio Santos Silva Corrêa
