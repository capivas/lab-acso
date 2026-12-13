param([switch]$Instalar, [switch]$Janela)

Set-Location -LiteralPath $PSScriptRoot

$QEMU = "C:\Program Files\qemu"
$DISCO = "ubuntu.qcow2"
$ISO = "ubuntu-server.iso"
$RAM = if ($Instalar) { "2G" } else { "1G" }

if (-not (Test-Path $DISCO)) {
	& "$QEMU\qemu-img.exe" create -f qcow2 $DISCO 40G
}

$vm = @(
	"-name", "lab-acso",
	"-accel", "tcg,thread=multi,tb-size=256",
	"-cpu", "max",
	"-smp", "2",
	"-m", $RAM,
	"-drive", "file=$DISCO,if=virtio,format=qcow2",
	"-nic", "user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:2222-:22"
)
if ($Instalar) { $vm += @("-cdrom", $ISO, "-boot", "d") }
elseif (-not $Janela) { $vm += @("-display", "none") }

& "$QEMU\qemu-system-x86_64.exe" @vm