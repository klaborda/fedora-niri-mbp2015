librewolf via dnf repo file
opencode via bash script
herdr via bash script
neovim: sudo dnf install -y neovim python3-neovim
fd: sudo dnf install fd-find
gh: dnf5 plugin to install gh
flatseal: sudo dnf install -y flatseal
helium: sudo dnf copr enable imput/helium && sudo dnf install -y helium-bin (official COPR)
protonplus: flatpak install flathub com.vysp3r.ProtonPlus
gearlever: flatpak install flathub it.mijorus.gearlever
obsidian: flatpak install flathub md.obsidian.Obsidian
marktext: flatpak install flathub com.github.marktext.marktext
dnf5 auto updates: sudo dnf install -y dnf5-plugin-automatic; config in /etc/dnf/automatic.conf (apply_updates=yes, upgrade_type=default, reboot=never); enable with sudo systemctl enable --now dnf5-automatic.timer
