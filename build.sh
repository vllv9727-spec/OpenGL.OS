#!/bin/bash
set -e

WORK_DIR="$(pwd)/build_out"
MNT_DIR="$WORK_DIR/mnt"
KVER=$(uname -r)

echo "==> [1/6] Подготовка рабочей директории..."
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$MNT_DIR"

sudo cp /boot/vmlinuz-linux "$WORK_DIR/vmlinuz"
sudo chown "$USER:$USER" "$WORK_DIR/vmlinuz"

truncate -s 3G "$WORK_DIR/disk.img"
mkfs.ext4 -F "$WORK_DIR/disk.img" >/dev/null
sudo mount -o loop "$WORK_DIR/disk.img" "$MNT_DIR"
trap 'sudo umount "$MNT_DIR" 2>/dev/null || true' EXIT

echo "==> [2/6] Создание базовой структуры и модулей ядра..."
sudo mkdir -p "$MNT_DIR"/{bin,sbin,etc,proc,sys,dev,tmp,var/tmp,run,root,boot,usr/bin,usr/lib,usr/share}
sudo chmod 1777 "$MNT_DIR/tmp" "$MNT_DIR/var/tmp"
sudo ln -sf usr/lib "$MNT_DIR/lib"
sudo ln -sf usr/lib "$MNT_DIR/lib64"

sudo cp /usr/bin/busybox "$MNT_DIR/bin/"
for cmd in sh ip udhcpc mkdir mount chmod poweroff ifconfig route fdisk mkfs.ext4 dd modprobe; do
    sudo ln -sf busybox "$MNT_DIR/bin/$cmd"
done

