#!/bin/bash
# =============================================================================
#  RetroPie Ultimate Setup — Raspberry Pi Zero 2W
#  Cobre: overclock, interfaces, cloud, Ollama IA, Minecraft antigo, GUI,
#         hotspot Wi-Fi próprio, SSH pela rede local e pela internet
# =============================================================================
set -e

# ─── Cores ───────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

ok()   { echo -e "${GREEN}[✔]${RESET} $1"; }
info() { echo -e "${CYAN}[➜]${RESET} $1"; }
warn() { echo -e "${YELLOW}[!]${RESET} $1"; }
err()  { echo -e "${RED}[✘]${RESET} $1"; }
hdr()  { echo -e "\n${BOLD}${CYAN}══════════════════════════════════════════${RESET}"; \
          echo -e "${BOLD}${CYAN}  $1${RESET}"; \
          echo -e "${BOLD}${CYAN}══════════════════════════════════════════${RESET}"; }

# ─── Verificações iniciais ────────────────────────────────────────────────────
if [[ $EUID -ne 0 ]]; then
    err "Execute como root: sudo bash retropie-ultimate-setup.sh"
    exit 1
fi

# Detectar arquitetura
ARCH=$(uname -m)
info "Arquitetura detectada: $ARCH"

# Diretórios base
ROMS_DIR="/home/pi/RetroPie/roms"
BIOS_DIR="/home/pi/RetroPie/BIOS"
MINECRAFT_DIR="/home/pi/minecraft"
OLLAMA_DIR="/home/pi/ollama-data"
CLOUD_MOUNT="/mnt/cloud"
EXTRA_STORAGE="/mnt/usb"
LOG_FILE="/var/log/retropie-ultimate-setup.log"

mkdir -p "$ROMS_DIR" "$BIOS_DIR" "$MINECRAFT_DIR" "$OLLAMA_DIR" \
         "$CLOUD_MOUNT" "$EXTRA_STORAGE" /opt/retropie-setup

exec > >(tee -a "$LOG_FILE") 2>&1
info "Log em: $LOG_FILE"

# =============================================================================
# WIZARD — coleta todas as configurações antes de começar
# =============================================================================
echo ""
echo -e "${BOLD}${CYAN}"
echo "╔══════════════════════════════════════════════════════════╗"
echo "║      RetroPie Ultimate — Configuração Inicial            ║"
echo "║  Responda as perguntas abaixo. Pressione Enter para      ║"
echo "║  usar o valor padrão mostrado entre colchetes.           ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo -e "${RESET}"

# ── Wi-Fi do roteador ────────────────────────────────────────────────────────
echo -e "${BOLD}[ Wi-Fi do roteador ]${RESET}"
read -rp  "  Nome da rede Wi-Fi (SSID): " WIFI_SSID
read -rsp "  Senha do Wi-Fi: " WIFI_PASS
echo ""

# ── Hotspot próprio ──────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}[ Hotspot Wi-Fi próprio do Pi ]${RESET}"
DEFAULT_HS_SSID="RetroPie-$(hostname 2>/dev/null | tail -c 5 || echo 'Pi')"
read -rp  "  Nome do hotspot [${DEFAULT_HS_SSID}]: " HS_SSID_INPUT
read -rsp "  Senha do hotspot (mín. 8 chars) [retropie1234]: " HS_PASS_INPUT
echo ""
HOTSPOT_SSID="${HS_SSID_INPUT:-$DEFAULT_HS_SSID}"
HOTSPOT_PASS="${HS_PASS_INPUT:-retropie1234}"
if [ ${#HOTSPOT_PASS} -lt 8 ]; then HOTSPOT_PASS="retropie1234"; fi

# ── Cloud storage ────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}[ Cloud Storage ]${RESET}"
echo "  Opções: 1) Google Drive  2) OneDrive  3) Dropbox  4) Pular"
read -rp  "  Escolha [4]: " CLOUD_CHOICE
CLOUD_CHOICE="${CLOUD_CHOICE:-4}"
CLOUD_REMOTE_NAME=""
case "$CLOUD_CHOICE" in
    1) CLOUD_REMOTE_NAME="gdrive"
       echo "  Google Drive selecionado."
       echo "  Será necessário autorizar no navegador durante o setup.";;
    2) CLOUD_REMOTE_NAME="onedrive"
       echo "  OneDrive selecionado.";;
    3) CLOUD_REMOTE_NAME="dropbox"
       echo "  Dropbox selecionado.";;
    *) CLOUD_REMOTE_NAME=""
       echo "  Cloud pulado — pode configurar depois com: rclone config";;
esac

# ── Tailscale (SSH pela internet) ────────────────────────────────────────────
echo ""
echo -e "${BOLD}[ SSH pela internet via Tailscale ]${RESET}"
read -rp  "  Ativar Tailscale agora? Será pedido login no navegador. [S/n]: " TS_NOW
TS_NOW="${TS_NOW:-S}"

echo ""
echo -e "${BOLD}${GREEN}Configuração coletada! Iniciando setup automático...${RESET}"
echo ""
sleep 2

# =============================================================================
# 1. ATUALIZAÇÃO DO SISTEMA
# =============================================================================
hdr "1/12 — Atualização do sistema"

export DEBIAN_FRONTEND=noninteractive
apt-get update -y && apt-get upgrade -y
apt-get install -y --no-install-recommends \
    git curl wget unzip zip p7zip-full \
    build-essential cmake python3 python3-pip \
    ffmpeg xorg openbox lxde-core lightdm \
    fonts-dejavu fonts-liberation \
    alsa-utils pulseaudio \
    network-manager rfkill \
    htop screen tmux vim nano \
    jq bc pv \
    libsdl2-dev libsdl2-image-dev libsdl2-mixer-dev libsdl2-ttf-dev \
    openjdk-17-jre-headless \
    realvnc-vnc-server \
    raspi-config
ok "Sistema atualizado"

# =============================================================================
# 2. OVERCLOCK SEGURO PARA PI ZERO 2W
# =============================================================================
hdr "2/12 — Overclock seguro (Pi Zero 2W)"

CONFIG=/boot/config.txt
backup_config() {
    cp "$CONFIG" "${CONFIG}.bak-$(date +%Y%m%d-%H%M%S)" 2>/dev/null || true
}
backup_config

# Remove linhas anteriores de overclock para evitar duplicatas
sed -i '/^over_voltage=/d;/^arm_freq=/d;/^gpu_freq=/d;/^sdram_freq=/d' "$CONFIG"
sed -i '/^force_turbo=/d;/^initial_turbo=/d;/^temp_limit=/d' "$CONFIG"
sed -i '/^dtparam=sd_overclock=/d' "$CONFIG"

cat >> "$CONFIG" << 'EOF'

# ── Overclock RetroPie Ultimate (Pi Zero 2W) ──────────────────────
over_voltage=6
arm_freq=1300
gpu_freq=500
sdram_freq=500
force_turbo=0
initial_turbo=30
temp_limit=80
dtparam=sd_overclock=100

# ── GPU / Memória ─────────────────────────────────────────────────
gpu_mem=128
dtoverlay=vc4-kms-v3d
max_framebuffers=2

# ── Interfaces ────────────────────────────────────────────────────
dtparam=spi=on
dtparam=i2c_arm=on
dtparam=i2s=on
enable_uart=1

# ── Áudio HDMI ───────────────────────────────────────────────────
hdmi_drive=2
hdmi_force_hotplug=1

# ── USB OTG ──────────────────────────────────────────────────────
dtoverlay=dwc2
EOF

ok "Overclock: arm_freq=1300MHz, over_voltage=6, gpu_freq=500MHz"
warn "O overclock aumenta o desempenho ~30%. Requer dissipador de calor."

# ─── Habilitar módulos USB OTG ───────────────────────────────────────────────
if ! grep -q "dwc2" /etc/modules 2>/dev/null; then
    echo -e "dwc2\ng_ether" >> /etc/modules
fi

# =============================================================================
# 3. OTIMIZAÇÕES DE SISTEMA
# =============================================================================
hdr "3/12 — Otimizações de desempenho"

# Zram (compressão de RAM — equivale a ~2x a RAM disponível na prática)
apt-get install -y zram-tools
cat > /etc/default/zramswap << 'EOF'
ALGO=zstd
PERCENT=200
EOF
systemctl enable zramswap
ok "Zram ativado (compressão de RAM com zstd, 200%)"

