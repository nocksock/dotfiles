# NVIDIA GPU configuration, default driver settings
{...}: {
  hardware.graphics.enable = true;
  services.xserver.videoDrivers = ["nvidia"];

  # Must be set explicitly; open kernel modules are the right choice for RTX 50-series
  hardware.nvidia.open = true;

  # Preserve VRAM across suspend (NVreg_PreserveVideoMemoryAllocations +
  # nvidia-suspend/resume services). Without this the driver drops all
  # allocations on lid-close suspend and Hyprland aborts on resume (Xid 13).
  hardware.nvidia.powerManagement.enable = true;
}
