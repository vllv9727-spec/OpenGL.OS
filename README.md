# 🖥️ OpenGL OS (Linux + Wayland)

Минималистичная, быстрая операционная система на базе ядра **Linux** с аппаратно-ускоренным графическим стеком **OpenGL / Wayland** (без systemd, X11 и лишних фоновых служб).

## ✨ Особенности
* **Чистый графический стек**: вывод напрямую через `DRM/KMS` -> `Mesa (VirGL)` -> `wlroots` -> композитор `labwc`.
* **Минимальная инициализация**: собственный `/init` скрипт поверх `BusyBox` и `seatd` — загрузка до рабочего стола занимает пару секунд.
* **Полноценный рабочий стол**:
  * Верхняя панель задач (`waybar`) с кнопкой «Пуск» (`wofi`), часами, индикатором сети, громкости и раскладки (`EN / RU` по `Alt + Shift`).
  * Переключение разрешения экрана на лету (`wlr-randr`).
  * Файловый менеджер (`pcmanfm`) и графический терминал (`foot`).
* **Браузер с WebGL и звуком**: настроенный `Chromium` (Wayland + OpenGL ES / ANGLE) с поддержкой WebGL и аудиосервером `PipeWire`.
* **Live-режим и графический установщик**: встроенный GUI-мастер (`install-os`) для разметки диска, копирования системы и установки загрузчика `GRUB`.

---

## 🏗️ Архитектура
1. **Ядро**: Linux Kernel с модулями `virtio_gpu`, `virtio_net`, `evdev`, `snd_hda_intel`.
2. **User-space и инициализация**: `BusyBox`, `udevd`, `seatd`, `dbus`.
3. **Графика и звук**: `Mesa 3D`, `wlroots`, `labwc`, `PipeWire` + `WirePlumber`.

---

## 🚀 Быстрый запуск готового образа (из Releases)
Если не хотите собирать образ с нуля, скачайте архив из раздела **Releases** справа, распакуйте и запустите в QEMU:

```bash
tar -I zstd -xf OpenGL-OS-v0.1.0-alpha.tar.zst

qemu-system-x86_64 \
  -kernel vmlinuz \
  -drive file=disk.img,format=raw,if=virtio,snapshot=on \
  -append "root=/dev/vda rw init=/init" \
  -m 4G \
  -smp 4 \
  -enable-kvm \
  -device virtio-vga-gl \
  -display gtk,gl=on \
  -device intel-hda -device hda-duplex \
  -nic user,model=virtio-net-pci \
  -usb -device usb-tablet
```

---

## 🛠️ Ручная сборка из исходников (Arch Linux)

### 1. Установка зависимостей на хост-системе
```bash
sudo pacman -S --needed base-devel qemu-full busybox cpio \
  wlroots wayland seatd labwc waybar wofi foot pcmanfm \
  chromium pipewire wireplumber pipewire-pulse \
  zenity wlr-randr grub dosfstools adwaita-icon-theme ttf-dejavu
```

### 2. Сборка образа
```bash
git clone https://github.com/vllv9727-spec/OpenGL.OS.git
cd OpenGL.OS
chmod +x build.sh
./build.sh
```

### 3. Запуск собранного образа в QEMU
```bash
qemu-system-x86_64 \
  -kernel build_out/vmlinuz \
  -drive file=build_out/disk.img,format=raw,if=virtio,snapshot=on \
  -append "root=/dev/vda rw init=/init" \
  -m 4G \
  -smp 4 \
  -enable-kvm \
  -device virtio-vga-gl \
  -display gtk,gl=on \
  -device intel-hda -device hda-duplex \
  -nic user,model=virtio-net-pci \
  -usb -device usb-tablet
```

---

## ⌨️ Горячие клавиши и управление
* **`❖ Пуск`** (или правый клик по рабочему столу) — меню запуска приложений.
* **`🖥 Экран`** — изменение разрешения монитора без перезагрузки.
* **`Alt + Shift`** — переключение раскладки клавиатуры (`EN / RU`).
* **`Alt + Tab`** — переключение между открытыми окнами.
* **Ярлык «Установить OpenGL OS»** — установка системы на виртуальный или физический диск.

---

## 📜 Лицензия
Исходные скрипты сборки распространяются под лицензией **MIT**. Системные компоненты (ядро Linux, Mesa, Wayland, Chromium и др.) принадлежат их авторам и распространяются под соответствующими открытыми лицензиями (GPL, MIT, BSD).
