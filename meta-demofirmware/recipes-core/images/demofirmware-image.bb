SUMMARY = "DemoFirmware reference image"
DESCRIPTION = "Reference image for the DemoFirmware product. Release builds of \
this image produce the firmware artifact, the license manifest and the SPDX \
SBOM required by the CRA (Annex I, Part II, point 1)."
LICENSE = "MIT"

inherit core-image

# SBOM generation. Also set globally via INHERIT += "create-spdx" in the
# builder's local.conf (see docs/SETUP-MANUALE.md); declared here as well so
# the requirement is explicit at image level.
inherit create-spdx

IMAGE_INSTALL:append = " demofirmware"

# Attack-surface reduction (CRA Annex I, Part I, point 2(i))
IMAGE_FEATURES += "read-only-rootfs"
