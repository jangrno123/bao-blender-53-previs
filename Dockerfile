# BAO AI STUDIO — Pre-baked Headless Blender 5.3.0 + FFmpeg GPU Image for RunPod
# Base: Lightweight NVIDIA CUDA 12.4 Runtime (~1.4GB vs ~6GB PyTorch -> 4x faster RunPod cold pull!)
# Zero secrets, zero proprietary data — pure open-source render runtime.
FROM nvidia/cuda:12.4.1-runtime-ubuntu22.04

ENV DEBIAN_FRONTEND=noninteractive \
    BLENDER_VERSION=5.3.0 \
    BLENDER_MAJOR=5.3 \
    PATH="/opt/blender:${PATH}"

# 1. System graphics libs (Workbench/EEVEE/EGL/Xvfb) + FFmpeg + OpenSSH + Python
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl xz-utils ffmpeg xvfb openssh-server python3 \
      libx11-6 libxrender1 libxi6 libxfixes3 libxxf86vm1 libxkbcommon0 libsm6 \
      libgl1 libegl1 libglx-mesa0 libglu1-mesa libgomp1 \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /var/run/sshd /opt/blender /workspace

# 2. Pre-install official Blender 5.3.0 Linux x64
RUN curl -fsSL "https://download.blender.org/release/Blender${BLENDER_MAJOR}/blender-${BLENDER_VERSION}-linux-x64.tar.xz" \
      | tar -xJ --strip-components=1 -C /opt/blender \
    && /opt/blender/blender --version

# 3. RunPod-compatible SSH entrypoint (provisions PUBLIC_KEY automatically & stays alive)
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 22
WORKDIR /workspace
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