sudo mkdir -p "$MNT_DIR/lib/modules/$KVER/kernel/drivers/net" "$MNT_DIR/lib/modules/$KVER/kernel/sound"
sudo cp -a "/lib/modules/$KVER/kernel/drivers/gpu" "$MNT_DIR/lib/modules/$KVER/kernel/drivers/"
sudo cp -a "/lib/modules/$KVER/kernel/drivers/virtio" "$MNT_DIR/lib/modules/$KVER/kernel/drivers/" 2>/dev/null || true
sudo cp -a "/lib/modules/$KVER/kernel/drivers/hid" "$MNT_DIR/lib/modules/$KVER/kernel/drivers/"
sudo cp -a "/lib/modules/$KVER/kernel/drivers/input" "$MNT_DIR/lib/modules/$KVER/kernel/drivers/"
sudo cp -a "/lib/modules/$KVER/kernel/drivers/net/virtio_net"* "$MNT_DIR/lib/modules/$KVER/kernel/drivers/net/"
sudo cp -a "/lib/modules/$KVER/kernel/drivers/net/net_failover"* "$MNT_DIR/lib/modules/$KVER/kernel/drivers/net/" 2>/dev/null || true
sudo cp -a "/lib/modules/$KVER/kernel/net/core/failover"* "$MNT_DIR/lib/modules/$KVER/kernel/drivers/net/" 2>/dev/null || true
sudo cp -a "/lib/modules/$KVER/kernel/sound/core" "/lib/modules/$KVER/kernel/sound/pci" "$MNT_DIR/lib/modules/$KVER/kernel/sound/" 2>/dev/null || true
sudo cp "/lib/modules/$KVER/modules."* "$MNT_DIR/lib/modules/$KVER/"
sudo find "$MNT_DIR/lib/modules" -name "*.zst" -exec zstd -d --rm {} +
echo "==> [3/6] Копирование OpenGL, Mesa, Wayland и библиотек..."
sudo cp -L /usr/lib/ld-linux-x86-64.so.2 "$MNT_DIR/usr/lib/"
sudo mkdir -p "$MNT_DIR/usr/lib/dri" "$MNT_DIR/usr/lib/gbm" "$MNT_DIR/usr/share/glvnd/egl_vendor.d"
sudo cp -a /usr/lib/dri/* "$MNT_DIR/usr/lib/dri/"
sudo cp -a /usr/lib/libgallium* "$MNT_DIR/usr/lib/" 2>/dev/null || true
sudo cp -a /usr/lib/gbm/* "$MNT_DIR/usr/lib/gbm/"
sudo cp -a /usr/share/glvnd/egl_vendor.d/* "$MNT_DIR/usr/share/glvnd/egl_vendor.d/"
sudo cp -a /usr/lib/libEGL_mesa* /usr/lib/libOpenGL* /usr/lib/libGLESv2* "$MNT_DIR/usr/lib/"
sudo cp -a /usr/lib/libnss* /usr/lib/libsoftokn* /usr/lib/libfreebl* "$MNT_DIR/usr/lib/" 2>/dev/null || true

BINS=(
    seatd udevadm labwc waybar wofi foot pcmanfm chromium bwrap
    pipewire wireplumber pipewire-pulse zenity wlr-randr
    grub-install mkfs.fat dbus-daemon dbus-launch gdk-pixbuf-query-loaders
)
for b in "${BINS[@]}"; do
    [ -f "/usr/bin/$b" ] && sudo cp "/usr/bin/$b" "$MNT_DIR/bin/"
done
sudo ln -sf udevadm "$MNT_DIR/bin/udevd"
sudo ln -sf /bin/dbus-daemon "$MNT_DIR/usr/bin/dbus-daemon"
sudo ln -sf /bin/bwrap "$MNT_DIR/usr/bin/bwrap"
sudo cp -a /usr/lib/chromium "$MNT_DIR/usr/lib/"

ldd "$MNT_DIR/bin/"* "$MNT_DIR/usr/lib/dri/"*.so "$MNT_DIR/usr/lib/gbm/"*.so "$MNT_DIR/usr/lib/chromium/chromium" "$MNT_DIR/usr/lib/chromium/"*.so 2>/dev/null | \
    awk '/=> \// {print $3}' | sort -u | xargs -I {} sudo cp -L {} "$MNT_DIR/usr/lib/"

echo "==> [4/6] Копирование ресурсов, иконок, шрифтов и локалей..."
sudo mkdir -p "$MNT_DIR/usr/lib/locale" "$MNT_DIR/usr/share/fonts/TTF" "$MNT_DIR/usr/share/icons" "$MNT_DIR/etc/ssl" "$MNT_DIR/etc/xdg"
sudo cp -a /usr/lib/locale/C.utf8 "$MNT_DIR/usr/lib/locale/" 2>/dev/null || sudo cp -a /usr/lib/locale/C.UTF-8 "$MNT_DIR/usr/lib/locale/" 2>/dev/null || true
sudo cp -a /usr/share/fonts/TTF/DejaVuSansMono* "$MNT_DIR/usr/share/fonts/TTF/"
sudo cp -a /usr/share/terminfo /usr/share/xkeyboard-config-2 /usr/share/mime /usr/share/glib-2.0 "$MNT_DIR/usr/share/"
sudo cp -a /usr/share/icons/Adwaita "$MNT_DIR/usr/share/icons/"
sudo cp -a /usr/share/pcmanfm /usr/share/libfm /usr/share/dbus-1 /usr/share/zenity "$MNT_DIR/usr/share/" 2>/dev/null || true
sudo cp -a /usr/share/pipewire /usr/share/wireplumber /usr/share/glycin-loaders "$MNT_DIR/usr/share/" 2>/dev/null || true
sudo cp -a /usr/lib/gdk-pixbuf-2.0 /usr/lib/glycin-loaders /usr/lib/pipewire-0.3 /usr/lib/spa-0.2 /usr/lib/wireplumber-0.5 /usr/lib/grub "$MNT_DIR/usr/lib/" 2>/dev/null || true
sudo cp -a /etc/fonts /etc/dbus-1 "$MNT_DIR/etc/"
sudo cp -a /etc/xdg/waybar "$MNT_DIR/etc/xdg/"
sudo cp -aL /etc/ssl/certs "$MNT_DIR/etc/ssl/"
sudo cp -a /usr/lib/udev "$MNT_DIR/usr/lib/"
sudo gtk-update-icon-cache -f "$MNT_DIR/usr/share/icons/Adwaita" 2>/dev/null || true
echo "==> [5/6] Настройка рабочего стола, меню, звука и установщика..."
echo "root:x:0:0:root:/root:/bin/sh" | sudo tee "$MNT_DIR/etc/passwd" >/dev/null
echo "root:x:0:" | sudo tee "$MNT_DIR/etc/group" >/dev/null
echo "/bin/sh" | sudo tee "$MNT_DIR/etc/shells" >/dev/null

sudo mkdir -p "$MNT_DIR/root/.config/labwc" "$MNT_DIR/root/.config/waybar" "$MNT_DIR/root/Desktop" "$MNT_DIR/usr/share/applications"

sudo tee "$MNT_DIR/bin/dhcp.script" >/dev/null << 'EOF'
#!/bin/sh
[ "$1" = "bound" ] || [ "$1" = "renew" ] || exit 0
ifconfig $interface $ip netmask $subnet
route add default gw $router
echo "nameserver 8.8.8.8" > /etc/resolv.conf
EOF
sudo chmod +x "$MNT_DIR/bin/dhcp.script"

sudo tee "$MNT_DIR/bin/chrome" >/dev/null << 'EOF'
#!/bin/sh
exec /usr/lib/chromium/chromium --no-sandbox --test-type --ozone-platform=wayland --use-gl=angle --use-angle=gles --enable-webgl --ignore-gpu-blocklist "$@"
EOF
sudo chmod +x "$MNT_DIR/bin/chrome"

sudo tee "$MNT_DIR/bin/set-res" >/dev/null << 'EOF'
#!/bin/sh
OUT=$(wlr-randr | head -n 1 | awk '{print $1}')
RES=$(zenity --list --title="Разрешение экрана (OpenGL)" --text="Выберите разрешение ($OUT):" --column="Разрешение" "800x600" "1024x768" "1280x720" "1366x768" "1600x900" "1920x1080" --width=320 --height=280)
[ -n "$RES" ] && wlr-randr --output "$OUT" --mode "$RES"
EOF
sudo chmod +x "$MNT_DIR/bin/set-res"

sudo tee "$MNT_DIR/bin/install-os" >/dev/null << 'EOF'
#!/bin/sh
DISKS=$(ls /dev/sd? /dev/vd? /dev/nvme0n1 2>/dev/null)
[ -z "$DISKS" ] && zenity --error --text="Целевые диски не найдены!" && exit 1
TARGET=$(zenity --list --title="Установка OpenGL OS" --text="Выберите диск (ВСЕ ДАННЫЕ БУДУТ УДАЛЕНЫ):" --column="Диск" $DISKS --width=400 --height=250)
[ -z "$TARGET" ] && exit 0
zenity --question --title="Подтверждение" --text="Установить OpenGL OS на $TARGET?" || exit 0
(
echo "15"; printf "o\nn\np\n1\n\n\na\nw\n" | fdisk "$TARGET" >/dev/null 2>&1; sleep 1
PART="${TARGET}1"; echo "$TARGET" | grep -q "nvme" && PART="${TARGET}p1"
echo "35"; mkfs.ext4 -F "$PART" >/dev/null 2>&1
echo "55"; mkdir -p /target; mount "$PART" /target
cp -a /bin /sbin /etc /lib /lib64 /root /usr /var /boot /init /target/ 2>/dev/null
mkdir -p /target/dev /target/proc /target/sys /target/tmp /target/run /target/mnt; chmod 1777 /target/tmp
echo "85"; grub-install --target=i386-pc --boot-directory=/target/boot "$TARGET" >/dev/null 2>&1
cat << GRUBCFG > /target/boot/grub/grub.cfg
set timeout=3
set default=0
menuentry "OpenGL OS (Linux + Wayland)" {
    linux /boot/vmlinuz-linux root=$PART rw init=/init
}
GRUBCFG
umount /target; echo "100"
) | zenity --progress --title="Установка системы..." --auto-close --width=400
zenity --info --title="Готово" --text="OpenGL OS установлена на $TARGET!"
EOF
sudo chmod +x "$MNT_DIR/bin/install-os"

echo -e "XKB_DEFAULT_LAYOUT=us,ru\nXKB_DEFAULT_OPTIONS=grp:alt_shift_toggle" | sudo tee "$MNT_DIR/root/.config/labwc/environment" >/dev/null
echo -e "pcmanfm --desktop &\nwaybar &" | sudo tee "$MNT_DIR/root/.config/labwc/autostart" >/dev/null

sudo tee "$MNT_DIR/root/.config/labwc/menu.xml" >/dev/null << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<openbox_menu>
  <menu id="root-menu" label="OpenGL OS">
    <item label="Меню программ (Пуск)"><action name="Execute" command="wofi --show drun --allow-images" /></item>
    <item label="Браузер Chromium (WebGL)"><action name="Execute" command="chrome" /></item>
    <item label="Проводник (Файлы)"><action name="Execute" command="pcmanfm /root" /></item>
    <item label="Терминал (Foot)"><action name="Execute" command="foot" /></item>
    <item label="Разрешение экрана"><action name="Execute" command="/bin/set-res" /></item>
    <separator />
    <item label="Установить OpenGL OS"><action name="Execute" command="/bin/install-os" /></item>
    <item label="Выключить ОС"><action name="Execute" command="poweroff -f" /></item>
  </menu>
</openbox_menu>
EOF

sudo tee "$MNT_DIR/root/.config/waybar/config" >/dev/null << 'EOF'
{
    "layer": "top", "position": "top", "height": 32,
    "modules-left": ["custom/start", "wlr/taskbar"],
    "modules-right": ["custom/res", "network", "pulseaudio", "labwc/language", "clock"],
    "custom/start": { "format": " ❖ Пуск ", "on-click": "pkill wofi || wofi --show drun --allow-images --width 400 --height 320" },
    "custom/res": { "format": " 🖥 Экран ", "on-click": "/bin/set-res" },
    "wlr/taskbar": { "format": "{icon} {title:.18}", "on-click": "activate" },
    "network": { "format-ethernet": "🌐 {ipaddr}", "format-disconnected": "⚠ Нет сети" },
    "pulseaudio": { "format": "🔊 {volume}%", "format-muted": "🔇 Muted" },
    "clock": { "format": "🕒 {:%H:%M}" }
}
EOF

sudo tee "$MNT_DIR/root/.config/waybar/style.css" >/dev/null << 'EOF'
* { font-family: "DejaVu Sans Mono", sans-serif; font-size: 13px; color: #ffffff; }
window#waybar { background-color: #111827; border-bottom: 1px solid #374151; }
#custom-start { background-color: #2563eb; font-weight: bold; padding: 0 12px; }
#taskbar button { padding: 0 8px; background: transparent; }
#taskbar button.active { background-color: #374151; border-bottom: 2px solid #60a5fa; }
#custom-res, #network, #pulseaudio, #language, #clock { padding: 0 10px; }
EOF

for app in \
  "chromium|Браузер Chromium|chrome|chromium" \
  "pcmanfm|Проводник|pcmanfm /root|system-file-manager" \
  "foot|Терминал|foot|utilities-terminal" \
  "install-os|Установить OpenGL OS|/bin/install-os|system-software-install"; do
  IFS="|" read -r id name exec icon <<< "$app"
  sudo tee "$MNT_DIR/usr/share/applications/$id.desktop" >/dev/null << EOF
[Desktop Entry]
Type=Application
Name=$name
Exec=$exec
Icon=$icon
EOF
done
sudo cp "$MNT_DIR/usr/share/applications/install-os.desktop" "$MNT_DIR/root/Desktop/"
sudo chmod +x "$MNT_DIR/root/Desktop/install-os.desktop"

sudo tee "$MNT_DIR/init" >/dev/null << 'EOF'
#!/bin/sh
mount -t devtmpfs devtmpfs /dev
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mkdir -p /dev/pts /dev/shm /run/user/0 /run/udev /run/dbus
mount -t devpts devpts /dev/pts
mount -t tmpfs tmpfs /dev/shm

/bin/udevd --daemon
/bin/udevadm trigger --action=add
/bin/udevadm settle

modprobe virtio_gpu
modprobe failover 2>/dev/null || true
modprobe net_failover 2>/dev/null || true
modprobe virtio_net
modprobe snd_hda_intel 2>/dev/null || true
modprobe snd_intel8x0 2>/dev/null || true

ip link set lo up
ip link set eth0 up 2>/dev/null || true
udhcpc -i eth0 -s /bin/dhcp.script -q -n 2>/dev/null || true

dbus-uuidgen --ensure 2>/dev/null || true
/bin/dbus-daemon --system --fork 2>/dev/null || true
/bin/gdk-pixbuf-query-loaders --update-cache 2>/dev/null || true

/bin/seatd -g root &
sleep 1

export XDG_RUNTIME_DIR=/run/user/0
export WLR_NO_HARDWARE_CURSORS=1
export LIBSEAT_BACKEND=seatd
export XCURSOR_THEME=Adwaita
export XCURSOR_SIZE=24
export HOME=/root
export SHELL=/bin/sh
export LANG=C.UTF-8
export LC_ALL=C.UTF-8
chmod 0700 /run/user/0

dbus-launch /bin/sh -c "pipewire & wireplumber & pipewire-pulse & exec /bin/labwc"
exec /bin/sh
EOF
sudo chmod +x "$MNT_DIR/init"
sudo cp "$WORK_DIR/vmlinuz" "$MNT_DIR/boot/vmlinuz-linux"

echo "==> [6/6] Завершение сборки..."
sudo umount "$MNT_DIR"
rmdir "$MNT_DIR"
echo "Готово! Образ и ядро собраны в папке: $WORK_DIR"