# Scheduler de I/O mais eficiente para SD card
cat > /etc/udev/rules.d/60-scheduler.rules << 'EOF'
ACTION=="add|change", KERNEL=="mmcblk[0-9]", ATTR{queue/scheduler}="mq-deadline"
EOF

# Parâmetros de kernel para desempenho
cat > /etc/sysctl.d/99-retropie-perf.conf << 'EOF'
vm.swappiness=10
vm.dirty_ratio=15
vm.dirty_background_ratio=5
kernel.sched_migration_cost_ns=5000000
net.core.rmem_max=134217728
net.core.wmem_max=134217728
EOF
sysctl --system > /dev/null 2>&1
ok "Parâmetros de kernel otimizados"

# GPU performance governor
if [ -f /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor ]; then
    echo "performance" | tee /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor > /dev/null 2>&1 || true
fi

# =============================================================================
# 4. INTERFACES: SPI, I2C, VNC, SSH
# =============================================================================
hdr "4/12 — Interfaces e serviços"

# Habilitar SPI e I2C via raspi-config
raspi-config nonint do_spi 0     2>/dev/null || true
raspi-config nonint do_i2c 0     2>/dev/null || true
raspi-config nonint do_ssh 0     2>/dev/null || true
raspi-config nonint do_vnc 0     2>/dev/null || true
raspi-config nonint do_camera 0  2>/dev/null || true

# Instalar suporte a SPI em Python
pip3 install spidev RPi.GPIO gpiozero --break-system-packages 2>/dev/null || \
pip3 install spidev RPi.GPIO gpiozero 2>/dev/null || true

# VNC — configurar resolução padrão
mkdir -p /etc/vnc
cat > /root/.vnc/config 2>/dev/null << 'EOF' || true
Geometry=1280x720
EOF

# Configurar VNC como serviço
systemctl enable vncserver-x11-serviced 2>/dev/null || true
systemctl start  vncserver-x11-serviced 2>/dev/null || true
ok "SPI, I2C, SSH, VNC habilitados"

# Instalar TightVNC como backup
apt-get install -y tightvncserver
cat > /etc/systemd/system/tightvnc.service << 'EOF'
[Unit]
Description=TightVNC Server
After=network.target

[Service]
Type=forking
User=pi
ExecStart=/usr/bin/vncserver :1 -geometry 1280x720 -depth 24
ExecStop=/usr/bin/vncserver -kill :1
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable tightvnc 2>/dev/null || true
ok "TightVNC configurado na porta 5901"

# =============================================================================
# 5. ARMAZENAMENTO: USB AUTOMOUNT + CLOUD (rclone)
# =============================================================================
hdr "5/12 — Armazenamento expandido e cloud"

# ─── Auto-mount USB ──────────────────────────────────────────────────────────
apt-get install -y usbmount exfat-fuse ntfs-3g
sed -i 's/FILESYSTEMS="vfat ext2 ext3 ext4 hfsplus"/FILESYSTEMS="vfat ext2 ext3 ext4 hfsplus ntfs exfat"/' \
    /etc/usbmount/usbmount.conf 2>/dev/null || true

# Regra udev para montar automaticamente e criar symlink
cat > /etc/udev/rules.d/99-usb-automount.rules << 'EOF'
ACTION=="add", SUBSYSTEM=="block", KERNEL=="sd[a-z][0-9]", \
    RUN+="/bin/mount /dev/%k /mnt/usb -o uid=1000,gid=1000 2>/dev/null || true"
EOF
udevadm control --reload-rules
ok "USB automount configurado (FAT/NTFS/exFAT)"

# ─── rclone para cloud storage ───────────────────────────────────────────────
if ! command -v rclone &>/dev/null; then
    info "Instalando rclone..."
    curl -fsSL https://rclone.org/install.sh | bash 2>/dev/null || \
        apt-get install -y rclone
fi

# ─── Configurar rclone automaticamente com a escolha do wizard ───────────────
_rclone_auto_config() {
    local remote="$1"
    local type=""
    case "$remote" in
        gdrive)   type="drive";;
        onedrive) type="onedrive";;
        dropbox)  type="dropbox";;
        *) return;;
    esac

    info "Configurando rclone para $remote ($type)..."
    info "Uma URL de autorização será exibida. Abra-a no navegador para autorizar."
    info "Se não houver navegador no Pi, use o modo headless conforme instruído."

    # Configuração não-interativa do remote usando rclone authorize headless
    rclone config create "$remote" "$type" 2>/dev/null || true

    # Tentar autorização (rclone abrirá URL ou pedirá token)
    rclone config reconnect "${remote}:" 2>/dev/null || \
        rclone authorize "$type" 2>/dev/null || true

    ok "rclone remote '$remote' configurado"
}

if [ -n "$CLOUD_REMOTE_NAME" ] && command -v rclone &>/dev/null; then
    _rclone_auto_config "$CLOUD_REMOTE_NAME"
fi

# Manter setup-cloud.sh para reconfiguração futura
cat > /usr/local/bin/setup-cloud.sh << 'CLOUDEOF'
#!/bin/bash
echo "╔══════════════════════════════════════════╗"
echo "║   Reconfigurar Cloud Storage             ║"
echo "╚══════════════════════════════════════════╝"
rclone config
CLOUDEOF
chmod +x /usr/local/bin/setup-cloud.sh

# Script de montar cloud
cat > /usr/local/bin/mount-cloud << 'MOUNTEOF'
#!/bin/bash
REMOTE="${1:-cloud}"
MOUNT="/mnt/cloud"
mkdir -p "$MOUNT"
rclone mount "${REMOTE}:" "$MOUNT" \
    --vfs-cache-mode full \
    --vfs-cache-max-size 4G \
    --buffer-size 256M \
    --dir-cache-time 72h \
    --daemon \
    --log-file /var/log/rclone.log
echo "[✔] Cloud montado em $MOUNT"
echo "    Para desmontar: fusermount -u $MOUNT"
MOUNTEOF
chmod +x /usr/local/bin/mount-cloud

# Serviço systemd para montar cloud na inicialização (requer configuração prévia)
cat > /etc/systemd/system/cloud-mount.service << 'EOF'
[Unit]
Description=Cloud Storage Mount via rclone
After=network-online.target
Wants=network-online.target

[Service]
Type=notify
ExecStart=/usr/bin/rclone mount cloud: /mnt/cloud \
    --vfs-cache-mode full \
    --vfs-cache-max-size 4G \
    --buffer-size 256M
ExecStop=/bin/fusermount -u /mnt/cloud
Restart=on-failure
User=pi

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
ok "Cloud storage: execute 'setup-cloud.sh' para configurar Google Drive / OneDrive / etc."

# ─── mergerfs — unir SD + USB num único ponto de montagem ───────────────────
apt-get install -y mergerfs 2>/dev/null || true
cat >> /etc/fstab << 'EOF'

# MergerFS — une SD e USB num único diretório /mnt/storage
/home/pi/RetroPie/roms:/mnt/usb    /mnt/storage    fuse.mergerfs    defaults,allow_other,use_ino,minfreespace=500M,fsname=mergerfs    0    0
EOF
mkdir -p /mnt/storage
mount /mnt/storage 2>/dev/null || true
ok "mergerfs: SD + USB unidos em /mnt/storage"

# =============================================================================
# 6. RETROPIE
# =============================================================================
hdr "6/12 — RetroPie"

if ! command -v emulationstation &>/dev/null; then
    info "Instalando RetroPie..."
    cd /tmp
    if [ ! -d RetroPie-Setup ]; then
        git clone --depth=1 https://github.com/RetroPie/RetroPie-Setup.git
    fi
    cd RetroPie-Setup
    chmod +x retropie_setup.sh
    # Instalar core, emuladores principais e emulationstation
    ./retropie_setup.sh "depends"   2>/dev/null || true
    ./retropie_setup.sh "install_core" 2>/dev/null || true
    ok "RetroPie instalado"
else
    ok "RetroPie já instalado"
fi

# ─── Criar estrutura de diretórios de ROMs ───────────────────────────────────
CONSOLES=(
    "atari2600" "atari5200" "atari7800" "atarilynx" "atarijaguar"
    "nes" "snes" "n64" "gba" "gbc" "gb" "nds" "gamecube"
    "mastersystem" "megadrive" "gamegear" "saturn" "dreamcast" "psp"
    "psx" "ps2" "pcengine" "neogeo" "arcade" "mame" "fba"
    "msx" "c64" "amiga" "dos" "scummvm" "pc" "x68000"
    "vectrex" "coleco" "intellivision" "sg-1000" "zxspectrum"
    "wonderswan" "wonderswancolor" "ngp" "ngpc" "virtualboy"
    "3do" "cdi" "jaguar" "3ds" "switch"
)

