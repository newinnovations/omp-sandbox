FROM kicad/kicad:11.0.0-rc1 AS kicad-src

FROM buildpack-deps:trixie

ARG USERNAME=pi
ARG GROUPNAME=pi
ARG USER_UID=1000
ARG USER_GID=$USER_UID

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y \
        sudo \
        ripgrep \
        vim \
        clang \
        cmake \
        ninja-build \
        libgtk-4-dev

# 1. Copy KiCad binaries, internal .kiface modules, and shared libraries
COPY --from=kicad-src /usr/bin/kicad-cli /usr/bin/kicad-cli
COPY --from=kicad-src /usr/bin/_*.kiface /usr/bin/
COPY --from=kicad-src /usr/lib/*-linux-gnu/libki* /usr/local/lib/
COPY --from=kicad-src /usr/share/kicad /usr/share/kicad

# 2. Install additional dependencies for KiCad development
RUN apt-get install -y libbz2-1.0 \
    libcairo2 \
    libglu1-mesa \
    libglew2.2 \
    libx11-6 \
    libxcb1 \
    libwayland-client0 \
    libvulkan1 \
    libwxgtk3.2-1 \
    libwxgtk-gl3.2-1 \
    libwxgtk-webview3.2-1 \
    python3 \
    python3-yaml \
    python3-typing-extensions \
    libcurl4 \
    libngspice0 \
    ngspice \
    libocct-modeling-algorithms-7.8 \
    libocct-modeling-data-7.8 \
    libocct-data-exchange-7.8 \
    libocct-visualization-7.8 \
    libocct-foundation-7.8 \
    libocct-ocaf-7.8 \
    unixodbc \
    libsqlite3-0 \
    zlib1g \
    shared-mime-info \
    git \
    libgit2-1.9 \
    libsecret-1-0 \
    libprotobuf32 \
    libzstd1 \
    libnng1 \
    libspnav0 \
    libpoppler-glib8t64 \
    && ldconfig \
    && rm -rf /var/lib/apt/lists/*

# Create the user and group for the development environment
RUN /sbin/groupadd --gid $USER_GID $GROUPNAME \
    && /sbin/useradd --uid $USER_UID --gid $USER_GID -m -G dialout $USERNAME \
    && echo "$USERNAME ALL=(root) NOPASSWD:ALL" > /etc/sudoers.d/$USERNAME \
    && chmod 0440 /etc/sudoers.d/$USERNAME

# Copy the entrypoint script and other scripts into the image
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
COPY toolchain.sh /usr/local/bin/update-toolchain

# Make a copy of the home directory's configuration files
RUN echo "PATH=/home/$USERNAME/.local/bin:$PATH" >> "/home/$USERNAME/.bashrc" \
    && mkdir -p /seed/home/$USERNAME \
    && cp -a /home/$USERNAME/. /seed/home/$USERNAME/. \
    && chmod +x /usr/local/bin/*

# Ensure the container runs as the specified user
USER $USERNAME

ENV TZ="Europe/Amsterdam"
ENV NVM_DIR=/home/$USERNAME/.nvm

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

CMD ["/bin/bash"]
