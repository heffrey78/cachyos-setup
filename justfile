# CachyOS Setup Automation
# Run `just --list` to see all available commands

# Default recipe - shows help
default:
    @just --list

# Run complete setup (all components)
setup-all: check-system drivers firmware suspend-fix gaming vr quest-setup scanning printing discord dev-tools dev-node dev-claude verify
    @echo "================================"
    @echo "✓ Complete setup finished!"
    @echo "================================"
    @echo ""
    @echo "Next steps:"
    @echo "  1. Reboot your system"
    @echo "  2. Test suspend/resume"
    @echo "  3. Run 'just verify' to check everything"
    @echo "  4. Restart your shell to load nvm"
    @echo "  5. Set up Quest 3: Install WiVRn from the Meta Store"
    @echo "  6. Launch VR: just vr-launch"
    @echo "  7. Transfer Synth Riders songs: just quest-synth-push ~/Downloads/*.synth"

# Check system information
check-system:
    @echo "=== System Information ==="
    @echo "GPU Hardware:"
    @lspci | grep -E "VGA|3D"
    @echo ""
    @echo "Current Drivers:"
    @inxi -G
    @echo ""

# Install and configure GPU drivers
drivers: intel-drivers nvidia-check
    @echo "✓ GPU drivers configured"

# Install Intel GPU drivers and tools
intel-drivers:
    @echo "=== Installing Intel GPU Drivers ==="
    yay -S --needed --noconfirm intel-media-driver libva-intel-driver intel-gpu-tools
    @echo "✓ Intel drivers installed"

# Verify Nvidia drivers (already installed)
nvidia-check:
    @echo "=== Checking Nvidia Drivers ==="
    @if pacman -Qs nvidia-utils > /dev/null; then \
        echo "✓ Nvidia drivers already installed"; \
        nvidia-smi --query-gpu=name,driver_version --format=csv,noheader; \
    else \
        echo "⚠ Nvidia drivers not found!"; \
        echo "Install with: yay -S nvidia-utils nvidia-settings"; \
    fi

# Update system firmware
firmware:
    @echo "=== Updating Firmware ==="
    @echo "Refreshing firmware database..."
    sudo fwupdmgr refresh --force || true
    @echo ""
    @echo "Checking for updates..."
    sudo fwupdmgr get-updates || echo "No firmware updates available"
    @echo ""
    @echo "To apply updates, run: just firmware-apply"
    @echo ""
    @echo "Checking for firmware errors..."
    @sudo dmesg | grep -i firmware | grep -i "failed\|error" || echo "No firmware errors found"

# Apply firmware updates
firmware-apply:
    @echo "=== Applying Firmware Updates ==="
    sudo fwupdmgr update

# Fix suspend/resume issues
suspend-fix: suspend-services suspend-kernel-params
    @echo "✓ Suspend configuration complete"
    @echo ""
    @echo "⚠ You must reboot for changes to take effect!"
    @echo "After reboot, test with: systemctl suspend"

# Enable Nvidia suspend services
suspend-services:
    @echo "=== Enabling Nvidia Suspend Services ==="
    sudo systemctl enable nvidia-suspend.service
    sudo systemctl enable nvidia-hibernate.service
    sudo systemctl enable nvidia-resume.service
    @echo "✓ Services enabled"

# Configure kernel parameters for suspend
suspend-kernel-params:
    @echo "=== Checking Kernel Parameters ==="
    @echo "Current GRUB config:"
    @grep "GRUB_CMDLINE_LINUX_DEFAULT" /etc/default/grub || true
    @echo ""
    @if grep -q "nvidia.NVreg_PreserveVideoMemoryAllocations=1" /etc/default/grub; then \
        echo "✓ Nvidia suspend parameter already configured"; \
    else \
        echo "⚠ Nvidia suspend parameter NOT configured"; \
        echo ""; \
        echo "To fix, run: just suspend-kernel-params-add"; \
    fi

# Add Nvidia suspend kernel parameters (interactive)
suspend-kernel-params-add:
    @echo "=== Adding Nvidia Suspend Parameters ==="
    @echo "This will add 'nvidia.NVreg_PreserveVideoMemoryAllocations=1' to GRUB"
    @echo ""
    @read -p "Continue? [y/N] " confirm && [ "$confirm" = "y" ] || exit 1
    sudo sed -i.bak 's/GRUB_CMDLINE_LINUX_DEFAULT="\(.*\)"/GRUB_CMDLINE_LINUX_DEFAULT="\1 nvidia.NVreg_PreserveVideoMemoryAllocations=1"/' /etc/default/grub
    sudo grub-mkconfig -o /boot/grub/grub.cfg
    @echo "✓ Kernel parameters updated"
    @echo "⚠ Reboot required!"

# Install gaming tools and libraries
gaming: gaming-steam gaming-tools gaming-wine gaming-retroarch
    @echo "✓ Gaming setup complete"

# Install Steam
gaming-steam:
    @echo "=== Installing Steam ==="
    yay -S --needed --noconfirm steam
    @echo "✓ Steam installed"

# Install gaming performance tools
gaming-tools:
    @echo "=== Installing Gaming Tools ==="
    yay -S --needed --noconfirm gamemode lib32-gamemode mangohud lib32-mangohud goverlay protonup-qt
    @echo "✓ Gaming tools installed"
    @echo ""
    @echo "Tips:"
    @echo "  - Use goverlay to configure MangoHud"
    @echo "  - Use protonup-qt to install Proton GE"
    @echo "  - GameMode activates automatically for games"

# Install Wine and compatibility layers
gaming-wine:
    @echo "=== Installing Wine ==="
    yay -S --needed --noconfirm wine-staging winetricks lib32-vkd3d lib32-giflib lib32-gnutls
    @echo "✓ Wine installed"

# Install RetroArch and libretro cores
gaming-retroarch:
    @echo "=== Installing RetroArch & Cores ==="
    yay -S --needed --noconfirm retroarch retroarch-assets-xmb retroarch-assets-ozone
    @mkdir -p ~/.config/retroarch ~/.config/retroarch/cores ~/.local/share/retroarch
    @echo "Installing popular cores..."
    yay -S --needed --noconfirm \
        libretro-beetle-psx-hw \
        libretro-bsnes \
        libretro-snes9x \
        libretro-genesis-plus-gx \
        libretro-mgba \
        libretro-nestopia \
        libretro-mupen64plus-next \
        libretro-ppsspp \
        libretro-dolphin \
        libretro-desmume \
        libretro-gambatte \
        libretro-flycast \
        libretro-mame
    @if [ ! -f ~/.config/retroarch/retroarch.cfg ]; then \
        retroarch --verbose --config ~/.config/retroarch/retroarch.cfg --exit 2>/dev/null || true; \
        sleep 1; \
    fi
    @if [ -f ~/.config/retroarch/retroarch.cfg ]; then \
        if grep -q "^libretro_directory" ~/.config/retroarch/retroarch.cfg; then \
            sed -i 's|^libretro_directory.*|libretro_directory = "/usr/lib/libretro"|' ~/.config/retroarch/retroarch.cfg; \
        else \
            echo 'libretro_directory = "/usr/lib/libretro"' >> ~/.config/retroarch/retroarch.cfg; \
        fi; \
    fi
    @echo "✓ RetroArch and cores installed"
    @echo ""
    @echo "Installed cores: $(ls /usr/lib/libretro/*.so 2>/dev/null | wc -l)"
    @echo ""
    @echo "Additional cores available:"
    @echo "  - Search: yay -Ss libretro"
    @echo "  - Install: yay -S libretro-<core-name>"
    @echo ""
    @echo "Launch RetroArch and go to:"
    @echo "  Main Menu → Load Core → (cores should now appear)"

# Configure esync for better gaming performance
gaming-esync:
    @echo "=== Configuring Esync ==="
    @echo "Esync improves Wine/Proton performance by using eventfd-based synchronization"
    @echo ""
    @current=$(ulimit -Hn); \
    if [ "$current" -ge 524288 ]; then \
        echo "✓ File descriptor limit already sufficient: $current"; \
    else \
        echo "Current hard limit: $current"; \
        echo "Recommended: 524288"; \
        echo ""; \
        echo "Adding limits to /etc/security/limits.conf..."; \
        if grep -q "nofile 524288" /etc/security/limits.conf 2>/dev/null; then \
            echo "✓ Limits already configured"; \
        else \
            echo "* hard nofile 524288" | sudo tee -a /etc/security/limits.conf; \
            echo "* soft nofile 524288" | sudo tee -a /etc/security/limits.conf; \
            echo "✓ Limits configured"; \
            echo ""; \
            echo "⚠ Log out and back in for changes to take effect"; \
        fi; \
    fi

# Check esync status
gaming-esync-status:
    @echo "=== Esync Status ==="
    @echo ""
    @echo "Current limits:"
    @echo "  Soft limit: $(ulimit -Sn)"
    @echo "  Hard limit: $(ulimit -Hn)"
    @echo ""
    @if [ "$(ulimit -Hn)" -ge 524288 ]; then \
        echo "✓ Esync ready (limit >= 524288)"; \
    else \
        echo "✗ Esync may not work properly"; \
        echo "  Run: just gaming-esync"; \
    fi

# Install Lutris (optional game launcher)
gaming-lutris:
    @echo "=== Installing Lutris ==="
    yay -S --needed --noconfirm lutris
    @echo "✓ Lutris installed"

# Install scanning support
scanning: scanning-packages scanning-status
    @echo "✓ Scanning setup complete"
    @echo ""
    @echo "Launch Skanlite: just scan"
    @echo "Launch XSane: just scan-xsane"

# Install scanning packages
scanning-packages:
    @echo "=== Installing Scanning Packages ==="
    @if pacman -Qs skanlite > /dev/null 2>&1; then \
        echo "✓ Skanlite already installed"; \
    else \
        echo "Installing Skanlite..."; \
        yay -S --needed --noconfirm skanlite; \
        echo "✓ Skanlite installed"; \
    fi
    @if pacman -Qs xsane > /dev/null 2>&1; then \
        echo "✓ XSane already installed"; \
    else \
        echo "Installing XSane..."; \
        yay -S --needed --noconfirm xsane; \
        echo "✓ XSane installed"; \
    fi
    @if pacman -Qs gimp > /dev/null 2>&1; then \
        echo "✓ GIMP already installed"; \
    else \
        echo "Installing GIMP for image editing..."; \
        yay -S --needed --noconfirm gimp; \
        echo "✓ GIMP installed"; \
    fi
    @echo "✓ Scanning packages installed"

# Check scanning setup status
scanning-status:
    @echo "=== Scanning Status ==="
    @echo ""
    @echo "SANE Backend:"
    @if command -v scanimage > /dev/null; then \
        echo "  ✓ SANE installed"; \
        scanimage --version 2>&1 | head -1 | sed 's/^/    /'; \
    else \
        echo "  ✗ SANE not installed"; \
    fi
    @echo ""
    @echo "Scanning Applications:"
    @if command -v skanlite > /dev/null; then \
        echo "  ✓ Skanlite installed"; \
    else \
        echo "  ✗ Skanlite missing"; \
    fi
    @if command -v xsane > /dev/null; then \
        echo "  ✓ XSane installed"; \
    else \
        echo "  ✗ XSane missing"; \
    fi
    @echo ""
    @echo "Image Editing:"
    @if command -v gimp > /dev/null; then \
        echo "  ✓ GIMP installed"; \
        gimp --version 2>&1 | head -1 | sed 's/^/    /'; \
    else \
        echo "  ✗ GIMP missing (run: just scanning-packages)"; \
    fi
    @echo ""
    @echo "Detecting scanners..."
    @scanimage -L 2>/dev/null || echo "  No scanners detected (make sure scanner is connected and powered on)"

# Launch Skanlite for scanning
scan:
    @echo "=== Launching Skanlite ==="
    @if command -v skanlite > /dev/null; then \
        skanlite; \
    else \
        echo "✗ Skanlite not installed"; \
        echo "Install with: just scanning"; \
    fi

# Launch XSane for advanced scanning
scan-xsane:
    @echo "=== Launching XSane ==="
    @if command -v xsane > /dev/null; then \
        xsane; \
    else \
        echo "✗ XSane not installed"; \
        echo "Install with: just scanning"; \
    fi