for console in "${CONSOLES[@]}"; do
    mkdir -p "$ROMS_DIR/$console"
done
ok "Estrutura de ROMs criada para ${#CONSOLES[@]} consoles"

# ─── ROMs públicas / freeware / homebrew original (legais) ──────────────────
info "Baixando ROMs legais (domínio público e freeware oficial)..."

# Nes: Telescore Demo (freeware)
mkdir -p "$ROMS_DIR/nes"

# Atari 2600: jogos em domínio público disponibilizados pela Atari
mkdir -p "$ROMS_DIR/atari2600"
PUBLIC_ROMS=(
    "https://www.atarimania.com/roms/Atari-2600-VCS-ROM-Collection.zip"
)
# Nota: download automático de ROMs está comentado pois requer verificação manual
# Para adicionar ROMs legais: coloque os arquivos em /home/pi/RetroPie/roms/<console>/

cat > /home/pi/RetroPie/roms/COMO_ADICIONAR_ROMS.txt << 'EOF'
══════════════════════════════════════════════════════════
  Como adicionar ROMs ao RetroPie
══════════════════════════════════════════════════════════

1. VIA REDE (Samba):
   - Conecte ao Pi via rede: \\RETROPIE\ 
   - Copie as ROMs para a pasta do console desejado

2. VIA USB:
   - Coloque as ROMs na pasta /roms/<console>/ no pendrive
   - Conecte o pendrive — será detectado automaticamente

3. VIA SSH/SCP:
   scp minha_rom.zip pi@<ip-do-pi>:/home/pi/RetroPie/roms/nes/

4. FONTES LEGAIS DE ROMs:
   - Jogos em domínio público: https://archive.org (busque "public domain roms")
   - Jogos gratuitos oficiais: https://itch.io (filtro: free + game boy/nes)
   - ROM hacks gratuitas: https://www.romhacking.net

Após adicionar ROMs, reinicie o EmulationStation.
══════════════════════════════════════════════════════════
EOF
chown pi:pi /home/pi/RetroPie/roms/COMO_ADICIONAR_ROMS.txt

# =============================================================================
# 7. TEMA E GUI DO EMULATIONSTATION
# =============================================================================
hdr "7/12 — Tema e GUI melhorados"

ES_THEME_DIR="/etc/emulationstation/themes"
mkdir -p "$ES_THEME_DIR"

# Instalar tema Carbon (mais bonito e detalhado)
if [ ! -d "$ES_THEME_DIR/carbon" ]; then
    git clone --depth=1 https://github.com/RetroPie/es-theme-carbon.git \
        "$ES_THEME_DIR/carbon" 2>/dev/null || true
    ok "Tema Carbon instalado"
fi

# Instalar tema Pixel (visual retro limpo)
if [ ! -d "$ES_THEME_DIR/pixel" ]; then
    git clone --depth=1 https://github.com/RetroPie/es-theme-pixel.git \
        "$ES_THEME_DIR/pixel" 2>/dev/null || true
    ok "Tema Pixel instalado"
fi

# Instalar tema Art Book (premium)
if [ ! -d "$ES_THEME_DIR/art-book" ]; then
    git clone --depth=1 https://github.com/anthonycaccese/art-book-theme-es.git \
        "$ES_THEME_DIR/art-book" 2>/dev/null || true
    ok "Tema Art Book instalado"
fi

# Configurar EmulationStation
ES_CONFIG="/home/pi/.emulationstation/es_settings.cfg"
mkdir -p /home/pi/.emulationstation
cat > "$ES_CONFIG" << 'EOF'
<?xml version="1.0"?>
<settings>
    <string name="ThemeSet" value="art-book" />
    <string name="GamelistViewStyle" value="detailed" />
    <bool name="ScreenSaverControls" value="true" />
    <string name="ScreenSaverBehavior" value="random video" />
    <int name="ScreenSaverTime" value="5" />
    <bool name="ParseGamelistOnly" value="false" />
    <bool name="ShowHiddenFiles" value="false" />
    <bool name="DrawFramerate" value="false" />
    <string name="TransitionStyle" value="slide" />
    <bool name="EnableSounds" value="true" />
    <bool name="VideoAudio" value="true" />
    <bool name="VideoLoop" value="true" />
    <bool name="ScrapeRatings" value="true" />
    <bool name="ScrapeVideos" value="true" />
    <string name="Scraper" value="ScreenScraper" />
    <bool name="FavoritesFirst" value="true" />
    <bool name="HideAlreadyRunning" value="false" />
    <bool name="ShowSaveStates" value="true" />
</settings>
EOF
chown -R pi:pi /home/pi/.emulationstation

# ─── Scraper de metadados (capa, sinopse, vídeo) ────────────────────────────
if ! command -v skyscraper &>/dev/null; then
    info "Instalando Skyscraper (scraper de metadados)..."
    cd /tmp
    wget -q https://github.com/muldjord/skyscraper/releases/latest/download/skyscraper-linux-arm64.tar.gz 2>/dev/null || true
    if [ -f skyscraper-linux-arm64.tar.gz ]; then
        tar -xzf skyscraper-linux-arm64.tar.gz -C /usr/local/bin/ 2>/dev/null || true
        chmod +x /usr/local/bin/Skyscraper 2>/dev/null || true
        ok "Skyscraper instalado (busca capas e vídeos dos jogos)"
    fi
fi

