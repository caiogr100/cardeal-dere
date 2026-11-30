# Cria as quatro VMs no VirtualBox. (.\criar-vms.ps1 -Iso C:\caminho\debian-12-netinst.iso)
param([Parameter(Mandatory)][string]$Iso)

$vbox = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
$base = "$env:USERPROFILE\VirtualBox VMs"

function New-cardealVM($nome, $ramMB, $discoGB, $portaSsh) {
    & $vbox createvm --name $nome --ostype Debian_64 --register
    & $vbox modifyvm $nome --memory $ramMB --cpus 1 --nic1 nat
    & $vbox modifyvm $nome --natpf1 "ssh,tcp,127.0.0.1,$portaSsh,,22"
    $vdi = "$base\$nome\$nome.vdi"
    & $vbox createmedium disk --filename $vdi --size ($discoGB * 1024)
    & $vbox storagectl $nome --name SATA --add sata --controller IntelAhci
    & $vbox storageattach $nome --storagectl SATA --port 0 --device 0 --type hdd --medium $vdi
    & $vbox storageattach $nome --storagectl SATA --port 1 --device 0 --type dvddrive --medium $Iso
}

# ram, disco, porta ssh
New-cardealVM gw 1024 8 2201
New-cardealVM ns 1024 10 2202
New-cardealVM srv 1024 10 2203
New-cardealVM cliente 2048 20 2204

# O gw tem uma segunda placa, ligada à rede interna (LAN).
& $vbox modifyvm gw --nic2 intnet --intnet2 cardeal-lan
