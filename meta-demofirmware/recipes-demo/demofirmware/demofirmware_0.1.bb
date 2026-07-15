SUMMARY = "DemoFirmware demo application"
DESCRIPTION = "Minimal demo application built from the DemoFirmware-CICD repository sources."
HOMEPAGE = "https://github.com/alessio-siviero/DemoFirmware-CICD"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = "git://github.com/alessio-siviero/DemoFirmware-CICD.git;protocol=https;branch=main"
# Pin to a release tag in production builds; AUTOREV only for development.
SRCREV = "${AUTOREV}"

S = "${WORKDIR}/git/src"

do_compile() {
    oe_runmake CC="${CC}" CFLAGS="${CFLAGS}"
}

do_install() {
    install -d ${D}${bindir}
    install -m 0755 ${S}/demofirmware ${D}${bindir}/demofirmware
}