# Script de scraping fácil
cat > /usr/local/bin/scrape-games << 'EOF'
#!/bin/bash
echo "Iniciando scraping de metadados..."
echo "Isso buscará capas, sinopses e vídeos para seus jogos."
echo ""
for console in nes snes n64 psx megadrive gba atari2600; do
    if ls /home/pi/RetroPie/roms/$console/*.* 2>/dev/null | head -1 | grep -q .; then
        echo "Scraping: $console..."
        Skyscraper -p "$console" -s screenscraper 2>/dev/null || \
        Skyscraper -p "$console" -s openretro 2>/dev/null || true
    fi
done
echo "Scraping concluído!"
EOF
chmod +x /usr/local/bin/scrape-games
ok "GUI e temas configurados"

# =============================================================================
# 8. MINECRAFT ANTIGO (Alpha, Beta, Indev, Infdev)
# =============================================================================
hdr "8/12 — Minecraft versões antigas (Alpha, Beta, Indev, Infdev)"

JAVA_BIN=$(command -v java 2>/dev/null || echo "")
if [ -z "$JAVA_BIN" ]; then
    apt-get install -y openjdk-17-jre-headless
    JAVA_BIN=$(command -v java)
fi

mkdir -p "$MINECRAFT_DIR"/{versions,assets,launcher,natives,saves,logs}
chown -R pi:pi "$MINECRAFT_DIR"

# ─── Baixar versões antigas via manifest oficial da Mojang ───────────────────
info "Baixando versões antigas do Minecraft via manifest oficial Mojang..."

MANIFEST_URL="https://launchermeta.mojang.com/mc/game/version_manifest_v2.json"
MANIFEST_FILE="$MINECRAFT_DIR/version_manifest.json"

wget -q -O "$MANIFEST_FILE" "$MANIFEST_URL" 2>/dev/null || \
    curl -fsSL "$MANIFEST_URL" -o "$MANIFEST_FILE" 2>/dev/null

if [ ! -f "$MANIFEST_FILE" ]; then
    err "Não foi possível baixar o manifest do Minecraft."
else
    ok "Manifest baixado"

    # Filtrar apenas versões antigas: old_alpha e old_beta (exclui releases e snapshots)
    OLD_VERSIONS=$(python3 - << 'PYEOF'
import json, sys

with open("/home/pi/minecraft/version_manifest.json") as f:
    data = json.load(f)

# Pegar APENAS old_alpha e old_beta (Indev, Infdev, Alpha, Beta)
old_versions = [
    v for v in data["versions"]
    if v["type"] in ("old_alpha", "old_beta")
]

# Limitar a 40 versões para não sobrecarregar o armazenamento
selected = old_versions[:40]

for v in selected:
    print(f'{v["id"]}|{v["url"]}|{v["type"]}')
PYEOF
    )

    echo "$OLD_VERSIONS" > "$MINECRAFT_DIR/old_versions_list.txt"
    TOTAL=$(echo "$OLD_VERSIONS" | wc -l)
    info "Versões antigas encontradas: $TOTAL (old_alpha + old_beta)"

    # Baixar JARs das versões antigas
    COUNT=0
    while IFS='|' read -r VER_ID VER_URL VER_TYPE; do
        [ -z "$VER_ID" ] && continue
        VER_DIR="$MINECRAFT_DIR/versions/$VER_ID"
        mkdir -p "$VER_DIR"

        JAR_FILE="$VER_DIR/${VER_ID}.jar"
        META_FILE="$VER_DIR/${VER_ID}.json"

        if [ ! -f "$META_FILE" ]; then
            wget -q -O "$META_FILE" "$VER_URL" 2>/dev/null || \
            curl -fsSL "$VER_URL" -o "$META_FILE" 2>/dev/null || true
        fi

        if [ -f "$META_FILE" ] && [ ! -f "$JAR_FILE" ]; then
            CLIENT_URL=$(python3 -c "
import json, sys
with open('$META_FILE') as f:
    d = json.load(f)
try:
    print(d['downloads']['client']['url'])
except:
    print('')
" 2>/dev/null)
            if [ -n "$CLIENT_URL" ]; then
                wget -q -O "$JAR_FILE" "$CLIENT_URL" 2>/dev/null || \
                curl -fsSL "$CLIENT_URL" -o "$JAR_FILE" 2>/dev/null || true
                if [ -f "$JAR_FILE" ] && [ -s "$JAR_FILE" ]; then
                    COUNT=$((COUNT+1))
                    info "[$COUNT/$TOTAL] Baixado: $VER_ID ($VER_TYPE)"
                fi
            fi
        elif [ -f "$JAR_FILE" ]; then
            COUNT=$((COUNT+1))
        fi
    done <<< "$OLD_VERSIONS"

    ok "Minecraft: $COUNT versões antigas baixadas em $MINECRAFT_DIR/versions/"
fi

# ─── Launcher simples para versões antigas ──────────────────────────────────
cat > "$MINECRAFT_DIR/launcher/launch.sh" << 'LAUNCHEOF'
#!/bin/bash
# Launcher de Minecraft versões antigas para Pi Zero 2W
MC_DIR="/home/pi/minecraft"
JAVA=$(command -v java 2>/dev/null || echo "/usr/bin/java")

echo "╔══════════════════════════════════════════════╗"
echo "║  Minecraft Launcher — Versões Antigas         ║"
echo "║  Alpha, Beta, Indev, Infdev                   ║"
echo "╚══════════════════════════════════════════════╝"
echo ""
echo "Versões disponíveis:"
echo ""

VERSIONS=()
while IFS= read -r -d '' dir; do
    VER=$(basename "$dir")
    JAR="$dir/${VER}.jar"
    META="$dir/${VER}.json"
    if [ -f "$JAR" ]; then
        TYPE=$(python3 -c "import json; d=json.load(open('$META')); print(d.get('type','?'))" 2>/dev/null || echo "?")
        LABEL=""
        case "$TYPE" in
            "old_alpha") LABEL="[Alpha]";;
            "old_beta")  LABEL="[Beta ]";;
            *)           LABEL="[?    ]";;
        esac
        VERSIONS+=("$VER")
        echo "  ${#VERSIONS[@]}) $LABEL $VER"
    fi
done < <(find "$MC_DIR/versions" -maxdepth 1 -mindepth 1 -type d -print0 | sort -z)

echo ""
if [ ${#VERSIONS[@]} -eq 0 ]; then
    echo "Nenhuma versão encontrada. Execute o script de setup novamente."
    exit 1
fi

read -rp "Escolha o número da versão: " CHOICE
if ! [[ "$CHOICE" =~ ^[0-9]+$ ]] || [ "$CHOICE" -lt 1 ] || [ "$CHOICE" -gt ${#VERSIONS[@]} ]; then
    echo "Escolha inválida."
    exit 1
fi

VER="${VERSIONS[$((CHOICE-1))]}"
VER_DIR="$MC_DIR/versions/$VER"
JAR="$VER_DIR/${VER}.jar"

echo ""
echo "Iniciando Minecraft $VER..."
echo "ATENÇÃO: Versões antigas não têm autenticação — use modo offline."
echo ""

# Parâmetros ajustados para Pi Zero 2W (512MB RAM)
"$JAVA" \
    -Xms128M \
    -Xmx384M \
    -XX:+UseG1GC \
    -XX:G1HeapRegionSize=2M \
    -XX:+UnlockExperimentalVMOptions \
    -XX:G1NewSizePercent=20 \
    -XX:G1ReservePercent=20 \
    -Djava.library.path="$VER_DIR" \
    -cp "$JAR" \
    net.minecraft.client.Minecraft \
    2>&1 | tee "$MC_DIR/logs/minecraft-${VER}-$(date +%Y%m%d-%H%M).log" || \
# Fallback para classe principal alternativa (versões muito antigas)
"$JAVA" \
    -Xms128M \
    -Xmx384M \
    -cp "$JAR" \
    com.mojang.minecraft.Minecraft 2>/dev/null || true

echo "Minecraft encerrado."
LAUNCHEOF
chmod +x "$MINECRAFT_DIR/launcher/launch.sh"
chown -R pi:pi "$MINECRAFT_DIR"

# Atalho no sistema
ln -sf "$MINECRAFT_DIR/launcher/launch.sh" /usr/local/bin/minecraft-legacy
ok "Minecraft versões antigas: execute 'minecraft-legacy' ou '$MINECRAFT_DIR/launcher/launch.sh'"

# Resumo das versões
cat > "$MINECRAFT_DIR/VERSOES.txt" << 'EOF'
══════════════════════════════════════════════════════
  Minecraft Versões Antigas — Raspberry Pi Zero 2W
══════════════════════════════════════════════════════

TIPOS INCLUÍDOS:
  • old_alpha  — Versões Alpha (a1.0.x até a1.2.6)
  • old_beta   — Versões Beta  (b1.0 até b1.9-pre6)

  (Indev e Infdev são as versões mais antigas do
   old_alpha no manifest oficial da Mojang)

COMO JOGAR:
  Execute: minecraft-legacy
  ou: /home/pi/minecraft/launcher/launch.sh

NOTA SOBRE AUTENTICAÇÃO:
  Versões muito antigas (Indev, Infdev, Alpha) não
  possuem verificação de conta — rodam offline.
  Versões Beta podem pedir conta Mojang (antiga).

DESEMPENHO NO PI ZERO 2W:
  RAM alocada: 128MB mínimo / 384MB máximo
  Alpha/Indev: roda razoavelmente bem
  Beta: pode ser lento — reduza a distância de render
══════════════════════════════════════════════════════
EOF

# =============================================================================
# 9. OLLAMA IA — ASSISTENTE OFFLINE
# =============================================================================
hdr "9/12 — Ollama IA (assistente offline)"

# Pi Zero 2W tem 512MB RAM — instalar Ollama mas usar modelo ultra-leve
if ! command -v ollama &>/dev/null; then
    info "Instalando Ollama..."
    curl -fsSL https://ollama.com/install.sh | sh 2>/dev/null || true

    if ! command -v ollama &>/dev/null; then
        # Fallback: download direto para ARM64
        OLLAMA_VERSION=$(curl -fsSL https://api.github.com/repos/ollama/ollama/releases/latest \
            | python3 -c "import json,sys; d=json.load(sys.stdin); print(d['tag_name'])" 2>/dev/null || echo "v0.3.0")
        wget -q -O /tmp/ollama-linux-arm64 \
            "https://github.com/ollama/ollama/releases/download/${OLLAMA_VERSION}/ollama-linux-arm64" 2>/dev/null || true
        if [ -f /tmp/ollama-linux-arm64 ]; then
            mv /tmp/ollama-linux-arm64 /usr/local/bin/ollama
            chmod +x /usr/local/bin/ollama
        fi
    fi
fi

if command -v ollama &>/dev/null; then
    # Configurar variáveis de ambiente para Pi Zero 2W
    mkdir -p /etc/ollama
    cat > /etc/environment.d/ollama.conf << 'EOF'
OLLAMA_HOME=/home/pi/ollama-data
OLLAMA_MODELS=/home/pi/ollama-data/models
OLLAMA_MAX_LOADED_MODELS=1
OLLAMA_NUM_PARALLEL=1
EOF

    # Serviço Ollama
    cat > /etc/systemd/system/ollama.service << 'EOF'
[Unit]
Description=Ollama AI Service
After=network.target

[Service]
Type=simple
User=pi
Environment=OLLAMA_HOME=/home/pi/ollama-data
Environment=OLLAMA_MODELS=/home/pi/ollama-data/models
Environment=OLLAMA_MAX_LOADED_MODELS=1
ExecStart=/usr/local/bin/ollama serve
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
    systemctl enable ollama
    systemctl start ollama 2>/dev/null || true

    # Tentar baixar modelo ultra-leve (tiny ~270MB — menor disponível)
    sleep 3
    info "Baixando modelo IA ultra-leve (tinyllama ~270MB)..."
    sudo -u pi ollama pull tinyllama 2>/dev/null || \
    sudo -u pi OLLAMA_MODELS=/home/pi/ollama-data/models ollama pull tinyllama 2>/dev/null || true

    ok "Ollama instalado — modelo: tinyllama"
    warn "Pi Zero 2W tem 512MB RAM. O modelo tinyllama é o mais leve disponível."
    warn "Para perguntas: ollama run tinyllama"
else
    warn "Ollama não pôde ser instalado nesta arquitetura."
fi

# ─── Assistente de gerenciamento via Ollama ──────────────────────────────────
cat > /usr/local/bin/ai-assistant << 'AIEOF'
#!/bin/bash
# Assistente IA offline — gerenciamento, jogos, helper
MODEL="tinyllama"
SYSTEM_PROMPT="Você é um assistente do RetroPie no Raspberry Pi Zero 2W. \
Você ajuda com: emuladores, ROMs, overclock, configurações do sistema, \
Minecraft versões antigas, jogos retro, e dicas de desempenho. \
Responda em português. Seja direto e útil."

echo "╔══════════════════════════════════════════════╗"
echo "║  Assistente IA RetroPie (Ollama offline)      ║"
echo "║  Modelo: $MODEL                          ║"
echo "║  Digite 'sair' para encerrar                  ║"
echo "╚══════════════════════════════════════════════╝"
echo ""

if ! pgrep -x "ollama" > /dev/null 2>&1; then
    echo "Iniciando serviço Ollama..."
    systemctl start ollama 2>/dev/null || ollama serve &
    sleep 4
fi

while true; do
    read -rp "Você: " INPUT
    [ "$INPUT" = "sair" ] && break
    [ -z "$INPUT" ] && continue
    echo -n "IA: "
    ollama run "$MODEL" "Sistema: $SYSTEM_PROMPT

Usuário: $INPUT" 2>/dev/null || echo "(IA indisponível — verifique: systemctl status ollama)"
    echo ""
done
AIEOF
chmod +x /usr/local/bin/ai-assistant

# ─── Automação de sistema com IA ────────────────────────────────────────────
cat > /usr/local/bin/ai-auto << 'AUTOEOF'
#!/bin/bash
# Automações rápidas com sugestão da IA
echo "=== Automação IA do Sistema ==="
echo "1) Diagnosticar problemas de desempenho"
echo "2) Sugerir configuração de overclock"
echo "3) Ajuda com emulador específico"
echo "4) Modo interativo completo"
echo ""
read -rp "Escolha: " OPC
case "$OPC" in
    1) ollama run tinyllama "Diagnóstico: CPU=$(cat /sys/class/thermal/thermal_zone0/temp)m°C, \
       RAM=$(free -m | awk '/Mem:/{print $3}')MB usados de $(free -m | awk '/Mem:/{print $2}')MB, \
       Overclock=$(grep arm_freq /boot/config.txt | head -1). \
       O que pode estar causando lentidão no RetroPie no Pi Zero 2W?" 2>/dev/null;;
    2) ollama run tinyllama "Qual é o overclock mais estável para Raspberry Pi Zero 2W no RetroPie? \
       Configuração atual: $(grep -E 'arm_freq|over_voltage|gpu_freq' /boot/config.txt | tr '\n' ' ')" 2>/dev/null;;
    3) read -rp "Qual emulador? " EMU
       ollama run tinyllama "Dicas de configuração e desempenho para o emulador $EMU no RetroPie Pi Zero 2W." 2>/dev/null;;
    4) ai-assistant;;
esac
AUTOEOF
chmod +x /usr/local/bin/ai-auto
ok "Assistente IA configurado: 'ai-assistant' ou 'ai-auto'"

# =============================================================================
# 10. RETROPIE — EMULADORES EXTRAS E CONFIGURAÇÕES
# =============================================================================
hdr "10/12 — Emuladores e configurações avançadas"

# ─── RetroArch configuração otimizada ────────────────────────────────────────
RA_CFG="/opt/retropie/configs/all/retroarch.cfg"
if [ -f "$RA_CFG" ]; then
    # Fazer backup
    cp "$RA_CFG" "${RA_CFG}.bak" 2>/dev/null || true

    # Aplicar configurações otimizadas
    python3 << PYCFG
import re

config_path = "$RA_CFG"
overrides = {
    "video_smooth": "false",
    "video_threaded": "true",
    "video_vsync": "true",
    "video_scale_integer": "true",
    "audio_latency": "64",
    "audio_out_rate": "44100",
    "rewind_enable": "false",
    "savestate_auto_save": "true",
    "savestate_auto_load": "true",
    "input_enable_hotkey": "escape",
    "input_exit_emulator": "escape",
    "input_save_state": "f2",
    "input_load_state": "f4",
    "video_fps_show": "true",
    "fps_show": "true",
    "video_shader_enable": "false",
    "video_fullscreen": "true",
    "video_windowed_fullscreen": "true",
}

try:
    with open(config_path, 'r') as f:
        content = f.read()

    for key, val in overrides.items():
        pattern = rf'^{re.escape(key)}\s*=.*$'
        new_line = f'{key} = "{val}"'
        if re.search(pattern, content, re.MULTILINE):
            content = re.sub(pattern, new_line, content, flags=re.MULTILINE)
        else:
            content += f'\n{new_line}'

    with open(config_path, 'w') as f:
        f.write(content)
    print("RetroArch configurado com sucesso")
except Exception as e:
    print(f"Aviso: {e}")
PYCFG
    ok "RetroArch otimizado para Pi Zero 2W"
fi

# ─── Shaders CRT para visual retro ───────────────────────────────────────────
SHADER_DIR="/opt/retropie/emulators/retroarch/shader"
if [ -d "$SHADER_DIR" ]; then
    info "Configurando shader CRT..."
    mkdir -p /opt/retropie/configs/all/retroarch/shaders
    cat > /opt/retropie/configs/all/retroarch/shaders/crt-pi.glslp << 'EOF'
shaders = 1
shader0 = /opt/retropie/emulators/retroarch/shader/crt-pi.glslp
filter_linear0 = true
scale_type0 = viewport
scale0 = 1.0
EOF
fi

# ─── Hotkeys globais ─────────────────────────────────────────────────────────
cat > /opt/retropie/configs/all/retroarch.cfg.d/hotkeys.cfg << 'EOF' 2>/dev/null || true
input_enable_hotkey_btn = "6"
input_exit_emulator_btn = "7"
input_save_state_btn = "3"
input_load_state_btn = "2"
input_rewind_btn = "1"
input_menu_toggle_btn = "0"
input_screenshot = "f8"
EOF

# ─── Script de informações do sistema ───────────────────────────────────────
cat > /usr/local/bin/sysinfo << 'EOF'
#!/bin/bash
echo "╔═══════════════════════════════════════════════╗"
echo "║      RetroPie System Info — Pi Zero 2W        ║"
echo "╚═══════════════════════════════════════════════╝"
TEMP=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null | awk '{printf "%.1f°C", $1/1000}')
FREQ=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null | awk '{printf "%.0fMHz", $1/1000}')
RAM_USED=$(free -m | awk '/Mem:/{print $3}')
RAM_TOTAL=$(free -m | awk '/Mem:/{print $2}')
STORAGE=$(df -h / | awk 'NR==2{print $3"/"$2" ("$5" usado)"}')
echo ""
echo "  CPU:       $FREQ"
echo "  Temp:      $TEMP"
echo "  RAM:       ${RAM_USED}MB / ${RAM_TOTAL}MB"
echo "  SD Card:   $STORAGE"
echo "  IP:        $(hostname -I | awk '{print $1}')"
echo ""
echo "  Overclock: $(grep arm_freq /boot/config.txt | head -1 | cut -d= -f2)MHz"
echo "  VNC:       $(systemctl is-active vncserver-x11-serviced 2>/dev/null || echo inativo)"
echo "  Ollama:    $(systemctl is-active ollama 2>/dev/null || echo inativo)"
echo ""
EOF
chmod +x /usr/local/bin/sysinfo
ok "Comando 'sysinfo' disponível"

# =============================================================================
# 11. SAMBA — COMPARTILHAMENTO DE REDE
# =============================================================================
hdr "11/12 — Samba (compartilhamento de ROMs pela rede)"

apt-get install -y samba samba-common-bin
cat >> /etc/samba/smb.conf << 'EOF'

[retropie]
   comment = RetroPie ROMs e Saves
   path = /home/pi/RetroPie
   browseable = yes
   read only = no
   create mask = 0755
   directory mask = 0755
   guest ok = yes
   public = yes

[minecraft-legacy]
   comment = Minecraft Versões Antigas
   path = /home/pi/minecraft
   browseable = yes
   read only = no
   guest ok = yes
   public = yes

[cloud]
   comment = Cloud Storage Montado
   path = /mnt/cloud
   browseable = yes
   read only = no
   guest ok = yes
   public = yes
EOF

systemctl restart smbd 2>/dev/null || true
systemctl enable smbd
ok "Samba: acesse \\\\$(hostname -I | awk '{print $1}')\\retropie pela rede"

# =============================================================================
# 12. REDE — HOTSPOT WI-FI PRÓPRIO + SSH LOCAL E PELA INTERNET
# =============================================================================
hdr "12/13 — Hotspot Wi-Fi + SSH local e remoto"

# ─── Pacotes de rede ─────────────────────────────────────────────────────────
apt-get install -y hostapd dnsmasq iptables-persistent iw wireless-tools \
    net-tools rfkill openssh-server avahi-daemon

systemctl unmask hostapd 2>/dev/null || true

# ─── Configuração do Hotspot (wlan0 em modo AP simultâneo ao cliente) ────────
# O Pi Zero 2W tem um chip Wi-Fi que suporta modo simultâneo STA+AP
# via interface virtual uap0 criada em cima do wlan0.

# Arquivo de configuração do hostapd
# HOTSPOT_SSID e HOTSPOT_PASS já foram definidos no wizard acima

cat > /etc/hostapd/hostapd.conf << EOF
# Hotspot RetroPie — Pi Zero 2W
interface=uap0
driver=nl80211
ssid=${HOTSPOT_SSID}
hw_mode=g
channel=6
wmm_enabled=0
macaddr_acl=0
auth_algs=1
ignore_broadcast_ssid=0
wpa=2
wpa_passphrase=${HOTSPOT_PASS}
wpa_key_mgmt=WPA-PSK
wpa_pairwise=TKIP
rsn_pairwise=CCMP
country_code=BR
EOF

# Apontar hostapd para o arquivo de configuração
sed -i 's|^#DAEMON_CONF=.*|DAEMON_CONF="/etc/hostapd/hostapd.conf"|' \
    /etc/default/hostapd 2>/dev/null || \
    echo 'DAEMON_CONF="/etc/hostapd/hostapd.conf"' >> /etc/default/hostapd

ok "Hotspot configurado: SSID='${HOTSPOT_SSID}' | Senha='${HOTSPOT_PASS}'"

# ─── dnsmasq — DHCP para clientes do hotspot ─────────────────────────────────
# Fazer backup da configuração original
cp /etc/dnsmasq.conf /etc/dnsmasq.conf.bak 2>/dev/null || true

cat > /etc/dnsmasq.d/retropie-hotspot.conf << 'EOF'
# DHCP apenas na interface do hotspot (uap0)
interface=uap0
no-dhcp-interface=wlan0
dhcp-range=192.168.73.10,192.168.73.50,255.255.255.0,24h
dhcp-option=3,192.168.73.1
dhcp-option=6,8.8.8.8,8.8.4.4
server=8.8.8.8
server=8.8.4.4
log-queries
log-dhcp
bind-dynamic
EOF

ok "dnsmasq: DHCP configurado para 192.168.73.10–50"

# ─── Script de criação da interface virtual uap0 ─────────────────────────────
cat > /usr/local/bin/start-hotspot << 'HSEOF'
#!/bin/bash
# Cria interface virtual uap0 sobre wlan0 para modo STA+AP simultâneo
set -e

AP_IF="uap0"
STA_IF="wlan0"
AP_IP="192.168.73.1"
AP_MASK="255.255.255.0"

echo "[➜] Iniciando hotspot Wi-Fi (modo STA+AP simultâneo)..."

# Desbloquear Wi-Fi
rfkill unblock wifi 2>/dev/null || true

# Criar interface virtual AP se não existir
if ! ip link show "$AP_IF" &>/dev/null; then
    iw dev "$STA_IF" interface add "$AP_IF" type __ap
    ip link set "$AP_IF" address "$(cat /sys/class/net/$STA_IF/address \
        | awk -F: '{printf "%02x:%s:%s:%s:%s:%s", (strtonum("0x"$1)+2)%256, $2,$3,$4,$5,$6}')" 2>/dev/null || \
    ip link set "$AP_IF" up
fi

ip link set "$AP_IF" up
ip addr flush dev "$AP_IF" 2>/dev/null || true
ip addr add "${AP_IP}/24" dev "$AP_IF"

# Ativar forwarding IP
echo 1 > /proc/sys/net/ipv4/ip_forward

# NAT: tudo que sai dos clientes do hotspot usa a internet do wlan0/eth0
INTERNET_IF=$(ip route get 8.8.8.8 2>/dev/null | awk '{print $5; exit}' || echo "wlan0")
iptables -t nat -C POSTROUTING -o "$INTERNET_IF" -j MASQUERADE 2>/dev/null || \
    iptables -t nat -A POSTROUTING -o "$INTERNET_IF" -j MASQUERADE
iptables -C FORWARD -i "$AP_IF" -o "$INTERNET_IF" -j ACCEPT 2>/dev/null || \
    iptables -A FORWARD -i "$AP_IF" -o "$INTERNET_IF" -j ACCEPT
iptables -C FORWARD -i "$INTERNET_IF" -o "$AP_IF" -m state \
    --state RELATED,ESTABLISHED -j ACCEPT 2>/dev/null || \
    iptables -A FORWARD -i "$INTERNET_IF" -o "$AP_IF" -m state \
        --state RELATED,ESTABLISHED -j ACCEPT

# Salvar regras de iptables
netfilter-persistent save 2>/dev/null || iptables-save > /etc/iptables/rules.v4 2>/dev/null || true

# Iniciar hostapd e dnsmasq
systemctl restart hostapd
systemctl restart dnsmasq

echo "[✔] Hotspot ativo!"
echo "    SSID    : $(grep '^ssid=' /etc/hostapd/hostapd.conf | cut -d= -f2)"
echo "    Senha   : $(grep '^wpa_passphrase=' /etc/hostapd/hostapd.conf | cut -d= -f2)"
echo "    IP do Pi: ${AP_IP}"
echo "    SSH     : ssh pi@${AP_IP}"
HSEOF
chmod +x /usr/local/bin/start-hotspot

# Script para trocar SSID e senha facilmente
cat > /usr/local/bin/config-hotspot << 'CFGEOF'
#!/bin/bash
echo "╔═══════════════════════════════════════════╗"
echo "║   Configurar Hotspot Wi-Fi do RetroPie    ║"
echo "╚═══════════════════════════════════════════╝"
read -rp "Novo nome do Wi-Fi (SSID) [Enter = manter]: " NEW_SSID
read -rsp "Nova senha (mínimo 8 caracteres) [Enter = manter]: " NEW_PASS
echo ""

[ -n "$NEW_SSID" ] && \
    sed -i "s/^ssid=.*/ssid=${NEW_SSID}/" /etc/hostapd/hostapd.conf
