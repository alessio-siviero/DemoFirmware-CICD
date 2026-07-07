# meta-demofirmware

Scheletro del layer Yocto per il prodotto DemoFirmware.

- `conf/layer.conf` — registrazione del layer (compatibilità: scarthgap/styhead/walnascar)
- `recipes-demo/demofirmware/` — recipe dell'applicazione demo (build da `src/` di questa repo)
- `recipes-core/images/demofirmware-image.bb` — immagine di riferimento; eredita `create-spdx` per la generazione della SBOM (requisito CRA)

Uso sul builder:

```bash
source poky/oe-init-build-env build
bitbake-layers add-layer /path/to/DemoFirmware-CICD/meta-demofirmware
bitbake demofirmware-image
```