# List available scanners
scan-list:
    @echo "=== Available Scanners ==="
    @if command -v scanimage > /dev/null; then \
        scanimage -L; \
    else \
        echo "✗ SANE not installed"; \
        echo "Install with: yay -S sane"; \
    fi

# Quick scan with command line (save to scan.png)
scan-quick:
    @echo "=== Quick Scan ==="
    @if command -v scanimage > /dev/null; then \
        echo "Scanning to scan.png..."; \
        scanimage --format=png > scan.png && echo "✓ Saved to scan.png"; \
    else \
        echo "✗ SANE not installed"; \
        echo "Install with: yay -S sane"; \
    fi

# Install printing support and configure printers
printing: printing-packages printing-enable printing-canon
    @echo "✓ Printing setup complete"
    @echo ""
    @echo "CUPS web interface: http://localhost:631"
    @echo "To add Canon TS7720: just printing-add-canon"

# Install CUPS and printing packages
printing-packages:
    @echo "=== Installing Printing Packages ==="
    yay -S --needed --noconfirm cups cups-filters cups-pdf system-config-printer gutenprint foomatic-db-engine foomatic-db foomatic-db-ppds foomatic-db-nonfree-ppds
    @echo "✓ Printing packages installed"

# Enable and start CUPS service
printing-enable:
    @echo "=== Enabling CUPS Service ==="
    sudo systemctl enable cups.service
    sudo systemctl start cups.service
    @echo "✓ CUPS service enabled and started"
    @echo ""
    @systemctl status cups.service --no-pager | head -5

# Install Canon printer drivers
printing-canon:
    @echo "=== Installing Canon Printer Drivers ==="
    @if pacman -Qs cnijfilter2 > /dev/null 2>&1; then \
        echo "✓ Canon drivers already installed"; \
    else \
        echo "Installing Canon drivers from AUR..."; \
        yay -S --needed --noconfirm cnijfilter2; \
        echo "✓ Canon drivers installed"; \
    fi
    @echo ""
    @echo "Canon TS7720 driver installed"
    @echo "To add printer: just printing-add-canon"

# Add Canon TS7720 printer (USB or Network)
printing-add-canon:
    @echo "=== Adding Canon TS7720 Printer ==="
    @echo ""
    @echo "Choose connection method:"
    @echo "  1. USB - Printer connected via USB cable"
    @echo "  2. Network - Printer on Wi-Fi/Ethernet"
    @echo ""
    @read -p "Enter choice [1-2]: " choice; \
    case $choice in \
        1) just printing-add-canon-usb ;; \
        2) just printing-add-canon-network ;; \
        *) echo "Invalid choice" ;; \
    esac

# Add Canon TS7720 via USB
printing-add-canon-usb:
    @echo "=== Adding Canon TS7720 (USB) ==="
    @echo ""
    @echo "Available USB printers:"
    @lpinfo -v | grep usb || echo "No USB printers detected"
    @echo ""
    @echo "Make sure printer is:"
    @echo "  - Connected via USB"
    @echo "  - Powered on"
    @echo ""
    @echo "Opening CUPS web interface..."
    @echo "Navigate to: Administration > Add Printer"
    @echo ""
    @xdg-open http://localhost:631/admin || firefox http://localhost:631/admin || chromium http://localhost:631/admin || echo "Open http://localhost:631/admin in your browser"

# Add Canon TS7720 via Network
printing-add-canon-network:
    @echo "=== Adding Canon TS7720 (Network) ==="
    @echo ""
    @echo "Scanning for network printers (this may take 30 seconds)..."
    @lpinfo -v | grep -E "dnssd|ipp|lpd|socket" || echo "No network printers detected"
    @echo ""
    @echo "Make sure printer is:"
    @echo "  - Connected to same network as this PC"
    @echo "  - Powered on"
    @echo "  - Find printer IP in printer settings menu"
    @echo ""
    @echo "Opening CUPS web interface..."
    @echo "Navigate to: Administration > Add Printer"
    @echo ""
    @xdg-open http://localhost:631/admin || firefox http://localhost:631/admin || chromium http://localhost:631/admin || echo "Open http://localhost:631/admin in your browser"

# Open CUPS web interface
printing-web:
    @echo "=== Opening CUPS Web Interface ==="
    @xdg-open http://localhost:631 || firefox http://localhost:631 || chromium http://localhost:631 || echo "Open http://localhost:631 in your browser"

# Check printing status
printing-status:
    @echo "=== Printing Status ==="
    @echo ""
    @echo "CUPS Service:"
    @systemctl status cups.service --no-pager | head -5
    @echo ""
    @echo "Installed Printers:"
    @lpstat -p -d 2>/dev/null || echo "No printers configured yet"
    @echo ""
    @echo "Print Queue:"
    @lpstat -o 2>/dev/null || echo "No print jobs"
    @echo ""
    @echo "Web Interface: http://localhost:631"

# Test print
printing-test:
    @echo "=== Test Print ==="
    @echo ""
    @echo "Available printers:"
    @lpstat -p -d 2>/dev/null || echo "No printers configured"
    @echo ""
    @read -p "Enter printer name: " printer; \
    echo "Sending test page to $printer..."; \
    echo "This is a test print from CachyOS" | lp -d $printer && echo "✓ Test page sent to printer"

# ---------------------------------------------------------------------------
# VR: Quest 3 wireless PCVR via WiVRn (Monado/OpenXR) + xrizer (OpenVR shim)
#
# WiVRn is the current recommended path on Linux. ALVR still exists but its
# Linux support has stagnated and it depends on SteamVR; see vr-alvr-legacy.
# Steam games: WiVRn provides OpenXR; xrizer translates OpenVR (SteamVR) games
# to OpenXR, so SteamVR itself is NOT required.
# ---------------------------------------------------------------------------

# Install VR streaming tools for Quest 3 (WiVRn + xrizer)
vr: vr-libs vr-wivrn vr-xrizer vr-avahi vr-firewall vr-nvidia-pstate
    @echo "✓ VR setup complete"
    @echo ""
    @echo "Next steps for Quest 3:"
    @echo "  1. Log out and back in (WiVRn needs a fresh session for Steam games to connect)"
    @echo "  2. Install the WiVRn app on the Quest 3 from the Meta Store:"
    @echo "     https://www.meta.com/experiences/7959676140827574/"
    @echo "     (client and server versions must match: server is $(pacman -Q wivrn-server 2>/dev/null | cut -d' ' -f2))"
    @echo "  3. Put the Quest on 5GHz/6GHz Wi-Fi, same network as this PC (PC on ethernet is ideal)"
    @echo "  4. Start the server: just vr-launch"
    @echo "  5. Open WiVRn on the headset and pick this PC"
    @echo "  6. Steam game launch options: just vr-steam-options"

# Install required 32-bit libraries for VR
vr-libs:
    @echo "=== Installing VR Libraries ==="
    yay -S --needed --noconfirm lib32-vulkan-icd-loader lib32-libglvnd
    @if lspci | grep -i nvidia > /dev/null; then \
        echo "Installing Nvidia 32-bit libraries..."; \
        yay -S --needed --noconfirm lib32-nvidia-utils || true; \
    fi
    @echo "✓ VR libraries installed"

# Install WiVRn server, dashboard and 32-bit OpenXR client lib (AUR)
vr-wivrn:
    @echo "=== Installing WiVRn ==="
    yay -S --needed --noconfirm wivrn-server wivrn-dashboard lib32-wivrn-server
    @echo "✓ WiVRn $(pacman -Q wivrn-server | cut -d' ' -f2) installed"

# Install xrizer (OpenVR -> OpenXR) so SteamVR/OpenVR games run on WiVRn
vr-xrizer:
    @echo "=== Installing xrizer ==="
    yay -S --needed --noconfirm xrizer lib32-xrizer
    @echo "✓ xrizer installed (WiVRn points OpenVR at it automatically while a headset is connected)"

# Enable avahi so the headset can discover the PC
vr-avahi:
    @echo "=== Enabling Avahi (mDNS discovery) ==="
    @if systemctl is-active --quiet avahi-daemon; then \
        echo "✓ avahi-daemon already running"; \
    else \
        sudo systemctl enable --now avahi-daemon; \
        echo "✓ avahi-daemon enabled"; \
    fi

# Open firewall ports for WiVRn (9757 tcp/udp) and mDNS (5353 udp)
vr-firewall:
    @echo "=== Configuring Firewall for WiVRn ==="
    @if systemctl is-active --quiet ufw; then \
        sudo ufw allow 5353/udp comment 'mDNS (WiVRn discovery)'; \
        sudo ufw allow 9757 comment 'WiVRn'; \
        echo "✓ ufw configured"; \
    elif systemctl is-active --quiet firewalld; then \
        sudo firewall-cmd --permanent --add-service=mdns; \
        sudo firewall-cmd --permanent --add-port=9757/tcp --add-port=9757/udp; \
        sudo firewall-cmd --reload; \
        echo "✓ firewalld configured"; \
    else \
        echo "⚠ No ufw/firewalld active; if you use another firewall open 5353/udp and 9757 tcp+udp"; \
    fi

# Stop NVENC from pinning the Nvidia GPU at P2 while WiVRn encodes
vr-nvidia-pstate:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "=== Nvidia P-state fix for WiVRn ==="
    if ! command -v nvidia-smi > /dev/null; then echo "No Nvidia GPU, skipping"; exit 0; fi
    f="$HOME/.nv/nvidia-application-profiles-rc"
    if [ -f "$f" ] && grep -q wivrn-server "$f"; then
        echo "✓ Profile already present in $f"; exit 0
    fi
    if [ -f "$f" ]; then
        echo "⚠ $f exists with other content; add a wivrn-server rule by hand:"
        echo "  see https://github.com/WiVRn/WiVRn/blob/master/docs/nvenc.md"
        exit 0
    fi
    mkdir -p "$HOME/.nv"
    cat > "$f" <<'EOF'
    {
        "profiles": [
            { "name": "WiVRnServer", "settings": [ { "key": "0x166c5e", "value": 0 } ] }
        ],
        "rules": [
            { "pattern": { "feature": "procname", "matches": "wivrn-server" }, "profile": "WiVRnServer" }
        ]
    }
    EOF
    echo "✓ Wrote $f (restart wivrn-server to apply)"

# Launch the WiVRn dashboard (starts the server)
vr-launch:
    @if command -v wivrn-dashboard > /dev/null; then \
        (wivrn-dashboard > /dev/null 2>&1 &); \
        echo "✓ WiVRn dashboard started. Open WiVRn on the Quest and select this PC."; \
    else \
        echo "✗ WiVRn not installed (run: just vr)"; \
    fi

# Route audio to the headset (WirePlumber remembers it; falls back to speakers when WiVRn disconnects)
vr-audio:
    @if pactl list short sinks | grep -q wivrn.sink; then \
        pactl set-default-sink wivrn.sink; \
        echo "✓ Default output: WiVRn (headset)"; \
    else \
        echo "✗ wivrn.sink not present: connect the headset to WiVRn first"; exit 1; \
    fi
    @if pactl list short sources | grep -v monitor | grep -q wivrn; then \
        pactl set-default-source "$(pactl list short sources | grep -v monitor | grep wivrn | cut -f2 | head -1)"; \
        echo "✓ Default input: WiVRn microphone"; \
    else \
        echo "  (no WiVRn mic; enable microphone in the headset app's settings if you want it)"; \
    fi
    @echo "Restart any already-running game so it picks up the new output."

# Send audio back to the PC speakers/HDMI
vr-audio-pc:
    @sink=$(pactl list short sinks | grep -v wivrn | grep -m1 -E "hdmi|analog|iec958" | cut -f2); \
    pactl set-default-sink "$sink" && echo "✓ Default output: $sink"

# Run WiVRn headless as a systemd user service (no dashboard)
vr-service-enable:
    systemctl --user enable --now wivrn
    @echo "✓ wivrn user service running (logs: journalctl --user -u wivrn -f)"