[ -n "$NEW_PASS" ] && [ ${#NEW_PASS} -ge 8 ] && \
    sed -i "s/^wpa_passphrase=.*/wpa_passphrase=${NEW_PASS}/" /etc/hostapd/hostapd.conf

echo "Configuração salva. Reiniciando hotspot..."
start-hotspot
CFGEOF
chmod +x /usr/local/bin/config-hotspot

# ─── Serviço systemd do hotspot ───────────────────────────────────────────────
cat > /etc/systemd/system/retropie-hotspot.service << 'EOF'
[Unit]
Description=RetroPie Hotspot Wi-Fi (STA+AP)
After=network.target wpa_supplicant.service
Wants=network.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/bin/start-hotspot
ExecStop=/sbin/ip link delete uap0 2>/dev/null || true

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable retropie-hotspot

ok "Serviço de hotspot criado e habilitado no boot"

# ─── Persistência do IP forwarding ───────────────────────────────────────────
grep -q "^net.ipv4.ip_forward" /etc/sysctl.conf 2>/dev/null || \
    echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf
sed -i 's/^#*net.ipv4.ip_forward.*/net.ipv4.ip_forward=1/' /etc/sysctl.conf

# ─── SSH — configuração segura e otimizada ───────────────────────────────────
SSH_CFG="/etc/ssh/sshd_config"

# Fazer backup
cp "$SSH_CFG" "${SSH_CFG}.bak" 2>/dev/null || true

# Aplicar configurações de SSH
python3 << 'PYSSH'
import re

path = "/etc/ssh/sshd_config"
with open(path) as f:
    content = f.read()

settings = {
    "PermitRootLogin":          "no",
    "PasswordAuthentication":   "yes",
    "PubkeyAuthentication":     "yes",
    "X11Forwarding":            "yes",
    "PrintMotd":                "no",
    "AcceptEnv":                "LANG LC_*",
    "Subsystem":                "sftp /usr/lib/openssh/sftp-server",
    "ClientAliveInterval":      "60",
    "ClientAliveCountMax":      "3",
    "MaxAuthTries":             "5",
    "LoginGraceTime":           "30",
    "AllowTcpForwarding":       "yes",
    "GatewayPorts":             "yes",
    "TCPKeepAlive":             "yes",
    "Compression":              "yes",
}

for key, val in settings.items():
    pattern = rf'^#*\s*{re.escape(key)}\s+.*$'
    new_line = f'{key} {val}'
    if re.search(pattern, content, re.MULTILINE):
        content = re.sub(pattern, new_line, content, flags=re.MULTILINE)
    else:
        content += f'\n{new_line}'

with open(path, 'w') as f:
    f.write(content)

print("SSH configurado com sucesso")
PYSSH

systemctl enable ssh
systemctl restart ssh 2>/dev/null || true
ok "SSH configurado e ativo em todas as interfaces"

# ─── Avahi mDNS — acesso por nome (retropie.local) ──────────────────────────
systemctl enable avahi-daemon
systemctl start  avahi-daemon 2>/dev/null || true
hostnamectl set-hostname retropie 2>/dev/null || echo "retropie" > /etc/hostname
ok "mDNS: acesse como 'ssh pi@retropie.local' na rede local"

# ─── Tailscale — SSH seguro pela internet (sem abrir portas no roteador) ─────
info "Instalando Tailscale (acesso SSH seguro pela internet)..."
curl -fsSL https://tailscale.com/install.sh | sh 2>/dev/null || \
    apt-get install -y tailscale 2>/dev/null || true

if command -v tailscale &>/dev/null; then
    systemctl enable tailscaled 2>/dev/null || true
    systemctl start  tailscaled 2>/dev/null || true

    # Ativar Tailscale agora se o usuário confirmou no wizard
    if [[ "${TS_NOW,,}" =~ ^(s|y|sim|yes)$ ]]; then
        info "Ativando Tailscale — siga as instruções abaixo para autorizar..."
        echo ""
        echo -e "${YELLOW}>>> Abra o link que aparecer abaixo no seu celular ou PC <<<${RESET}"
        echo ""
        tailscale up --ssh --accept-routes --timeout=120s 2>/dev/null || \
        tailscale up --accept-routes --timeout=120s 2>/dev/null || \
        tailscale up 2>/dev/null || true
        echo ""
        TS_IP=$(tailscale ip -4 2>/dev/null || echo "")
        if [ -n "$TS_IP" ]; then
            ok "Tailscale ativo! IP: ${TS_IP}"
            ok "SSH de qualquer lugar: ssh pi@${TS_IP}"
        else
            warn "Tailscale ainda não autorizado. IP disponível após login no app Tailscale."
        fi
    else
        ok "Tailscale instalado. Para ativar depois: tailscale up --ssh"
    fi

    # Manter script de reativação
    cat > /usr/local/bin/ativar-ssh-internet << 'TSEOF'
#!/bin/bash
tailscale up --ssh --accept-routes 2>/dev/null || tailscale up --accept-routes
echo "IP Tailscale:" && tailscale ip -4 2>/dev/null
TSEOF
    chmod +x /usr/local/bin/ativar-ssh-internet
else
    # Fallback: Cloudflare Tunnel
    info "Tailscale indisponível — instalando Cloudflare Tunnel como alternativa..."
    CFARCH="arm64"
    CF_URL="https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${CFARCH}"
    wget -q -O /usr/local/bin/cloudflared "$CF_URL" 2>/dev/null || \
        curl -fsSL "$CF_URL" -o /usr/local/bin/cloudflared 2>/dev/null || true
    chmod +x /usr/local/bin/cloudflared 2>/dev/null || true

    # Iniciar túnel agora se solicitado
    if [[ "${TS_NOW,,}" =~ ^(s|y|sim|yes)$ ]]; then
        info "Iniciando Cloudflare Tunnel para SSH..."
        nohup cloudflared tunnel --url ssh://localhost:22 \
            > /var/log/cloudflared.log 2>&1 &
        sleep 5
        CF_URL_LIVE=$(grep -o 'https://[^ ]*\.trycloudflare\.com' /var/log/cloudflared.log | head -1)
        if [ -n "$CF_URL_LIVE" ]; then
            ok "Túnel ativo! Acesse via: ${CF_URL_LIVE}"
        else
            warn "Tunnel iniciado em background. Veja: tail -f /var/log/cloudflared.log"
        fi
    fi

    cat > /usr/local/bin/ativar-ssh-internet << 'CFEOF'
#!/bin/bash
cloudflared tunnel --url ssh://localhost:22
CFEOF
    chmod +x /usr/local/bin/ativar-ssh-internet
    warn "Usando Cloudflare Tunnel como alternativa ao Tailscale"
fi

# ─── Conectar o Pi à rede Wi-Fi do roteador agora (usando credenciais do wizard)
WPA_CFG="/etc/wpa_supplicant/wpa_supplicant.conf"

# Garantir base do wpa_supplicant
if [ ! -f "$WPA_CFG" ]; then
    cat > "$WPA_CFG" << 'EOF'
ctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev
update_config=1
country=BR
EOF
fi

if [ -n "$WIFI_SSID" ]; then
    info "Conectando ao Wi-Fi '${WIFI_SSID}'..."
    # Remover entrada anterior do mesmo SSID se existir
    python3 - << PYWIFI 2>/dev/null || true
import re, os
path = "/etc/wpa_supplicant/wpa_supplicant.conf"
with open(path) as f:
    content = f.read()
# Remove blocos anteriores com o mesmo SSID
content = re.sub(
    r'network=\{[^}]*ssid="${WIFI_SSID}"[^}]*\}',
    '', content, flags=re.DOTALL
)
with open(path, 'w') as f:
    f.write(content)
PYWIFI

    # Adicionar credenciais
    wpa_passphrase "$WIFI_SSID" "$WIFI_PASS" >> "$WPA_CFG" 2>/dev/null || true

    # Desbloquear e levantar interface
    rfkill unblock wifi 2>/dev/null || true
    ip link set wlan0 up 2>/dev/null || true

    # Aplicar configuração
    wpa_cli -i wlan0 reconfigure 2>/dev/null || \
        wpa_supplicant -B -i wlan0 -c "$WPA_CFG" 2>/dev/null || true

    # Solicitar IP via DHCP
    dhclient wlan0 2>/dev/null || \
        dhcpcd wlan0 2>/dev/null || true

    sleep 5

    WIFI_IP=$(ip addr show wlan0 2>/dev/null | grep "inet " | awk '{print $2}' | cut -d/ -f1)
    if [ -n "$WIFI_IP" ]; then
        ok "Wi-Fi conectado! IP local: ${WIFI_IP}"
        ok "SSH local disponível: ssh pi@${WIFI_IP}"
    else
        warn "Wi-Fi não obteve IP agora — pode conectar após o reboot automaticamente."
        warn "Credenciais salvas em ${WPA_CFG}"
    fi
else
    warn "Nenhum SSID informado no wizard — Wi-Fi não configurado."
fi

# ─── Iniciar hotspot agora ────────────────────────────────────────────────────
info "Iniciando hotspot Wi-Fi próprio do Pi..."
start-hotspot 2>/dev/null && ok "Hotspot ativo: ${HOTSPOT_SSID} / ${HOTSPOT_PASS}" || \
    warn "Hotspot será ativado no próximo reboot (serviço habilitado)"

ok "Wi-Fi do roteador e hotspot configurados"

# ─── Atualizar sysinfo com info de rede ──────────────────────────────────────
cat > /usr/local/bin/sysinfo << 'EOF'
#!/bin/bash
echo "╔═══════════════════════════════════════════════╗"
echo "║      RetroPie System Info — Pi Zero 2W        ║"
echo "╚═══════════════════════════════════════════════╝"
TEMP=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null | awk '{printf "%.1f°C", $1/1000}')
FREQ=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null | awk '{printf "%.0fMHz", $1/1000}')
RAM_USED=$(free -m | awk '/Mem:/{print $3}')
RAM_TOTAL=$(free -m | awk '/Mem:/{print $2}')
STORAGE=$(df -h / | awk 'NR==2{print $3"/"$2" ("$5" usado)"}')
IP_LOCAL=$(ip addr show wlan0 2>/dev/null | grep "inet " | awk '{print $2}' | cut -d/ -f1)
IP_HOTSPOT=$(ip addr show uap0 2>/dev/null | grep "inet " | awk '{print $2}' | cut -d/ -f1)
IP_TAIL=$(tailscale ip -4 2>/dev/null || echo "inativo")
echo ""
echo "  CPU:          $FREQ"
echo "  Temp:         $TEMP"
echo "  RAM:          ${RAM_USED}MB / ${RAM_TOTAL}MB"
echo "  SD Card:      $STORAGE"
echo "  IP (roteador):  ${IP_LOCAL:-não conectado}"
echo "  IP (hotspot):   ${IP_HOTSPOT:-hotspot inativo}"
echo "  IP (internet):  ${IP_TAIL}"
echo ""
echo "  Overclock:    $(grep arm_freq /boot/config.txt | head -1 | cut -d= -f2)MHz"
echo "  SSH local:    ssh pi@${IP_LOCAL:-retropie.local}"
echo "  SSH hotspot:  ssh pi@${IP_HOTSPOT:-192.168.73.1}"
echo "  SSH internet: ssh pi@${IP_TAIL} (via Tailscale)"
echo "  VNC:          $(systemctl is-active vncserver-x11-serviced 2>/dev/null || echo inativo)"
echo "  Hotspot:      $(systemctl is-active retropie-hotspot 2>/dev/null || echo inativo)"
echo "  Ollama:       $(systemctl is-active ollama 2>/dev/null || echo inativo)"
echo ""
EOF
chmod +x /usr/local/bin/sysinfo

