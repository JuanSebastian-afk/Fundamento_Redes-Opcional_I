# Fundamentos de Redes — Examen Opcional I

- Los diez archivos `pNN_*.clab.yml` de la raíz reproducen el escenario **inicial**, antes de corregir el fallo.
- El directorio `corregidos/` contiene las mismas diez topologías con la configuración final.
- `lab.sh` permite construir la imagen, desplegar, comprobar, corregir y destruir cada laboratorio.
- `Dockerfile` y `lab-udhcpc` forman una imagen local de Alpine Linux que incluye las herramientas de red utilizadas. No se necesitan imágenes Cisco ni licencias de IOS.

## Ejecutar en Arch Linux

Requisitos: Docker, Containerlab, conexión a Internet para construir la imagen la primera vez y permisos de administrador para crear interfaces de red virtuales.

Abrir la terminal en la carpeta y ejecutar una sola vez:

```bash
sudo systemctl start docker
sudo bash lab.sh build
```

### A. Reproducir el error y corregirlo

Ejemplo con la pregunta 1:

```bash
sudo bash lab.sh 01 deploy
sudo bash lab.sh 01 test       # Estado inicial
sudo bash lab.sh 01 fix        # Aplica la solución a los contenedores activos
sudo bash lab.sh 01 test       # Estado corregido
sudo bash lab.sh 01 inspect
sudo bash lab.sh 01 destroy
```

Reemplazar **01** por el número deseado: 02, 03, ... 10. Los números son de dos dígitos.

### B. Desplegar directamente el escenario corregido

```bash
sudo bash lab.sh 01 deploy-fixed
sudo bash lab.sh 01 test
sudo bash lab.sh 01 inspect-fixed
sudo bash lab.sh 01 destroy-fixed
```

No desplegar simultáneamente las versiones inicial y corregida del mismo punto: comparten los nombres de laboratorio y contenedores.

### C. Ver la topología y entrar a los dispositivos

#### Visualización desde VS Code

1. Abrir la carpeta del proyecto en VS Code.
2. Instalar la extensión Containerlab, si aún no está instalada.
3. Abrir el panel Containerlab Explorer desde la barra lateral.
4. Seleccionar el laboratorio deseado y abrir su topología con TopoViewer.

También se puede abrir directamente el archivo `.clab.yml` y utilizar el atajo `Ctrl + Alt + G`.

Desde Containerlab Explorer se pueden consultar los nodos, visualizar sus conexiones y acceder a sus terminales cuando el laboratorio está desplegado.

# Fundamento_Redes-Opcional_I