# Print Steam launch options for VR games
vr-steam-options:
    @echo "=== Steam launch options for VR games (WiVRn + xrizer) ==="
    @echo ""
    @echo "Set per game: Steam → right-click game → Properties → Launch Options:"
    @echo ""
    @echo "    PRESSURE_VESSEL_IMPORT_OPENXR_1_RUNTIMES=1 %command%"
    @echo ""
    @echo "Notes:"
    @echo "  - Windows VR games need Proton 9 or newer (older fails to init VR)"
    @echo "  - Start WiVRn and connect the headset BEFORE launching the game"
    @echo "  - Restart Steam if newly installed VR games don't appear in the headset"
    @echo "  - If the dashboard shows a different command for your version, use that one"

# Check VR setup status
vr-status:
    @echo "=== VR Setup Status ==="
    @echo ""
    @echo "WiVRn:"
    @if command -v wivrn-server > /dev/null; then \
        echo "  ✓ $(pacman -Q wivrn-server)"; \
        pacman -Q wivrn-dashboard lib32-wivrn-server 2>/dev/null | sed 's/^/  ✓ /'; \
    else \
        echo "  ✗ WiVRn not installed (run: just vr)"; \
    fi
    @echo ""
    @echo "xrizer (OpenVR → OpenXR):"
    @if pacman -Q xrizer > /dev/null 2>&1; then \
        pacman -Q xrizer lib32-xrizer 2>/dev/null | sed 's/^/  ✓ /'; \
    else \
        echo "  ✗ xrizer missing (run: just vr-xrizer)"; \
    fi
    @echo ""
    @echo "Discovery / network:"
    @if systemctl is-active --quiet avahi-daemon; then echo "  ✓ avahi-daemon running"; else echo "  ✗ avahi-daemon not running (run: just vr-avahi)"; fi
    @echo "  PC addresses: $(ip -4 -br addr | grep -v '^lo' | awk '{print $1"="$3}' | tr '\n' ' ')"
    @echo ""
    @echo "Nvidia P-state fix:"
    @if grep -qs wivrn-server "$HOME/.nv/nvidia-application-profiles-rc"; then echo "  ✓ wivrn-server profile present"; else echo "  ✗ missing (run: just vr-nvidia-pstate)"; fi
    @echo ""
    @echo "Active OpenXR runtime:"
    @if [ -e "$HOME/.config/openxr/1/active_runtime.json" ]; then \
        echo "  $(readlink -f $HOME/.config/openxr/1/active_runtime.json)"; \
    else \
        echo "  (none set; WiVRn sets it while a headset is connected)"; \
    fi
    @echo ""
    @echo "GPU:"
    @nvidia-smi --query-gpu=name,driver_version,pstate --format=csv,noheader 2>/dev/null | sed 's/^/  /' || echo "  ⚠ nvidia-smi not available"

# Install VR game examples (optional)
vr-games-demo:
    @echo "=== Free VR Demos on Steam ==="
    @echo ""
    @echo "To install via Steam:"
    @echo "  - The Lab (Valve's VR showcase)"
    @echo "  - Google Earth VR"
    @echo "  - VRChat (social VR)"
    @echo "  - Rec Room (free multiplayer)"
    @echo ""
    @echo "Popular paid VR games:"
    @echo "  - Half-Life: Alyx"
    @echo "  - Beat Saber"
    @echo "  - Superhot VR"
    @echo "  - Boneworks"

# --- Legacy: ALVR + SteamVR (previous setup; kept as a fallback) ---

# Install ALVR (legacy; requires SteamVR from Steam)
vr-alvr-legacy:
    @echo "=== Installing ALVR (legacy) ==="
    @echo "⚠ ALVR's Linux support has stagnated; prefer 'just vr' (WiVRn)."
    yay -S --needed --noconfirm alvr-bin
    @if systemctl is-active --quiet ufw; then sudo ufw allow 9943:9944/tcp; sudo ufw allow 9943:9944/udp; fi
    @echo "Next: install SteamVR from Steam, then run alvr_dashboard"
    @echo "Quest client: ALVR from the Meta Store / GitHub releases (version must match)"

# Quest 3 setup for sideloading and custom content
quest-setup: quest-packages quest-udev
    @echo "✓ Quest 3 setup complete"
    @echo ""
    @echo "Next steps:"
    @echo "  1. Enable Developer Mode on Quest 3:"
    @echo "     - Visit developer.oculus.com and create developer account"
    @echo "     - Open Meta Quest app on smartphone"
    @echo "     - Go to Menu → Devices → [Your Quest 3] → Developer Mode → ON"
    @echo "     - Restart Quest 3"
    @echo "  2. Connect Quest 3 via USB-C cable"
    @echo "  3. Put on headset and accept 'Allow USB debugging' prompt"
    @echo "  4. Check connection: just quest-status"
    @echo "  5. Transfer Synth Riders songs: just quest-synth-push ~/Downloads/*.synth"

# Install ADB and Quest tools
quest-packages:
    @echo "=== Installing Quest 3 Tools ==="
    yay -S --needed --noconfirm android-tools android-udev
    @echo ""
    @echo "ADB version:"
    @adb version | head -1
    @echo ""
    @echo "✓ Quest 3 tools installed"

# Configure udev rules for Quest 3
quest-udev:
    @echo "=== Configuring Quest 3 Permissions ==="
    @if groups | grep -q adbusers; then \
        echo "✓ User already in adbusers group"; \
    else \
        echo "Adding user to adbusers group..."; \
        sudo usermod -aG adbusers $USER; \
        echo "✓ User added to adbusers group"; \
        echo "⚠ Log out and back in for group to take effect"; \
    fi
    @echo ""
    @if [ -f /etc/udev/rules.d/51-quest.rules ]; then \
        echo "✓ Quest udev rules already exist"; \
    else \
        echo "Creating Quest-specific udev rules..."; \
        echo 'SUBSYSTEM=="usb", ATTR{idVendor}=="2833", MODE="0666", GROUP="adbusers", SYMLINK+="quest%n"' | sudo tee /etc/udev/rules.d/51-quest.rules > /dev/null; \
        sudo udevadm control --reload-rules; \
        sudo udevadm trigger; \
        echo "✓ Udev rules configured"; \
    fi

# Check Quest 3 connection status
quest-status:
    @echo "=== Quest 3 Connection Status ==="
    @echo ""
    @echo "USB Devices (Quest shows as vendor 2833, Meta/Oculus):"
    @lsusb | grep -i "2833:\|Oculus\|Meta" || echo "  ⚠ No Quest detected via USB"
    @echo ""
    @echo "ADB Devices:"
    @adb devices
    @echo ""
    @if adb devices | grep -q "device$"; then \
        echo "✓ Quest 3 connected and authorized"; \
        echo ""; \
        echo "Device info:"; \
        adb shell getprop ro.product.model | sed 's/^/  Model: /'; \
        adb shell getprop ro.build.version.release | sed 's/^/  Android: /'; \
    elif adb devices | grep -q "unauthorized"; then \
        echo "⚠ Quest 3 connected but not authorized"; \
        echo "  Put on headset and accept 'Allow USB debugging' dialog"; \
    else \
        echo "✗ No Quest 3 detected"; \
        echo ""; \
        echo "Troubleshooting:"; \
        echo "  - Connect Quest via USB-C cable"; \
        echo "  - Ensure Developer Mode is enabled"; \
        echo "  - Try: adb kill-server && adb start-server"; \
        echo "  - Check permissions: groups | grep adbusers"; \
    fi

# Create Synth Riders folder structure on Quest
quest-synth-init:
    @echo "=== Initializing Synth Riders Folders ==="
    @if ! adb devices | grep -q "device$"; then \
        echo "✗ Quest 3 not connected"; \
        echo "Run: just quest-status"; \
        exit 1; \
    fi
    @echo "Creating /sdcard/SynthRidersUC/CustomSongs/..."
    @adb shell mkdir -p /sdcard/SynthRidersUC/CustomSongs/
    @adb shell mkdir -p /sdcard/SynthRidersUC/Playlist/
    @adb shell mkdir -p /sdcard/SynthRidersUC/CustomStages/
    @adb shell mkdir -p /sdcard/SynthRidersUC/CustomAvatars/
    @echo "✓ Folder structure created"

# Transfer Synth Riders songs to Quest (usage: just quest-synth-push ~/Downloads/*.synth)
quest-synth-push *files:
    @echo "=== Transferring Synth Riders Songs ==="
    @if ! adb devices | grep -q "device$"; then \
        echo "✗ Quest 3 not connected"; \
        echo "Run: just quest-status"; \
        exit 1; \
    fi
    @echo "Ensuring folder exists..."
    @adb shell mkdir -p /sdcard/SynthRidersUC/CustomSongs/ 2>/dev/null || true
    @echo ""
    @count=0; \
    for file in {{files}}; do \
        if [ -f "$file" ]; then \
            echo "Pushing: $(basename $file)"; \
            adb push "$file" /sdcard/SynthRidersUC/CustomSongs/; \
            count=$((count + 1)); \
        fi; \
    done; \
    echo ""; \
    echo "✓ Transferred $count song(s) to Quest 3"; \
    echo ""; \
    echo "Launch Synth Riders on Quest to see new songs"

# Transfer Synth Riders playlists to Quest
quest-synth-playlist *files:
    @echo "=== Transferring Synth Riders Playlists ==="
    @if ! adb devices | grep -q "device$"; then \
        echo "✗ Quest 3 not connected"; \
        echo "Run: just quest-status"; \
        exit 1; \
    fi
    @echo "Ensuring folder exists..."
    @adb shell mkdir -p /sdcard/SynthRidersUC/Playlist/ 2>/dev/null || true
    @echo ""
    @count=0; \
    for file in {{files}}; do \
        if [ -f "$file" ]; then \
            echo "Pushing: $(basename $file)"; \
            adb push "$file" /sdcard/SynthRidersUC/Playlist/; \
            count=$((count + 1)); \
        fi; \
    done; \
    echo ""; \
    echo "✓ Transferred $count playlist(s) to Quest 3"

# List Synth Riders songs on Quest
quest-synth-list:
    @echo "=== Synth Riders Songs on Quest ==="
    @if ! adb devices | grep -q "device$"; then \
        echo "✗ Quest 3 not connected"; \
        exit 1; \
    fi
    @echo ""
    @song_count=$(adb shell ls /sdcard/SynthRidersUC/CustomSongs/ 2>/dev/null | wc -l); \
    echo "Total songs: $song_count"; \
    echo ""; \
    if [ "$song_count" -gt 0 ]; then \
        echo "Recent songs (last 20):"; \
        adb shell ls -t /sdcard/SynthRidersUC/CustomSongs/ | head -20; \
    else \
        echo "No songs found. Transfer with: just quest-synth-push ~/Downloads/*.synth"; \
    fi

# Backup Synth Riders content from Quest
quest-synth-backup:
    @echo "=== Backing Up Synth Riders Content ==="
    @if ! adb devices | grep -q "device$"; then \
        echo "✗ Quest 3 not connected"; \
        exit 1; \
    fi
    @backup_dir=$HOME/synth-riders-backup-$(date +%Y%m%d_%H%M%S); \
    echo "Creating backup directory: $backup_dir"; \
    mkdir -p "$backup_dir"; \
    echo ""; \
    echo "Pulling SynthRidersUC folder..."; \
    adb pull /sdcard/SynthRidersUC/ "$backup_dir/"; \
    echo ""; \
    echo "✓ Backup complete: $backup_dir"

# Clear Synth Riders song cache on Quest
quest-synth-clear-cache:
    @echo "=== Clearing Synth Riders Cache ==="
    @if ! adb devices | grep -q "device$"; then \
        echo "✗ Quest 3 not connected"; \
        exit 1; \
    fi
    @read -p "This will delete the song database cache. Continue? [y/N] " confirm && [ "$confirm" = "y" ] || exit 1
    @echo "Deleting SynthDB..."
    @adb shell rm /sdcard/SynthRidersUC/SynthDB 2>/dev/null || echo "Cache already clear"
    @echo "✓ Cache cleared. Relaunch Synth Riders to rebuild database"