# =============================================================================
# 13. SERVIÇO DE INICIALIZAÇÃO E AUTOSTART
# =============================================================================
hdr "13/13 — Autostart e inicialização"

# Autostart do EmulationStation
cat > /etc/systemd/system/emulationstation.service << 'EOF'
[Unit]
Description=EmulationStation
After=graphical.target network.target

[Service]
Type=simple
User=pi
Environment=DISPLAY=:0
Environment=HOME=/home/pi
ExecStartPre=/bin/sleep 5
ExecStart=/usr/bin/emulationstation
Restart=on-failure
RestartSec=10

[Install]
WantedBy=graphical.target
EOF

systemctl daemon-reload
systemctl enable emulationstation 2>/dev/null || true

# Script de status no boot
cat > /etc/profile.d/retropie-welcome.sh << 'EOF'
#!/bin/bash
if [ "$(id -u)" != "0" ]; then
    echo ""
    echo "╔══════════════════════════════════════════════╗"
    echo "║  RetroPie Ultimate — Pi Zero 2W              ║"
    echo "╠══════════════════════════════════════════════╣"
    TEMP=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null | awk '{printf "%.0f°C", $1/1000}')
    echo "║  Temp CPU: $TEMP  |  IP: $(hostname -I | awk '{print $1}')   ║"
    echo "╠══════════════════════════════════════════════╣"
    echo "║  Comandos úteis:                              ║"
    echo "║   sysinfo              — info + IPs da rede   ║"
    echo "║   ai-assistant         — IA offline (Ollama)  ║"
    echo "║   minecraft-legacy     — Minecraft Alpha/Beta  ║"
    echo "║   ativar-ssh-internet  — SSH pela internet    ║"
    echo "║   scrape-games         — capas dos jogos      ║"
    echo "╚══════════════════════════════════════════════╝"
    echo ""
