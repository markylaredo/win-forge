# Optimizador de Windows 10 - Documentación

**Cambios en el equipo actual.** Solo se quitan aplicaciones de la cuenta actual. Los cambios de servicios y algunas políticas afectan a todo el equipo. Los perfiles de ISO no se aplican.

## Descripción General

El Optimizador de Windows 10 es una herramienta diseñada para mejorar el rendimiento y la privacidad de sistemas Windows 10 ya instalados. Este script automatiza múltiples tareas de optimización que normalmente se realizarían manualmente, proporcionando una solución integral para personalizar y optimizar la instalación de Windows 10.

## Características Principales

### Seguridad y Preparación
El script implementa varias medidas de seguridad antes de realizar cualquier modificación:

- Requiere una sesión de PowerShell como administrador
- Ofrece la creación de un punto de restauración del sistema
- Genera un registro detallado de todas las operaciones realizadas
- Respeta la política de ejecución existente de PowerShell

### Optimización de Aplicaciones
Elimina aplicaciones preinstaladas no esenciales de Windows 10, incluyendo:

- Aplicaciones de Bing (Noticias, Clima)
- Microsoft Office Hub
- Aplicaciones de entretenimiento (Solitario)
- Aplicaciones de sistema poco utilizadas (Mapas, Grabadora de sonidos)
- Your Phone y otras aplicaciones de comunicación

### Mejoras de Privacidad
Implementa múltiples configuraciones para mejorar la privacidad:

- Solicita reducir datos de diagnóstico cuando sea posible
- Configura políticas de recopilación de datos
- Desactiva la publicidad personalizada
- Deshabilita las experiencias personalizadas
- Elimina características de consumidor de Windows

### Optimización de Servicios
Gestiona servicios del sistema para mejorar el rendimiento:

- Deshabilita el servicio de telemetría (DiagTrack)
- Desactiva el servicio de mensajes WAP Push
- Conserva el servicio de búsqueda de Windows

### Limpieza del Sistema
Realiza una limpieza integral del sistema:

- Ofrece vaciar la papelera de reciclaje
- Ofrece abrir el Liberador de espacio para selección manual

### Características Opcionales
Ofrece opciones adicionales de personalización:

- Desinstalación de Microsoft Edge
- Desinstalación de OneDrive sin eliminar las carpetas sincronizadas
- Reinicio del sistema al finalizar

## Requisitos del Sistema

- Windows 10 (cualquier versión)
- Privilegios de administrador
- PowerShell 5.1 o superior
- Al menos 2GB de espacio libre en disco

## Uso del Script

1. **Preparación**:
   - Descargue el script a una ubicación local
   - Asegúrese de tener privilegios de administrador
   - Respalde datos importantes antes de ejecutar

2. **Ejecución**:
   - Abra PowerShell como administrador
   - Navegue al directorio del script
   - Ejecute el script: `.\windows10-optimizer.ps1`

3. **Seguimiento**:
   - Siga las instrucciones interactivas en pantalla
   - Revise el archivo de registro generado en el escritorio
   - Reinicie el sistema cuando se solicite

## Archivo de Registro

El script genera automáticamente un archivo de registro detallado en el escritorio del usuario con el formato:
`windows10_optimizacion_YYYY-MM-DD-HH-mm-ss.log`

Este archivo contiene:
- Hora y fecha de ejecución
- Detalles de todas las operaciones realizadas
- Errores o advertencias encontrados
- Estado final de la optimización

## Consideraciones de Seguridad

- Se recomienda crear un punto de restauración antes de ejecutar
- El script requiere privilegios de administrador
- Todas las operaciones se registran para auditoría
- Un punto de restauración no sustituye una copia de seguridad; algunos cambios no son reversibles.

## Resolución de Problemas

Si encuentra problemas durante la ejecución:

1. Verifique que tiene privilegios de administrador
2. Asegúrese de que la política de ejecución permite scripts
3. Revise el archivo de registro para detalles específicos
4. Utilice el punto de restauración si es necesario
5. Compruebe el espacio disponible en disco

## Soporte y Mantenimiento

El script está diseñado para Windows 10 y se actualiza periódicamente. La versión actual: 04-02-25.

Para problemas o sugerencias:
- Revise la documentación completa
- Verifique la versión más reciente
- Consulte el archivo de registro para diagnóstico

## Notas Adicionales

- El script es personalizable y puede modificarse según necesidades específicas
- Se recomienda revisar las operaciones antes de ejecutar
- Algunas optimizaciones pueden requerir múltiples reinicios
- El rendimiento final dependerá del hardware y configuración inicial