# Install SideQuest (GUI for Quest sideloading)
quest-sidequest:
    @echo "=== Installing SideQuest ==="
    @if command -v sidequest > /dev/null 2>&1; then \
        echo "✓ SideQuest already installed"; \
    else \
        echo "Installing SideQuest from AUR..."; \
        yay -S --needed --noconfirm sidequest-bin; \
        echo "✓ SideQuest installed"; \
    fi
    @echo ""
    @echo "Launch with: sidequest"
    @echo "Or find 'SideQuest' in your application menu"

# Grant storage permissions to Quest apps (needed for Android 12+)
quest-grant-storage appid:
    @echo "=== Granting Storage Permissions ==="
    @if ! adb devices | grep -q "device$"; then \
        echo "✗ Quest 3 not connected"; \
        exit 1; \
    fi
    @echo "Granting MANAGE_EXTERNAL_STORAGE to {{appid}}..."
    @adb shell appops set --uid {{appid}} MANAGE_EXTERNAL_STORAGE allow
    @echo "✓ Storage permissions granted"

# Common Quest troubleshooting steps
quest-troubleshoot:
    @echo "=== Quest 3 Troubleshooting ==="
    @echo ""
    @echo "Restarting ADB server..."
    @adb kill-server
    @sleep 1
    @adb start-server
    @echo ""
    @echo "Checking connection..."
    @adb devices
    @echo ""
    @echo "USB device info:"
    @lsusb | grep -i "2833:\|Oculus\|Meta" || echo "No Quest detected"
    @echo ""
    @echo "Udev rules:"
    @if [ -f /etc/udev/rules.d/51-quest.rules ]; then \
        echo "✓ Quest rules exist"; \
        cat /etc/udev/rules.d/51-quest.rules; \
    else \
        echo "✗ Quest rules missing (run: just quest-udev)"; \
    fi
    @echo ""
    @echo "User groups:"
    @groups | grep -o adbusers || echo "⚠ Not in adbusers group (run: just quest-udev and re-login)"
    @echo ""
    @echo "If still not working:"
    @echo "  1. Try a different USB cable (must be data cable, not charge-only)"
    @echo "  2. Try a different USB port (prefer USB 3.0 on motherboard)"
    @echo "  3. Put on headset and revoke authorizations:"
    @echo "     Settings → System → Developer → Revoke USB debugging authorizations"
    @echo "  4. Reconnect cable and accept new authorization prompt"

# Configure git with user information
dev-git:
    @echo "=== Configuring Git ==="
    @echo "Setting git user email to heffrey78@gmail.com..."
    git config --global user.email "heffrey78@gmail.com"
    @echo "Setting git user name..."
    @if git config --global user.name > /dev/null 2>&1; then \
        echo "✓ Git user name already set to: $(git config --global user.name)"; \
    else \
        read -p "Enter your full name for git commits: " name; \
        git config --global user.name "$name"; \
        echo "✓ Git user name set to: $name"; \
    fi
    @echo ""
    @echo "Setting default branch name to 'main'..."
    git config --global init.defaultBranch main
    @echo ""
    @echo "Setting pull strategy to rebase..."
    git config --global pull.rebase false
    @echo ""
    @if command -v gh > /dev/null; then \
        echo "Configuring GitHub CLI as git credential helper..."; \
        gh auth setup-git; \
        echo "✓ GitHub credential helper configured"; \
    else \
        echo "⚠ GitHub CLI not installed, skipping credential setup"; \
        echo "  Install with: just dev-gh, then run: gh auth login"; \
    fi
    @echo ""
    @echo "✓ Git configuration complete"
    @echo ""
    @echo "Current git config:"
    @git config --global --list | grep -E "^user\.(name|email)" | sed 's/^/  /'
    @git config --global --list | grep -E "^init\.defaultBranch" | sed 's/^/  /'

# Development tools
dev-tools: dev-git dev-core dev-docker dev-languages dev-gh
    @echo "✓ Development tools installed"

# Install core development tools
dev-core:
    @echo "=== Installing Core Dev Tools ==="
    yay -S --needed --noconfirm git base-devel cmake ninja gdb
    @echo "✓ Core tools installed"

# Install and configure Docker
dev-docker:
    @echo "=== Installing Docker ==="
    yay -S --needed --noconfirm docker docker-compose docker-buildx
    sudo systemctl enable docker
    sudo systemctl start docker || true
    @echo ""
    @if groups | grep -q docker; then \
        echo "✓ User already in docker group"; \
    else \
        echo "Adding user to docker group..."; \
        sudo usermod -aG docker $USER; \
        echo "⚠ Log out and back in for docker group to take effect"; \
    fi
    @echo "✓ Docker installed"

# Install programming languages and runtimes
dev-languages:
    @echo "=== Installing Languages ==="
    yay -S --needed --noconfirm python python-pip rust go
    @echo "✓ Languages installed"
    @echo ""
    @echo "Node.js: Use nvm to install versions"
    @echo "  nvm install --lts"
    @echo "  nvm install node"

# Install VS Code with recommended extensions
dev-vscode: dev-vscode-install dev-vscode-extensions-prompt
    @echo "✓ VS Code setup complete"
    @echo ""
    @echo "Launch with: code"
    @echo "Documentation: https://code.visualstudio.com/docs"

# Install VS Code binary
dev-vscode-install:
    @echo "=== Installing VS Code ==="
    yay -S --needed --noconfirm visual-studio-code-bin
    @echo "✓ VS Code installed"

# Prompt for optional extensions
dev-vscode-extensions-prompt:
    @echo ""
    @echo "Install recommended extensions? (requires code to be in PATH)"
    @echo "Run: just dev-vscode-extensions"

# Install recommended extensions for development
dev-vscode-extensions:
    @echo "=== Installing VS Code Extensions ==="
    @echo ""
    @echo "Core Extensions:"
    code --install-extension editorconfig.editorconfig
    code --install-extension eamodio.gitlens
    @echo ""
    @echo "Docker:"
    code --install-extension ms-azuretools.vscode-docker
    @echo ""
    @echo "Node.js/JavaScript/TypeScript:"
    code --install-extension dbaeumer.vscode-eslint
    code --install-extension esbenp.prettier-vscode
    @echo ""
    @echo "Python:"
    code --install-extension ms-python.python
    code --install-extension ms-python.vscode-pylance
    @echo ""
    @echo "Rust:"
    code --install-extension rust-lang.rust-analyzer
    @echo ""
    @echo "Go:"
    code --install-extension golang.go
    @echo ""
    @echo "✓ Extensions installed"
    @echo ""
    @echo "Additional recommended extensions:"
    @echo "  - GitHub Copilot: code --install-extension github.copilot"
    @echo "  - Remote SSH: code --install-extension ms-vscode-remote.remote-ssh"
    @echo "  - Live Share: code --install-extension ms-vsliveshare.vsliveshare"

# Install Google Chrome
dev-chrome:
    @echo "=== Installing Google Chrome ==="
    @if command -v google-chrome-stable > /dev/null; then \
        echo "✓ Google Chrome already installed"; \
        google-chrome-stable --version; \
    else \
        echo "Installing Google Chrome from AUR..."; \
        yay -S --needed --noconfirm google-chrome; \
        echo "✓ Google Chrome installed"; \
    fi
    @echo ""
    @echo "Launch with: google-chrome-stable"
    @echo "Or find 'Google Chrome' in your application menu"

# Install modern CLI tools
dev-cli-tools:
    @echo "=== Installing Modern CLI Tools ==="
    yay -S --needed --noconfirm ripgrep fd bat eza tmux lazygit lazydocker github-cli
    @echo "✓ CLI tools installed"

# Install and authenticate GitHub CLI
dev-gh:
    @echo "=== Installing GitHub CLI ==="
    yay -S --needed --noconfirm github-cli
    @echo "✓ GitHub CLI installed"
    @echo ""
    @echo "To authenticate with GitHub, run:"
    @echo "  gh auth login"

# Install database tools
dev-databases:
    @echo "=== Installing Databases ==="
    yay -S --needed --noconfirm postgresql redis
    @echo ""
    @echo "To enable PostgreSQL:"
    @echo "  sudo systemctl enable postgresql"
    @echo "  sudo systemctl start postgresql"

# Install and configure nvm
dev-nvm:
    @echo "=== Installing nvm ==="
    @if [ -d "$HOME/.nvm" ]; then \
        echo "✓ nvm already installed"; \
    else \
        echo "Installing nvm..."; \
        curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash; \
        echo "✓ nvm installed"; \
    fi
    @echo ""
    @echo "Installing fisher and nvm plugin for fish shell..."
    @if command -v fish > /dev/null; then \
        fish -c "curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source && fisher install jorgebucaran/fisher" || true; \
        fish -c "fisher install jorgebucaran/nvm.fish" || true; \
        echo "✓ Fish shell nvm plugin installed"; \
    else \
        echo "⚠ Fish shell not found, skipping fish nvm plugin"; \
    fi
    @echo ""
    @echo "⚠ Restart your shell to use nvm"

# Install Node.js via nvm
dev-node: dev-nvm
    @echo "=== Installing Node.js via nvm ==="
    @bash -c "source $HOME/.nvm/nvm.sh && nvm install --lts && nvm install node && nvm alias default lts/* && nvm use default"
    @echo "✓ Node.js installed"
    @echo ""
    @echo "Installed versions:"
    @bash -c "source $HOME/.nvm/nvm.sh && nvm list"

# Install Claude CLI
dev-claude: dev-node
    @echo "=== Installing Claude CLI ==="
    @bash -c "source $HOME/.nvm/nvm.sh && nvm use default && npm install -g @anthropic-ai/claude-code"
    @echo "✓ Claude CLI installed"
    @echo ""
    @echo "Run 'claude' to get started"
    @echo "Documentation: https://docs.claude.com/claude-code"

# Install .NET SDK and development tools
dev-dotnet: dev-dotnet-sdk dev-dotnet-tools dev-dotnet-verify
    @echo "✓ .NET development setup complete"
    @echo ""
    @echo "Quick start:"
    @echo "  Create new console app: dotnet new console -n MyApp"
    @echo "  Create new web API: dotnet new webapi -n MyApi"
    @echo "  Run project: dotnet run"
    @echo "  Build: dotnet build"
    @echo "  Test: dotnet test"
    @echo ""
    @echo "Documentation: https://learn.microsoft.com/en-us/dotnet/"

# Install .NET SDK
dev-dotnet-sdk:
    @echo "=== Installing .NET SDK ==="
    @if command -v dotnet > /dev/null; then \
        echo "✓ .NET SDK already installed"; \
        dotnet --version | sed 's/^/  Current version: /'; \
        echo "  Checking for updates..."; \
        yay -S --needed --noconfirm dotnet-sdk aspnet-runtime; \
    else \
        echo "Installing .NET SDK and ASP.NET runtime..."; \
        yay -S --needed --noconfirm dotnet-sdk aspnet-runtime; \
        echo "✓ .NET SDK installed"; \
    fi
    @echo ""
    @echo "Installed .NET SDKs:"
    @dotnet --list-sdks | sed 's/^/  /'
    @echo ""
    @echo "Installed runtimes:"
    @dotnet --list-runtimes | sed 's/^/  /'

# Install .NET development tools
dev-dotnet-tools:
    @echo "=== Installing .NET Development Tools ==="
    @echo ""
    @echo "Installing global tools..."
    @echo "  - dotnet-ef (Entity Framework Core tools)"
    @dotnet tool install --global dotnet-ef --version 9.* > /dev/null 2>&1 || dotnet tool update --global dotnet-ef
    @echo "  - dotnet-outdated (check outdated packages)"
    @dotnet tool install --global dotnet-outdated-tool > /dev/null 2>&1 || dotnet tool update --global dotnet-outdated-tool
    @echo "  - dotnet-format (code formatter)"
    @dotnet tool install --global dotnet-format > /dev/null 2>&1 || dotnet tool update --global dotnet-format
    @echo "  - dotnet-reportgenerator-globaltool (test coverage reports)"
    @dotnet tool install --global dotnet-reportgenerator-globaltool > /dev/null 2>&1 || dotnet tool update --global dotnet-reportgenerator-globaltool
    @echo ""
    @echo "✓ Global tools installed"
    @echo ""
    @echo "Installed tools:"
    @dotnet tool list -g | grep -v "^Package Id" | grep -v "^-" | sed 's/^/  /'

