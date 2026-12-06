# Actualizaciones de QuantumBSD

Canal estable de paquetes del escritorio QuantumBSD 2.0 Pulsar para FreeBSD amd64. El catálogo está firmado y su clave pública queda instalada en cada equipo. La primera actualización incluye Neon y las correcciones de la Barra de Juego.

- Repositorio: <https://sourceforge.net/p/quantumbsd/code/ci/main/tree/>
- Catálogo firmado: <https://quantumbsd.sourceforge.io/updates>
- Descargar el canal: <https://quantumbsd.sourceforge.io/quantumsd-updates.zip>

## Activar el canal

En una instalación de QuantumBSD 2.0 Pulsar con la Barra de Juego, descargá el archivo ZIP del canal, extraelo y abrí la terminal en esa carpeta. Ejecutá:

```sh
sudo sh ./install-channel.sh
```

Abrí **Actualizaciones** para descargar el paquete. La instalación se realiza al siguiente arranque en **Actualizando sistema**. El escritorio consulta el catálogo al iniciar sesión y después cada tres horas.

## Publicar una actualización

1. Actualizá los archivos de escritorio en `components/`.
2. En FreeBSD amd64, ejecutá `python3.12 packaging/build.py VERSION RUTA_DE_CLAVE_PRIVADA DIRECTORIO_NUEVO`. La versión debe subir con cada publicación.
3. Sustituí el contenido de `repository/` por el catálogo y el paquete nuevos. Publicá ambos en el mismo commit de `main`.
4. Ejecutá `packaging/publish-sourceforge.sh` desde Linux. Sube el commit, el catálogo a <https://quantumbsd.sourceforge.io/updates> y el ZIP del canal.

La clave privada se guarda fuera del repositorio. El vídeo, el sonido, los scripts de arranque y apagado, y el kernel se administran por separado.
