# dot files and support scripts for a niri void linux installation

https://voidlinux.org/

I stumbled on to the niri compositor (https://github.com/YaLTeR/niri) while looking through the man pages for waybar to style it for my Chimera linux installation.  I was like, "well, what is niri-window and niri-workspaces (?!?)"  The thing about dual/triple/* booting your system is that sometimes you end up in the wrong installation booted.  And the journey began.

For the most part, these scripts and configs were torn and modified from my other repos.  My installation of this awesome distro starts from the rootfs musl archive, which is processed and unpacked from another running distribution (could be a live usb/cd as well), using ```lvm```, with networking started and booted in UEFI mode.  Here's the long version:

```
# create logical volume
lvcreate -n void_root -L 50G <some volume group>
mkfs.ext4 -L void_root /dev/<some volume group>/void_root

lvcreate -n void_swap -L <a little more than installed system ram> <some volume group>
mkswap -L void_swap /dev/<some volume group>/void_swap
# as root
cd
mkdir root
mount /dev/<some volume> "$HOME"/root
tar xf void-<arch>-musl-ROOTFS-<date>.tar.xz -C "$HOME"/root

# set up chroot
cd root
mount -o bind /proc proc
mount -o bind /sys sys
mount -o bind /dev dev
mount -o bind /dev/pts dev/pts
mount -o bind /sys/firmware/efi/efivars sys/firmware/efi/efivars
# make sure to clear link in unpacked etc NOT booted system /etc
rm -f etc/resolv.conf
cp /etc/resolv.conf etc/resolv.conf
chroot . /bin/bash

# update
xbps-install -Syu xbps
xbps-install -yu

cd <path of this repo>
# install nano and void-repo-nonfree
head -n 2 packages | xargs xbps-install -y

# update void-repo-nonfree
xbps-install -Sy

# install everything else
tail -n+3 packages | xargs xbps-install -y

# fix for fbterm
setcap 'cap_sys_tty_config+ep' /usr/bin/fbterm

# remove orphans and unused packages
xbps-remove -RoOy

# ignore and remove sudo and wpa_supplicant
cp system/ignore-sudo.conf /etc/xbps.d
cp system/ignore-wpa_supplicant.conf /etc/xbps.d
xbps-remove -Ry sudo wpa_supplicant

# setup a user
useradd -m <user>
usermod -a -G "$(cat system/user_groups) <user>
passwd user

# doas with groups!
cp doas.conf /etc

# update root password
passwd

# create fstab and mount in chroot
blkid | grep void_root >> /etc/fstab
blkid | grep EFI >> /etc/fstab
blkid | grep void_swap >> /etc/fstab
# the next step would be to edit fstab. example:
# See fstab(5).
#
# <file system>					<dir>		<type>	<options>			<dump>	<pass>
# root
#UUID=12345678-90ab-cdef-1234-567890abcdef	/			ext4	rw,relatime,errors=remount-ro	0	1
# efi
#UUID=1234-5678								/boot/efi	vfat	umask=0077						0	1
# tmp
#tmpfs										/tmp		tmpfs	defaults,nosuid,nodev			0	0
#swap
#UUID=12345678-90ab-cdef-1234-567890abcdef	swap		swap	sw								0	0
mount -a

# set hostname
echo <awesome hostname> > /etc/hostname

# find timezone by looking through /usr/share/zoneinfo and then run the following command
ln -s /usr/share/zoneinfo/<timezone> /etc/localtime

# install grub (omit no-nvram option if this is only installation, otherwise make sure refind is installed)
grub-install --efi-directory=/boot/efi --no-nvram

# make sure a grub.cfg is present for boot
# useful options to put on the kernel command line
#    ipv6.disable=1             disable ipv6
#    resume=UUID=<swap uuid>    for hibernation
#    consoleblank=300           blank console after 5 minutes
#    zswap.enabled=1            enable zswap
#    zswap.shrinker_enabled=1   enable zswap shrinker
# add these by editing /etc/default/grub and adding options to the end of GRUB_CMDLINE_LINUX_DEFAULT
update-grub

# wrap up chroot install (also generates initrd)
xbps-reconfigure -fa
exit
cd
umount -R root
reboot
```

## after reboot

```
# login as root to enable services
ln -s /etc/sv/bluetoothd /var/service
ln -s /etc/sv/dbus /var/service
ln -s /etc/sv/dhcpcd /var/service
ln -s /etc/sv/elogind /var/service
ln -s /etc/sv/iwd /var/service
ln -s /etc/sv/ntpd /var/service

# logout and login as user
cd <path of this repo>
cp -r user/dots/.fbtermrc user/dots/.gitconfig user/dots/.nanorc user/dots/.ssh ~/
mkdir ~/.config
cp -r user/config/* ~/.config
cp -r user/local ~/

# patch bash support files
cd
patch < <path of this repo>/user/bash_logout.patch
patch < <path of this repo>/user/bash_profile.patch
patch < <path of this repo>/user/bashrc.patch

# setup pipewire
mkdir -p .config/pipewire/pipewire.conf.d
cd .config/pipewire/pipewire.conf.d
ln -s /usr/share/examples/wireplumber/10-wireplumber.conf
ln -s /usr/share/examples/pipewire/20-pipewire-pulse.conf

# setup and install flatpaks
flatpak --user remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
for app in $(cat user/flatpak_apps.txt) ; do flatpak install flathub -y --noninteractive "$app" ; done

# logout and back in as user
start_niri

# open terminal in niri and enter following for dark mode
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
```

## lxc!!!
```
# as root
cd lxc
cat packages | xargs xbps-install -y
cp lxc-net /etc/default
cp lxc-usernet /etc/lxc

# edit /etc/lxc/lxc-usernet and replace <container user> with unprivileged user

./fix_lxc-net_start.sh

cd ~<container user>
setfacl -m u:<container user subuid>:x . .local .local/share

# as container user
mkdir ~/.config/lxc
cp default.conf ~/.config/lxc

# edit ~/.config/lxc/default.conf and replace <subuid> with output of following comand:
grep $(whoami) /etc/subuid | awk -F : '{print $2}'
```

### lxc example service (ollama (https://ollama.com))
```
# as user
cd lxc/ollama
./create_alpine_ollama_container.sh
```
After the above script completes, an alpine linux edge release container matching the architecture of the host named alpine-ollama-local-ai will be created and started.  It will come up with a static ip of 10.0.3.250 and ollama will start on port 11434 accessible with curl commands from the host.