# Install .NET templates
dev-dotnet-templates:
    @echo "=== Installing Additional .NET Templates ==="
    @echo "Installing common templates..."
    @dotnet new install Microsoft.AspNetCore.SpaTemplates > /dev/null 2>&1 || true
    @echo "✓ Templates installed"
    @echo ""
    @echo "View all templates: dotnet new list"

# Verify .NET installation
dev-dotnet-verify:
    @echo "=== Verifying .NET Installation ==="
    @echo ""
    @echo "Version:"
    @dotnet --version | sed 's/^/  SDK: /'
    @echo ""
    @echo "Info:"
    @dotnet --info | head -20
    @echo ""
    @echo "Available project templates (common):"
    @dotnet new list | grep -E "console|webapi|mvc|blazor|classlib|xunit|nunit" | sed 's/^/  /'
    @echo ""
    @echo "✓ Verification complete"

# Create a new .NET project with prompts
dev-dotnet-new:
    @echo "=== Create New .NET Project ==="
    @echo ""
    @echo "Common project types:"
    @echo "  1. console     - Console application"
    @echo "  2. webapi      - ASP.NET Core Web API"
    @echo "  3. mvc         - ASP.NET Core MVC web app"
    @echo "  4. blazorserver - Blazor Server app"
    @echo "  5. blazorwasm   - Blazor WebAssembly app"
    @echo "  6. classlib    - Class library"
    @echo "  7. xunit       - xUnit test project"
    @echo "  8. nunit       - NUnit test project"
    @echo ""
    @read -p "Enter template name (e.g., console, webapi): " template; \
    read -p "Enter project name: " name; \
    if [ -n "$name" ] && [ -n "$template" ]; then \
        echo ""; \
        echo "Creating $template project: $name"; \
        dotnet new $template -n $name; \
        echo ""; \
        echo "✓ Project created in ./$name"; \
        echo ""; \
        echo "Next steps:"; \
        echo "  cd $name"; \
        echo "  dotnet run"; \
    else \
        echo "Project creation cancelled"; \
    fi

# Update .NET SDK
dev-dotnet-update:
    @echo "=== Updating .NET SDK ==="
    yay -Syu --needed dotnet-sdk aspnet-runtime
    @echo ""
    @echo "Updating global tools..."
    @dotnet tool update --global dotnet-ef
    @dotnet tool update --global dotnet-outdated-tool
    @dotnet tool update --global dotnet-format
    @dotnet tool update --global dotnet-reportgenerator-globaltool
    @echo "✓ .NET SDK and tools updated"

# Install VS Code extensions for .NET
dev-dotnet-vscode:
    @echo "=== Installing VS Code Extensions for .NET ==="
    @if ! command -v code > /dev/null; then \
        echo "✗ VS Code not installed"; \
        echo "Install with: just dev-vscode"; \
        exit 1; \
    fi
    @echo ""
    @echo "Installing .NET extensions..."
    code --install-extension ms-dotnettools.csharp
    code --install-extension ms-dotnettools.csdevkit
    code --install-extension ms-dotnettools.vscode-dotnet-runtime
    code --install-extension jchannon.csharpextensions
    code --install-extension kreativ-software.csharpextensions
    @echo ""
    @echo "Installing additional helpful extensions..."
    code --install-extension formulahendry.dotnet-test-explorer
    code --install-extension patcx.vscode-nuget-gallery
    @echo ""
    @echo "✓ VS Code extensions installed"
    @echo ""
    @echo "Recommended settings for .NET development:"
    @echo "  - OmniSharp: Enable all analyzers"
    @echo "  - Format on save: Enabled"
    @echo "  - IntelliSense: Enabled"

# Install JetBrains Rider (premium .NET IDE)
dev-dotnet-rider:
    @echo "=== Installing JetBrains Rider ==="
    @if command -v rider > /dev/null 2>&1; then \
        echo "✓ Rider already installed"; \
        rider --version 2>/dev/null || true; \
    else \
        echo "Installing Rider from AUR..."; \
        yay -S --needed --noconfirm rider; \
        echo "✓ Rider installed"; \
    fi
    @echo ""
    @echo "Launch with: rider"
    @echo "Or find 'Rider' in your application menu"
    @echo ""
    @echo "Note: Rider requires a license (free 30-day trial available)"
    @echo "      https://www.jetbrains.com/rider/buy/"

# Check .NET development environment status
dev-dotnet-status:
    @echo "=== .NET Development Status ==="
    @echo ""
    @echo "SDK:"
    @if command -v dotnet > /dev/null; then \
        echo "  ✓ .NET SDK installed"; \
        echo "    Version: $(dotnet --version)"; \
        echo ""; \
        echo "  Installed SDKs:"; \
        dotnet --list-sdks | sed 's/^/    /'; \
        echo ""; \
        echo "  Installed runtimes:"; \
        dotnet --list-runtimes | sed 's/^/    /'; \
    else \
        echo "  ✗ .NET SDK not installed (run: just dev-dotnet)"; \
    fi
    @echo ""
    @echo "Global Tools:"
    @if command -v dotnet > /dev/null; then \
        if dotnet tool list -g | grep -q dotnet-ef; then \
            echo "  ✓ dotnet-ef"; \
        else \
            echo "  ✗ dotnet-ef (run: just dev-dotnet-tools)"; \
        fi; \
        if dotnet tool list -g | grep -q dotnet-outdated; then \
            echo "  ✓ dotnet-outdated"; \
        else \
            echo "  ✗ dotnet-outdated (run: just dev-dotnet-tools)"; \
        fi; \
        if dotnet tool list -g | grep -q dotnet-format; then \
            echo "  ✓ dotnet-format"; \
        else \
            echo "  ✗ dotnet-format (run: just dev-dotnet-tools)"; \
        fi; \
    fi
    @echo ""
    @echo "IDEs:"
    @if command -v code > /dev/null; then \
        if code --list-extensions | grep -q ms-dotnettools.csharp; then \
            echo "  ✓ VS Code with C# extension"; \
        else \
            echo "  ⚠ VS Code installed but missing C# extension"; \
            echo "    Run: just dev-dotnet-vscode"; \
        fi; \
    else \
        echo "  ✗ VS Code not installed (run: just dev-vscode)"; \
    fi
    @if command -v rider > /dev/null 2>&1; then \
        echo "  ✓ JetBrains Rider installed"; \
    else \
        echo "  ✗ Rider not installed (optional, run: just dev-dotnet-rider)"; \
    fi

# Install Google Antigravity (AI-powered IDE)
dev-antigravity:
    @echo "=== Installing Google Antigravity ==="
    @if command -v antigravity > /dev/null 2>&1; then \
        echo "✓ Antigravity already installed"; \
        antigravity --version 2>/dev/null || true; \
    else \
        echo "Installing Antigravity from AUR..."; \
        yay -S --needed --noconfirm antigravity-bin; \
        echo "✓ Antigravity installed"; \
    fi
    @echo ""
    @echo "Launch with: antigravity"
    @echo "Or find 'Antigravity' in your application menu"

# Check Antigravity status
dev-antigravity-status:
    @echo "=== Antigravity Status ==="
    @if command -v antigravity > /dev/null 2>&1; then \
        echo "✓ Antigravity installed"; \
        echo "  Location: $(which antigravity)"; \
        antigravity --version 2>/dev/null | sed 's/^/  /' || true; \
        pacman -Qi antigravity-bin 2>/dev/null | grep -E "^(Name|Version|Install Date):" | sed 's/^/  /'; \
    else \
        echo "✗ Antigravity not installed"; \
        echo "  Install with: just dev-antigravity"; \
    fi

# Update Antigravity to latest version
dev-antigravity-update:
    @echo "=== Updating Antigravity ==="
    yay -Syu --needed antigravity-bin
    @echo "✓ Antigravity updated"

# Uninstall Antigravity
dev-antigravity-uninstall:
    @echo "=== Uninstalling Antigravity ==="
    yay -Rns antigravity-bin
    @echo "✓ Antigravity uninstalled"

# Install lifecycle-mcp globally
dev-lifecycle-mcp: dev-languages
    @echo "=== Installing Lifecycle MCP Server ==="
    @if command -v lifecycle-mcp > /dev/null; then \
        echo "✓ lifecycle-mcp already installed"; \
        lifecycle-mcp --version 2>/dev/null || echo "  (installed via pip)"; \
    else \
        echo "Installing lifecycle-mcp from GitHub..."; \
        if command -v uv > /dev/null; then \
            echo "Using uv tool..."; \
            uv tool install git+https://github.com/heffrey78/lifecycle-mcp.git; \
        else \
            echo "Using pip..."; \
            pip install --user git+https://github.com/heffrey78/lifecycle-mcp.git; \
        fi; \
        echo "✓ lifecycle-mcp installed globally"; \
    fi
    @echo ""
    @echo "Configure for Claude Code:"
    @echo "  claude mcp add lifecycle lifecycle-mcp"
    @echo ""
    @echo "Or manually in Claude Desktop config:"
    @echo "  Add to ~/.config/Claude/claude_desktop_config.json:"
    @echo '  "lifecycle": { "command": "lifecycle-mcp" }'

# Update lifecycle-mcp to latest version
dev-lifecycle-mcp-update:
    @echo "=== Updating Lifecycle MCP Server ==="
    @if command -v uv > /dev/null; then \
        echo "Using uv tool..."; \
        uv tool install --force git+https://github.com/heffrey78/lifecycle-mcp.git; \
    else \
        echo "Using pip..."; \
        pip install --user --upgrade --force-reinstall git+https://github.com/heffrey78/lifecycle-mcp.git; \
    fi
    @echo "✓ lifecycle-mcp updated"

# Uninstall lifecycle-mcp
dev-lifecycle-mcp-uninstall:
    @echo "=== Uninstalling Lifecycle MCP Server ==="
    @if command -v uv > /dev/null && uv tool list | grep -q lifecycle-mcp; then \
        uv tool uninstall lifecycle-mcp; \
        echo "✓ lifecycle-mcp uninstalled (uv tool)"; \
    elif pip show lifecycle-mcp > /dev/null 2>&1; then \
        pip uninstall -y lifecycle-mcp; \
        echo "✓ lifecycle-mcp uninstalled (pip)"; \
    else \
        echo "⚠ lifecycle-mcp not found"; \
    fi

# Check lifecycle-mcp status
dev-lifecycle-mcp-status:
    @echo "=== Lifecycle MCP Status ==="
    @echo ""
    @if command -v lifecycle-mcp > /dev/null; then \
        echo "✓ lifecycle-mcp installed"; \
        echo "  Location: $(which lifecycle-mcp)"; \
        echo ""; \
        if uv tool list 2>/dev/null | grep -q lifecycle-mcp; then \
            echo "  Installation method: uv tool"; \
            uv tool list | grep lifecycle-mcp; \
        elif pip show lifecycle-mcp > /dev/null 2>&1; then \
            echo "  Installation method: pip"; \
            pip show lifecycle-mcp | grep -E "^(Name|Version|Location):"; \
        fi; \
        echo ""; \
        echo "MCP Configuration:"; \
        if [ -f ~/.config/Claude/claude_desktop_config.json ]; then \
            if grep -q lifecycle ~/.config/Claude/claude_desktop_config.json 2>/dev/null; then \
                echo "  ✓ Configured in Claude Desktop"; \
            else \
                echo "  ✗ Not configured in Claude Desktop"; \
            fi; \
        fi; \
        if command -v claude > /dev/null; then \
            echo ""; \
            echo "Claude Code MCP Servers:"; \
            claude mcp list 2>/dev/null | grep -A1 lifecycle || echo "  ✗ Not configured in Claude Code"; \
        fi; \
    else \
        echo "✗ lifecycle-mcp not installed"; \
        echo "  Install with: just dev-lifecycle-mcp"; \
    fi

