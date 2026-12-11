# Actualizaciones de QuantumBSD

Código del escritorio, el actualizador y las herramientas del medio Live de QuantumBSD 2.0 Pulsar para FreeBSD amd64.

- `components/` contiene los componentes del escritorio y sus herramientas.
- `live/` contiene el código del instalador, la distribución compartida y la reparación del inicio, incluida la comprobación de UFS.
- `client/` y `packaging/` contienen el actualizador y las herramientas de generación del catálogo.

El medio Live usa una imagen base de FreeBSD con sus dependencias y recursos. El código de este repositorio se incorpora a esa base. El catálogo firmado de `repository/` tiene su propio ciclo de publicación.

## Activar el canal

En una instalación de QuantumBSD 2.0 Pulsar con la Barra de Juego, descargá el archivo ZIP del repositorio, extraelo y abrí la terminal en esa carpeta. Ejecutá:

```sh
sudo sh ./install-channel.sh
```

Abrí **Actualizaciones** para descargar el paquete. La instalación se realiza al siguiente arranque en **Actualizando sistema**. El escritorio consulta el catálogo al iniciar sesión y después cada tres horas.

## Publicar una actualización

1. Actualizá los archivos de escritorio en `components/`.
2. En FreeBSD amd64, ejecutá `python3.12 packaging/build.py VERSION RUTA_DE_CLAVE_PRIVADA DIRECTORIO_NUEVO`. La versión debe subir con cada publicación.
3. Sustituí el contenido de `repository/` por el catálogo y el paquete nuevos. Publicá ambos en el mismo commit de `main`.

La clave privada se guarda fuera del repositorio. El vídeo, el sonido, los scripts de arranque y apagado, y el kernel se administran por separado.

## Metro, optimización y Modo juego en el código fuente

- En **Personalizar → Estilos**, Metro reemplaza al preset Neon y muestra
  mosaicos cuadrados, superficies opacas y una grilla de aplicaciones. El
  fondo elegido y las demás formas del escritorio se conservan.
- En **Centro de control → Optimización**, el sistema muestra RAM física total
  y libre. La lista permite cerrar individualmente indexadores opcionales
  inactivos del usuario. Usa una lista de ejecutables conocida, verifica el
  dueño y la identidad antes de enviar SIGTERM, y se ejecuta sin privilegios.
- **Super + G** abre o cierra la Barra de Juego. El botón **Modo juego** dentro
  de la barra cambia el perfil de Wayfire durante la sesión actual. El Centro
  de control y Quarki abren la barra.

Al integrar el paquete en una ISO, regenerá `branding-update.json` con
`python3 packaging/refresh-repair-manifest.py MANIFIESTO_ANTERIOR OVERLAY MANIFIESTO_NUEVO`.
Usá el contenido extraído del paquete como overlay e incorporá el manifiesto
nuevo al Live y a la distribución del instalador. **Reparar QuantumBSD**
verifica ese inventario antes de modificar el sistema instalado.