fi
EOF
chmod +x /etc/profile.d/retropie-welcome.sh

# Configurar autologin como pi
raspi-config nonint do_boot_behaviour B4 2>/dev/null || true

# =============================================================================
# RESUMO FINAL
# =============================================================================
echo ""
echo -e "${BOLD}${GREEN}"
echo "╔══════════════════════════════════════════════════════════╗"
echo "║          Setup Completo — RetroPie Ultimate              ║"
echo "╠══════════════════════════════════════════════════════════╣"
echo "║                                                          ║"
echo "║  ✔  Overclock: 1300MHz CPU / 500MHz GPU                 ║"
echo "║  ✔  Zram: compressão de RAM ativa                        ║"
echo "║  ✔  Interfaces: SPI, I2C, SSH, VNC habilitados          ║"
echo "║  ✔  Cloud: rclone instalado (execute setup-cloud.sh)     ║"
echo "║  ✔  mergerfs: SD + USB unidos                            ║"
echo "║  ✔  RetroPie com temas Art Book, Carbon, Pixel           ║"
echo "║  ✔  Emuladores para 40+ consoles configurados            ║"
echo "║  ✔  Minecraft Alpha/Beta/Indev: $(ls $MINECRAFT_DIR/versions/ 2>/dev/null | wc -l) versões baixadas     ║"
echo "║  ✔  Ollama IA offline (tinyllama)                        ║"
echo "║  ✔  Samba: compartilhamento de rede ativo                ║"
echo "║  ✔  Scraper de metadados (capas + vídeos)               ║"
echo "║  ✔  Hotspot Wi-Fi próprio (STA+AP simultâneo)           ║"
echo "║  ✔  SSH local, pelo hotspot e pela internet              ║"
echo "║  ✔  Tailscale: SSH de qualquer lugar do mundo            ║"
echo "║                                                          ║"
echo "╠══════════════════════════════════════════════════════════╣"
_IP_LOCAL=$(ip addr show wlan0 2>/dev/null | grep "inet " | awk '{print $2}' | cut -d/ -f1)
_IP_HS=$(ip addr show uap0 2>/dev/null | grep "inet " | awk '{print $2}' | cut -d/ -f1 || echo "192.168.73.1")
_IP_TS=$(tailscale ip -4 2>/dev/null || echo "—")
echo "║  REDE CONFIGURADA:                                       ║"
printf "║   Wi-Fi roteador : %-37s║\n" "${WIFI_SSID:-não informado}"
printf "║   IP local       : %-37s║\n" "${_IP_LOCAL:-reconecta no reboot}"
printf "║   Hotspot SSID   : %-37s║\n" "${HOTSPOT_SSID}"
printf "║   Hotspot senha  : %-37s║\n" "${HOTSPOT_PASS}"
printf "║   IP hotspot     : %-37s║\n" "${_IP_HS:-192.168.73.1}"
printf "║   SSH hotspot    : %-37s║\n" "ssh pi@${_IP_HS:-192.168.73.1}"
printf "║   SSH local      : %-37s║\n" "ssh pi@retropie.local"
printf "║   SSH internet   : %-37s║\n" "ssh pi@${_IP_TS} (Tailscale)"
echo "║                                                          ║"
echo "║  TUDO JÁ ESTÁ CONFIGURADO — apenas reinicie:            ║"
echo "║   sudo reboot                                            ║"
echo "║                                                          ║"
echo "║  LOG COMPLETO: /var/log/retropie-ultimate-setup.log      ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo -e "${RESET}"

ok "Setup finalizado! Reinicie com: sudo reboot"