# Install and configure NordVPN
nordvpn: nordvpn-install nordvpn-setup
    @echo "✓ NordVPN setup complete"
    @echo ""
    @echo "To connect:"
    @echo "  just nordvpn-connect"
    @echo "To connect to specific country:"
    @echo "  nordvpn connect <country>"
    @echo ""
    @echo "Login first with: nordvpn login"

# Install NordVPN package
nordvpn-install:
    @echo "=== Installing NordVPN ==="
    @if pacman -Qs nordvpn-bin > /dev/null 2>&1; then \
        echo "✓ NordVPN already installed"; \
    else \
        echo "Installing NordVPN from AUR..."; \
        yay -S --needed --noconfirm nordvpn-bin; \
        echo "✓ NordVPN installed"; \
    fi

# Configure NordVPN service
nordvpn-setup:
    @echo "=== Configuring NordVPN Service ==="
    sudo systemctl enable nordvpnd.service
    sudo systemctl start nordvpnd.service
    @if groups | grep -q nordvpn; then \
        echo "✓ User already in nordvpn group"; \
    else \
        echo "Adding user to nordvpn group..."; \
        sudo usermod -aG nordvpn $USER; \
        echo "⚠ Log out and back in for nordvpn group to take effect"; \
    fi
    @echo "✓ NordVPN service configured"
    @echo ""
    @echo "Login with: nordvpn login"

# Connect to NordVPN (best server)
nordvpn-connect:
    @echo "=== Connecting to NordVPN ==="
    nordvpn connect

# Disconnect from NordVPN
nordvpn-disconnect:
    @echo "=== Disconnecting from NordVPN ==="
    nordvpn disconnect

# Check NordVPN status
nordvpn-status:
    @echo "=== NordVPN Status ==="
    @echo ""
    @echo "Service:"
    @systemctl status nordvpnd.service --no-pager | head -5
    @echo ""
    @echo "Connection:"
    @nordvpn status || echo "Not logged in. Run: nordvpn login"
    @echo ""
    @echo "Settings:"
    @nordvpn settings || true

# Login to NordVPN
nordvpn-login:
    @echo "=== NordVPN Login ==="
    nordvpn login

# List available NordVPN countries
nordvpn-countries:
    @echo "=== Available Countries ==="
    nordvpn countries

# Install Discord
discord: discord-install
    @echo "✓ Discord setup complete"
    @echo ""
    @echo "Launch with: just discord-launch"
    @echo "Or find 'Discord' in your application menu"

# Install Discord package
discord-install:
    @echo "=== Installing Discord ==="
    @if pacman -Qs "^discord " > /dev/null 2>&1; then \
        echo "✓ Discord already installed"; \
    else \
        echo "Installing Discord from official repos..."; \
        yay -S --needed --noconfirm discord; \
        echo "✓ Discord installed"; \
    fi

# Launch Discord
discord-launch:
    @echo "=== Launching Discord ==="
    @if command -v discord > /dev/null; then \
        discord & \
    else \
        echo "✗ Discord not installed"; \
        echo "Run: just discord"; \
    fi

# Check Discord status
discord-status:
    @echo "=== Discord Status ==="
    @if pacman -Qs "^discord " > /dev/null 2>&1; then \
        echo "✓ Discord installed"; \
        pacman -Qi discord | grep "Version" | sed 's/^/  /'; \
    else \
        echo "✗ Discord not installed"; \
        echo "Run: just discord"; \
    fi

# Install and configure Mesh (MeshCentral Agent)
mesh: mesh-prompt
    @echo "✓ Mesh setup instructions provided"

# Mesh installation instructions
mesh-prompt:
    @echo "=== MeshCentral Agent Installation ==="
    @echo ""
    @echo "MeshCentral is typically installed by connecting to a MeshCentral server."
    @echo ""
    @echo "Installation methods:"
    @echo "  1. Browser-based: Get invite link from your MeshCentral server admin"
    @echo "  2. Manual: Download agent from your server's mesh page"
    @echo "  3. Command-line: Use server-specific installation URL"
    @echo ""
    @echo "Common installation URL format:"
    @echo "  wget 'https://your-meshcentral-server/meshagents?id=XXXX' -O ./meshagent && chmod 755 ./meshagent && sudo ./meshagent -install"
    @echo ""
    @read -p "Do you have a MeshCentral server URL? [y/N] " confirm; \
    if [ "$confirm" = "y" ]; then \
        read -p "Enter your MeshCentral installation URL: " mesh_url; \
        if [ -n "$mesh_url" ]; then \
            just mesh-install "$mesh_url"; \
        fi; \
    else \
        echo ""; \
        echo "Visit your MeshCentral server's web interface to get the agent URL"; \
        echo "Or contact your server administrator"; \
    fi

# Install Mesh agent from URL
mesh-install url:
    @echo "=== Installing MeshCentral Agent ==="
    @echo "Downloading from: {{url}}"
    wget '{{url}}' -O /tmp/meshagent
    chmod 755 /tmp/meshagent
    sudo /tmp/meshagent -install
    @echo "✓ MeshCentral agent installed"
    @echo ""
    @echo "Check status: just mesh-status"

# Check Mesh agent status
mesh-status:
    @echo "=== MeshCentral Agent Status ==="
    @if [ -f /usr/local/mesh_services/meshagent/meshagent ]; then \
        echo "✓ Mesh agent installed"; \
        echo ""; \
        sudo systemctl status meshagent --no-pager | head -10 || echo "Service not running"; \
    else \
        echo "✗ Mesh agent not installed"; \
        echo "Run: just mesh"; \
    fi

# Uninstall Mesh agent
mesh-uninstall:
    @echo "=== Uninstalling MeshCentral Agent ==="
    @if [ -f /usr/local/mesh_services/meshagent/meshagent ]; then \
        sudo /usr/local/mesh_services/meshagent/meshagent -uninstall; \
        echo "✓ Mesh agent uninstalled"; \
    else \
        echo "✗ Mesh agent not installed"; \
    fi

# Install Hyprland (tiling Wayland compositor)
hyprland: hyprland-install hyprland-deps hyprland-status
    @echo "✓ Hyprland setup complete"
    @echo ""
    @echo "To use Hyprland:"
    @echo "  1. Log out of your current session"
    @echo "  2. Select 'Hyprland' from the session menu at login"
    @echo "  3. Default config: ~/.config/hypr/hyprland.conf"
    @echo ""
    @echo "Resources:"
    @echo "  - Wiki: https://wiki.hypr.land/"
    @echo "  - Config examples: https://github.com/hyprland-community/awesome-hyprland"
    @echo "  - Status: just hyprland-status"

# Install Hyprland package
hyprland-install:
    @echo "=== Installing Hyprland ==="
    @if pacman -Qs "^hyprland " > /dev/null 2>&1; then \
        echo "✓ Hyprland already installed"; \
    else \
        echo "Installing Hyprland from official repos..."; \
        yay -S --needed --noconfirm hyprland; \
        echo "✓ Hyprland installed"; \
    fi

# Install Hyprland ecosystem and recommended tools
hyprland-deps:
    @echo "=== Installing Hyprland Dependencies & Tools ==="
    @echo "Installing core ecosystem..."
    yay -S --needed --noconfirm \
        xdg-desktop-portal-hyprland \
        qt5-wayland qt6-wayland \
        hyprpaper hyprlock hypridle \
        waybar \
        wofi \
        kitty \
        dunst \
        grim slurp \
        wl-clipboard \
        polkit-kde-agent \
        pipewire wireplumber
    @echo "✓ Core dependencies installed"
    @echo ""
    @echo "Optional tools (install separately if needed):"
    @echo "  - File manager: thunar dolphin"
    @echo "  - Terminal: alacritty foot wezterm"
    @echo "  - App launcher: rofi-wayland fuzzel"
    @echo "  - Screenshot: swappy"
    @echo "  - Screen recording: wf-recorder obs-studio"
    @echo "  - Network: nm-applet"
    @echo "  - Audio: pavucontrol"

# Install optional Hyprland tools
hyprland-extras:
    @echo "=== Installing Optional Hyprland Tools ==="
    yay -S --needed --noconfirm \
        thunar \
        alacritty \
        rofi-wayland \
        swaylock-effects \
        swayidle \
        wlogout \
        network-manager-applet \
        pavucontrol \
        blueman \
        swappy \
        wf-recorder
    @echo "✓ Optional tools installed"

# Create default Hyprland configuration
hyprland-config:
    @echo "=== Setting up Hyprland Configuration ==="
    @if [ -f ~/.config/hypr/hyprland.conf ]; then \
        echo "⚠ Config already exists at ~/.config/hypr/hyprland.conf"; \
        echo "Backup will be created..."; \
        cp ~/.config/hypr/hyprland.conf ~/.config/hypr/hyprland.conf.bak; \
        echo "✓ Backup created: ~/.config/hypr/hyprland.conf.bak"; \
    else \
        echo "Creating default configuration..."; \
        mkdir -p ~/.config/hypr; \
        hyprland --config - --version > /dev/null 2>&1 || echo "# Hyprland configuration" > ~/.config/hypr/hyprland.conf; \
        echo "✓ Default config created"; \
    fi
    @echo ""
    @echo "Edit config with: nvim ~/.config/hypr/hyprland.conf"
    @echo "Or: code ~/.config/hypr/hyprland.conf"

# Check Hyprland installation status
hyprland-status:
    @echo "=== Hyprland Status ==="
    @echo ""
    @echo "Installation:"
    @if command -v Hyprland > /dev/null; then \
        echo "  ✓ Hyprland installed"; \
        Hyprland --version 2>&1 | head -1 | sed 's/^/    /'; \
    else \
        echo "  ✗ Hyprland not installed (run: just hyprland)"; \
    fi
    @echo ""
    @echo "Core Components:"
    @if command -v waybar > /dev/null; then \
        echo "  ✓ Waybar (status bar)"; \
    else \
        echo "  ✗ Waybar missing"; \
    fi
    @if command -v wofi > /dev/null; then \
        echo "  ✓ Wofi (app launcher)"; \
    else \
        echo "  ✗ Wofi missing"; \
    fi
    @if command -v hyprlock > /dev/null; then \
        echo "  ✓ Hyprlock (screen locker)"; \
    else \
        echo "  ✗ Hyprlock missing"; \
    fi
    @if command -v hyprpaper > /dev/null; then \
        echo "  ✓ Hyprpaper (wallpaper)"; \
    else \
        echo "  ✗ Hyprpaper missing"; \
    fi
    @echo ""
    @echo "Configuration:"
    @if [ -f ~/.config/hypr/hyprland.conf ]; then \
        echo "  ✓ Config file exists"; \
        echo "    Location: ~/.config/hypr/hyprland.conf"; \
    else \
        echo "  ⚠ No config file (will use defaults)"; \
        echo "    Run: just hyprland-config"; \
    fi
    @echo ""
    @echo "Session:"
    @if [ "$XDG_CURRENT_DESKTOP" = "Hyprland" ]; then \
        echo "  ✓ Currently running Hyprland"; \
        echo "    Session type: $XDG_SESSION_TYPE"; \
    else \
        echo "  ℹ Not currently in Hyprland session"; \
        echo "    Current desktop: $XDG_CURRENT_DESKTOP"; \
        echo "    Log out and select Hyprland at login screen"; \
    fi

# Switch to Hyprland session (create instructions)
hyprland-switch:
    @echo "=== Switch to Hyprland ==="
    @echo ""
    @if [ "$XDG_CURRENT_DESKTOP" = "Hyprland" ]; then \
        echo "✓ Already running Hyprland!"; \
    else \
        echo "To switch to Hyprland:"; \
        echo "  1. Save your work and close applications"; \
        echo "  2. Log out from your current session"; \
        echo "  3. At the login screen, find the session selector"; \
        echo "     (usually a gear icon or dropdown menu)"; \
        echo "  4. Select 'Hyprland' from the list"; \
        echo "  5. Enter your password and log in"; \
        echo ""; \
        echo "First time setup:"; \
        echo "  - Press SUPER+Q to open terminal (Kitty)"; \
        echo "  - Press SUPER+R to launch apps (Wofi)"; \
        echo "  - Press SUPER+M to exit Hyprland"; \
        echo "  - Edit config: ~/.config/hypr/hyprland.conf"; \
    fi

