# Build image for the Linux AppImage. AlmaLinux 8 = glibc 2.28: the binary
# then runs on every maintained distro (RHEL 8+, Debian 11+, Ubuntu 20.04+).
FROM almalinux:8

RUN dnf -y install epel-release \
 && dnf -y install python3.12 python3.12-pip python3.12-tkinter python3.12-devel \
        tk libXcursor alsa-lib-devel gcc make binutils file git xz findutils \
 && dnf clean all

# PortAudio 19.7: the 19.6 of AlmaLinux 8 aborts in BuildDeviceList (ALSA).
ADD https://github.com/PortAudio/portaudio/archive/refs/tags/v19.7.0.tar.gz /tmp/portaudio.tar.gz
RUN cd /tmp && tar xzf portaudio.tar.gz && cd portaudio-19.7.0 \
 && ./configure --prefix=/usr/local --without-jack --without-oss >/dev/null \
 && make -j"$(nproc)" >/dev/null && make install >/dev/null \
 && cd /tmp && rm -rf portaudio*

# audioop-lts not needed: audioop is still in the 3.12 stdlib.
RUN python3.12 -m pip install --no-cache-dir --upgrade pip \
 && python3.12 -m pip install --no-cache-dir \
        pyinstaller numpy soundfile sounddevice pydub tkinterdnd2 pillow

# appimagetool extracted once: no FUSE in the container.
ADD https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage /tmp/appimagetool
RUN chmod 755 /tmp/appimagetool && cd /opt && /tmp/appimagetool --appimage-extract >/dev/null \
 && mv squashfs-root appimagetool && chmod -R a+rX appimagetool && rm /tmp/appimagetool

WORKDIR /src