# Uninstall Hyprland
hyprland-uninstall:
    @echo "=== Uninstalling Hyprland ==="
    @echo ""
    @read -p "Remove Hyprland and dependencies? [y/N] " confirm && [ "$confirm" = "y" ] || exit 1
    @echo "Removing Hyprland..."
    yay -Rns hyprland hyprpaper hyprlock hypridle waybar wofi dunst
    @echo ""
    @read -p "Remove config files? [y/N] " confirm; \
    if [ "$confirm" = "y" ]; then \
        echo "Backing up config..."; \
        [ -d ~/.config/hypr ] && mv ~/.config/hypr ~/.config/hypr.backup.$(date +%Y%m%d_%H%M%S); \
        echo "✓ Config backed up"; \
    fi
    @echo "✓ Hyprland uninstalled"

# Install Oriedita (origami design software)
oriedita: oriedita-install oriedita-desktop
    @echo "✓ Oriedita setup complete"
    @echo ""
    @echo "Launch with: just oriedita-launch"
    @echo "Or find 'Oriedita' in your application menu"

# Install Oriedita portable version
oriedita-install:
    @echo "=== Installing Oriedita ==="
    @if [ -d ~/.local/share/oriedita ]; then \
        echo "✓ Oriedita already installed"; \
    else \
        echo "Downloading Oriedita portable (version 1.1.3)..."; \
        mkdir -p /tmp/oriedita-install; \
        wget -O /tmp/oriedita-install/oriedita.zip https://github.com/oriedita/oriedita/releases/download/v1.1.3/Oriedita.Portable.Linux.1.1.3.zip; \
        echo "Extracting..."; \
        unzip -q /tmp/oriedita-install/oriedita.zip -d /tmp/oriedita-install; \
        mkdir -p ~/.local/share; \
        mv /tmp/oriedita-install/Oriedita ~/.local/share/oriedita; \
        chmod +x ~/.local/share/oriedita/bin/Oriedita; \
        rm -rf /tmp/oriedita-install; \
        echo "✓ Oriedita installed to ~/.local/share/oriedita"; \
    fi

# Create desktop entry for Oriedita
oriedita-desktop:
    @echo "=== Creating Desktop Entry ==="
    @mkdir -p $HOME/.local/share/applications
    @printf '%s\n' \
        '[Desktop Entry]' \
        'Name=Oriedita' \
        'Comment=Origami design software' \
        'Exec='$HOME'/.local/share/oriedita/bin/Oriedita' \
        'Icon='$HOME'/.local/share/oriedita/lib/Oriedita.png' \
        'Terminal=false' \
        'Type=Application' \
        'Categories=Graphics;Education;' \
        'MimeType=application/x-oriedita-cp;application/x-oriedita-ori;' \
        > $HOME/.local/share/applications/oriedita.desktop
    @chmod +x $HOME/.local/share/applications/oriedita.desktop
    @update-desktop-database $HOME/.local/share/applications 2>/dev/null || true
    @echo "✓ Desktop entry created"

# Launch Oriedita
oriedita-launch:
    @echo "=== Launching Oriedita ==="
    @if [ -f ~/.local/share/oriedita/bin/Oriedita ]; then \
        ~/.local/share/oriedita/bin/Oriedita & \
    else \
        echo "✗ Oriedita not installed"; \
        echo "Install with: just oriedita"; \
    fi

# Check Oriedita installation status
oriedita-status:
    @echo "=== Oriedita Status ==="
    @if [ -d ~/.local/share/oriedita ]; then \
        echo "✓ Oriedita installed"; \
        echo "  Location: ~/.local/share/oriedita"; \
        if [ -f ~/.local/share/oriedita/bin/Oriedita ]; then \
            echo "  ✓ Executable found"; \
        fi; \
        if [ -f ~/.local/share/applications/oriedita.desktop ]; then \
            echo "  ✓ Desktop entry created"; \
        fi; \
    else \
        echo "✗ Oriedita not installed"; \
        echo "Install with: just oriedita"; \
    fi

# Update Oriedita to latest version
oriedita-update:
    @echo "=== Updating Oriedita ==="
    @echo "Removing old version..."
    @rm -rf $HOME/.local/share/oriedita
    @echo "Installing latest version..."
    @just oriedita-install
    @echo "✓ Oriedita updated"

# Uninstall Oriedita
oriedita-uninstall:
    @echo "=== Uninstalling Oriedita ==="
    @if [ -d ~/.local/share/oriedita ]; then \
        rm -rf ~/.local/share/oriedita; \
        rm -f ~/.local/share/applications/oriedita.desktop; \
        update-desktop-database ~/.local/share/applications 2>/dev/null || true; \
        echo "✓ Oriedita uninstalled"; \
    else \
        echo "✗ Oriedita not installed"; \
    fi

# Verify installation
verify:
    @echo "=== Verification ==="
    @echo ""
    @echo "GPU Drivers:"
    @if lspci | grep -q VGA; then echo "  ✓ GPUs detected"; else echo "  ✗ No GPUs found"; fi
    @if command -v nvidia-smi > /dev/null; then echo "  ✓ Nvidia driver installed"; nvidia-smi --query-gpu=name --format=csv,noheader | sed 's/^/    /'; else echo "  ✗ Nvidia driver missing"; fi
    @echo ""
    @echo "Vulkan Support:"
    @if command -v vulkaninfo > /dev/null; then echo "  ✓ Vulkan tools installed"; else echo "  ✗ Vulkan tools missing"; fi
    @echo ""
    @echo "Gaming:"
    @if command -v steam > /dev/null; then echo "  ✓ Steam installed"; else echo "  ✗ Steam missing"; fi
    @if command -v mangohud > /dev/null; then echo "  ✓ MangoHud installed"; else echo "  ✗ MangoHud missing"; fi
    @if command -v gamemoded > /dev/null; then echo "  ✓ GameMode installed"; else echo "  ✗ GameMode missing"; fi
    @if command -v retroarch > /dev/null; then \
        echo "  ✓ RetroArch installed"; \
        echo "    Cores: $(ls /usr/lib/libretro/*.so 2>/dev/null | wc -l)"; \
    else \
        echo "  ✗ RetroArch missing (run: just gaming-retroarch)"; \
    fi
    @echo ""
    @echo "VR (Quest 3 Streaming):"
    @if command -v wivrn-server > /dev/null; then echo "  ✓ WiVRn installed"; else echo "  ✗ WiVRn missing (run: just vr)"; fi
    @if pacman -Q xrizer > /dev/null 2>&1; then echo "  ✓ xrizer installed"; else echo "  ✗ xrizer missing (run: just vr-xrizer)"; fi
    @if [ -d "$HOME/.steam/steam/steamapps/common/SteamVR" ]; then echo "  ✓ SteamVR installed (only needed for legacy ALVR)"; else echo "  - SteamVR not installed (not needed with WiVRn)"; fi
    @if pacman -Qs lib32-vulkan-icd-loader > /dev/null 2>&1; then echo "  ✓ VR libraries installed"; else echo "  ✗ VR libraries missing"; fi
    @echo ""
    @echo "Quest 3 Setup (Sideloading):"
    @if command -v adb > /dev/null; then echo "  ✓ ADB installed"; else echo "  ✗ ADB missing (run: just quest-setup)"; fi
    @if groups | grep -q adbusers; then echo "  ✓ User in adbusers group"; else echo "  ✗ User not in adbusers group (run: just quest-setup)"; fi
    @if [ -f /etc/udev/rules.d/51-quest.rules ]; then echo "  ✓ Quest udev rules configured"; else echo "  ✗ Quest udev rules missing (run: just quest-setup)"; fi
    @echo ""
    @echo "Scanning:"
    @if command -v scanimage > /dev/null; then echo "  ✓ SANE backend installed"; else echo "  ✗ SANE missing"; fi
    @if command -v skanlite > /dev/null; then echo "  ✓ Skanlite installed"; else echo "  ✗ Skanlite missing (run: just scanning)"; fi
    @if command -v xsane > /dev/null; then echo "  ✓ XSane installed"; else echo "  ✗ XSane missing (run: just scanning)"; fi
    @if command -v gimp > /dev/null; then echo "  ✓ GIMP installed"; else echo "  ⚠ GIMP missing (run: just scanning-packages)"; fi
    @echo ""
    @echo "Printing:"
    @if systemctl is-active --quiet cups.service; then echo "  ✓ CUPS service running"; else echo "  ✗ CUPS not running (run: just printing)"; fi
    @if command -v lp > /dev/null; then \
        if lpstat -p > /dev/null 2>&1; then \
            echo "  ✓ Printers configured:"; \
            lpstat -p 2>/dev/null | sed 's/^/    /'; \
        else \
            echo "  ⚠ CUPS installed but no printers configured"; \
            echo "    Run: just printing-add-canon"; \
        fi; \
    else \
        echo "  ✗ CUPS not installed (run: just printing)"; \
    fi
    @echo ""
    @echo "Development:"
    @if command -v git > /dev/null; then echo "  ✓ Git installed"; else echo "  ✗ Git missing"; fi
    @if command -v docker > /dev/null; then echo "  ✓ Docker installed"; docker --version | sed 's/^/    /'; else echo "  ✗ Docker missing"; fi
    @if command -v code > /dev/null; then echo "  ✓ VS Code installed"; code --version | head -1 | sed 's/^/    /'; else echo "  ✗ VS Code missing (run: just dev-vscode)"; fi
    @if command -v gh > /dev/null; then echo "  ✓ GitHub CLI installed"; gh --version | head -1 | sed 's/^/    /'; else echo "  ✗ GitHub CLI missing (run: just dev-gh)"; fi
    @if [ -d "$HOME/.nvm" ]; then echo "  ✓ nvm installed"; else echo "  ✗ nvm missing"; fi
    @if command -v node > /dev/null; then echo "  ✓ Node.js installed"; node --version | sed 's/^/    /'; else echo "  ✗ Node.js missing (run: just dev-node)"; fi
    @if command -v npm > /dev/null; then echo "  ✓ npm installed"; npm --version | sed 's/^/    /'; else echo "  ✗ npm missing"; fi
    @if command -v claude > /dev/null; then echo "  ✓ Claude CLI installed"; else echo "  ✗ Claude CLI missing (run: just dev-claude)"; fi
    @if command -v antigravity > /dev/null 2>&1; then echo "  ✓ Antigravity installed"; else echo "  ✗ Antigravity missing (run: just dev-antigravity)"; fi
    @if command -v lifecycle-mcp > /dev/null; then echo "  ✓ Lifecycle MCP installed"; else echo "  ✗ Lifecycle MCP missing (run: just dev-lifecycle-mcp)"; fi
    @if command -v python > /dev/null; then echo "  ✓ Python installed"; python --version | sed 's/^/    /'; else echo "  ✗ Python missing"; fi
    @if command -v uv > /dev/null; then echo "  ✓ uv installed"; uv --version | sed 's/^/    /'; else echo "  ✗ uv missing (recommended for Python)"; fi
    @if command -v dotnet > /dev/null; then echo "  ✓ .NET SDK installed"; dotnet --version | sed 's/^/    /'; else echo "  ✗ .NET SDK missing (run: just dev-dotnet)"; fi
    @echo ""
    @echo "VPN:"
    @if command -v nordvpn > /dev/null; then echo "  ✓ NordVPN installed"; nordvpn --version | sed 's/^/    /'; else echo "  ✗ NordVPN missing (run: just nordvpn)"; fi
    @if systemctl is-active --quiet nordvpnd.service; then echo "  ✓ NordVPN service running"; else echo "  ⚠ NordVPN service not running"; fi
    @echo ""
    @echo "Remote Management:"
    @if [ -f /usr/local/mesh_services/meshagent/meshagent ]; then echo "  ✓ MeshCentral agent installed"; else echo "  ✗ MeshCentral agent missing (run: just mesh)"; fi
    @if systemctl is-active --quiet meshagent 2>/dev/null; then echo "  ✓ MeshCentral agent running"; fi
    @echo ""
    @echo "Creative Apps:"
    @if [ -f ~/.local/share/oriedita/bin/Oriedita ]; then echo "  ✓ Oriedita installed"; else echo "  ✗ Oriedita missing (run: just oriedita)"; fi
    @echo ""

# Show GPU status
gpu-status:
    @echo "=== GPU Status ==="
    @echo ""
    @echo "Hardware:"
    @lspci | grep -E "VGA|3D"
    @echo ""
    @echo "Drivers:"
    @inxi -G
    @echo ""
    @if command -v nvidia-smi > /dev/null; then \
        echo "Nvidia GPU:"; \
        nvidia-smi; \
    fi

# Monitor Nvidia GPU
gpu-monitor:
    @echo "=== Monitoring Nvidia GPU (Ctrl+C to exit) ==="
    watch -n 1 nvidia-smi

# Monitor Intel GPU
gpu-monitor-intel:
    @echo "=== Monitoring Intel GPU (Ctrl+C to exit) ==="
    @if command -v intel_gpu_top > /dev/null; then \
        sudo intel_gpu_top; \
    else \
        echo "intel_gpu_top not installed"; \
        echo "Install with: just intel-drivers"; \
    fi

# Test video acceleration
test-vaapi:
    @echo "=== Video Acceleration Support ==="
    @if command -v vainfo > /dev/null; then \
        vainfo; \
    else \
        echo "vainfo not installed"; \
        echo "Install with: just intel-drivers"; \
    fi

# Test Vulkan
test-vulkan:
    @echo "=== Vulkan Information ==="
    @if command -v vulkaninfo > /dev/null; then \
        vulkaninfo --summary; \
    else \
        echo "vulkaninfo not installed"; \
        echo "Install with: yay -S vulkan-tools"; \
    fi

# Test suspend/resume
test-suspend:
    @echo "=== Testing Suspend ==="
    @echo "System will suspend in 5 seconds..."
    @echo "Press Ctrl+C to cancel"
    @sleep 5
    systemctl suspend

# Check suspend logs
suspend-logs:
    @echo "=== Recent Suspend Logs ==="
    journalctl -b -0 | grep -i "suspend\|nvidia" | tail -50

# System update (comprehensive)
update:
    @echo "=== Updating System ==="
    @echo ""
    @echo "Step 1: Updating keyring to avoid signature issues..."
    sudo pacman -Sy --noconfirm archlinux-keyring cachyos-keyring
    @echo ""
    @echo "Step 2: Running full system update..."
    yay -Syu --needed
    @echo ""
    @echo "Step 3: Checking firmware updates..."
    sudo fwupdmgr refresh --force || true
    sudo fwupdmgr get-updates || echo "No firmware updates available"
    @echo ""
    @echo "=== Post-Update Summary ==="
    @just health
    @echo ""
    @echo "Recommended next steps:"
    @echo "  - If core packages updated: reboot your system"
    @echo "  - After reboot: just post-update"
    @echo "  - Clean cache: just clean"
    @echo "  - Remove orphans: just orphans"

# Quick update (no firmware check, no health check)
update-quick:
    @echo "=== Quick System Update ==="
    @echo "Updating keyring..."
    sudo pacman -Sy --noconfirm archlinux-keyring cachyos-keyring
    @echo ""
    @echo "Running system update..."
    yay -Syu --needed

# Full maintenance (update + cleanup + health check)
maintenance: update clean orphans
    @echo ""
    @echo "=== Maintenance Complete ==="
    @echo ""
    @echo "Summary of actions:"
    @echo "  ✓ System updated"
    @echo "  ✓ Package cache cleaned"
    @echo "  ✓ Orphaned packages checked"
    @echo ""
    @echo "If a reboot is needed, run 'just post-update' after rebooting"

# Fix package signature errors
update-fix-keys:
    @echo "=== Fixing Package Signature Issues ==="
    @echo "Updating keyrings..."
    sudo pacman -Sy --noconfirm archlinux-keyring cachyos-keyring
    @echo ""
    @echo "Initializing pacman keyring..."
    sudo pacman-key --init
    @echo ""
    @echo "Populating keyrings..."
    sudo pacman-key --populate archlinux cachyos
    @echo ""
    @echo "✓ Keyrings updated"
    @echo ""
    @echo "Now try: just update"

# Optimize mirror list for faster downloads
mirrors:
    @echo "=== Optimizing Mirror List ==="
    @if command -v cachyos-rate-mirrors > /dev/null; then \
        echo "Rating mirrors (this may take a minute)..."; \
        sudo cachyos-rate-mirrors; \
        echo "✓ Mirror list optimized"; \
    else \
        echo "cachyos-rate-mirrors not found"; \
        echo "Install with: yay -S cachyos-rate-mirrors"; \
    fi

# Clean package cache (keep last 2 versions)
clean:
    @echo "=== Cleaning Package Cache ==="
    @if command -v paccache > /dev/null; then \
        echo "Cleaning with paccache (keeping last 2 versions)..."; \
        sudo paccache -rk2; \
        echo ""; \
        echo "Cleaning uninstalled packages..."; \
        sudo paccache -ruk0; \
    else \
        echo "paccache not found, using yay..."; \
        yay -Sc --noconfirm; \
    fi
    @echo "✓ Cache cleaned"

# Remove orphaned packages (unused dependencies)
orphans:
    @echo "=== Checking for Orphaned Packages ==="
    @orphans=$(pacman -Qtdq 2>/dev/null); \
    if [ -n "$orphans" ]; then \
        echo "Found orphaned packages:"; \
        echo "$orphans"; \
        echo ""; \
        read -p "Remove these packages? [y/N] " confirm; \
        if [ "$confirm" = "y" ]; then \
            sudo pacman -Rns $orphans; \
            echo "✓ Orphaned packages removed"; \
        else \
            echo "Skipped"; \
        fi; \
    else \
        echo "✓ No orphaned packages found"; \
    fi

# Check for .pacnew configuration files
pacnew:
    @echo "=== Checking for .pacnew Files ==="
    @pacnew_files=$(sudo find /etc -name "*.pacnew" 2>/dev/null); \
    if [ -n "$pacnew_files" ]; then \
        echo "Found .pacnew files that need attention:"; \
        echo "$pacnew_files"; \
        echo ""; \
        echo "Use 'sudo pacdiff' to merge these files"; \
        echo "Or manually compare with: diff -u /etc/file /etc/file.pacnew"; \
    else \
        echo "✓ No .pacnew files found"; \
    fi

# Check for failed systemd services
failed-services:
    @echo "=== Failed Services ==="
    @failed=$(systemctl --failed --no-legend 2>/dev/null); \
    if [ -n "$failed" ]; then \
        echo "Failed services found:"; \
        systemctl --failed; \
        echo ""; \
        echo "Check logs with: journalctl -xe -u <service-name>"; \
    else \
        echo "✓ No failed services"; \
    fi

# Check system health after update
health:
    @echo "=== System Health Check ==="
    @echo ""
    @just failed-services
    @echo ""
    @just pacnew
    @echo ""
    @echo "Recent Errors (last hour):"
    @errors=$(journalctl -p 3 -S "1 hour ago" --no-pager 2>/dev/null | head -20); \
    if [ -n "$errors" ]; then \
        echo "$errors"; \
        echo ""; \
        echo "(Showing first 20 entries, use 'journalctl -p 3 -xb' for full log)"; \
    else \
        echo "✓ No critical errors in the last hour"; \
    fi

# Install recommended maintenance tools
maintenance-tools:
    @echo "=== Installing Maintenance Tools ==="
    yay -S --needed --noconfirm pacman-contrib informant
    @echo ""
    @echo "Installed:"
    @echo "  - pacman-contrib: paccache, checkupdates, pacdiff"
    @echo "  - informant: Shows Arch news before updates"
    @echo ""
    @echo "✓ Maintenance tools installed"

# Fix consolefont warning in mkinitcpio
fix-consolefont:
    @echo "=== Fixing Consolefont Warning ==="
    @if pacman -Qs terminus-font > /dev/null 2>&1; then \
        echo "✓ terminus-font already installed"; \
    else \
        echo "Installing terminus-font..."; \
        yay -S --needed --noconfirm terminus-font; \
    fi
    @echo ""
    @if grep -q "^FONT=" /etc/vconsole.conf 2>/dev/null; then \
        echo "✓ Console font already configured in /etc/vconsole.conf"; \
        grep "^FONT=" /etc/vconsole.conf; \
    else \
        echo "Adding console font to /etc/vconsole.conf..."; \
        echo "FONT=ter-v16n" | sudo tee -a /etc/vconsole.conf; \
        echo "✓ Console font configured"; \
    fi
    @echo ""
    @echo "Rebuilding initramfs..."
    sudo mkinitcpio -P
    @echo "✓ Consolefont fix complete"

# Check pacman configuration for optimizations
check-pacman-config:
    @echo "=== Pacman Configuration Check ==="
    @echo ""
    @echo "Parallel Downloads:"
    @if grep -q "^ParallelDownloads" /etc/pacman.conf; then \
        grep "^ParallelDownloads" /etc/pacman.conf | sed 's/^/  /'; \
    else \
        echo "  ✗ Not enabled (add 'ParallelDownloads = 5' to /etc/pacman.conf)"; \
    fi
    @echo ""
    @echo "Color:"
    @if grep -q "^Color" /etc/pacman.conf; then \
        echo "  ✓ Enabled"; \
    else \
        echo "  ✗ Not enabled (uncomment 'Color' in /etc/pacman.conf)"; \
    fi
    @echo ""
    @echo "VerbosePkgLists:"
    @if grep -q "^VerbosePkgLists" /etc/pacman.conf; then \
        echo "  ✓ Enabled"; \
    else \
        echo "  ✗ Not enabled (uncomment 'VerbosePkgLists' in /etc/pacman.conf)"; \
    fi

# Enable parallel downloads in pacman
enable-parallel-downloads:
    @echo "=== Enabling Parallel Downloads ==="
    @if grep -q "^ParallelDownloads" /etc/pacman.conf; then \
        echo "✓ Already enabled"; \
        grep "^ParallelDownloads" /etc/pacman.conf; \
    else \
        echo "Enabling ParallelDownloads = 5..."; \
        sudo sed -i 's/^#ParallelDownloads.*/ParallelDownloads = 5/' /etc/pacman.conf; \
        if ! grep -q "^ParallelDownloads" /etc/pacman.conf; then \
            echo "ParallelDownloads = 5" | sudo tee -a /etc/pacman.conf > /dev/null; \
        fi; \
        echo "✓ Parallel downloads enabled"; \
    fi

# Post-update verification (run after reboot)
post-update:
    @echo "=== Post-Update Verification ==="
    @echo ""
    @echo "Checking NVIDIA driver..."
    @if command -v nvidia-smi > /dev/null; then \
        if nvidia-smi > /dev/null 2>&1; then \
            echo "✓ NVIDIA driver loaded successfully"; \
            nvidia-smi --query-gpu=name,driver_version --format=csv,noheader | sed 's/^/  /'; \
        else \
            echo "✗ NVIDIA driver failed to load!"; \
            echo "  Check: journalctl -b | grep -i nvidia"; \
        fi; \
    else \
        echo "  NVIDIA driver not installed"; \
    fi
    @echo ""
    @echo "Checking OpenGL..."
    @if command -v glxinfo > /dev/null; then \
        glxinfo 2>/dev/null | grep "OpenGL version" | sed 's/^/  /' || echo "  Unable to query OpenGL"; \
    else \
        echo "  glxinfo not installed (yay -S mesa-utils)"; \
    fi
    @echo ""
    @just failed-services
    @echo ""
    @echo "Kernel version:"
    @uname -r | sed 's/^/  /'
    @echo ""
    @echo "Uptime:"
    @uptime -p | sed 's/^/  /'

# Show system information
info:
    @echo "=== System Information ==="
    @echo ""
    @echo "OS:"
    @cat /etc/os-release | grep PRETTY_NAME
    @echo ""
    @echo "Kernel:"
    @uname -r
    @echo ""
    @echo "CPU:"
    @lscpu | grep "Model name" | sed 's/Model name: *//'
    @echo ""
    @echo "Memory:"
    @free -h | grep Mem | awk '{print $2 " total, " $3 " used, " $7 " available"}'
    @echo ""
    @just gpu-status
