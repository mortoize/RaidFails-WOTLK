# Contexto de lucha y exportación

La visión general incluye el contexto de lucha y las asignaciones. Los registros contextos pueden contener interrupciones, disiciones, muertes, resurrecciones y eventos de hechizo seleccionados. Cada encuentro tiene su propio origen temporal; la tabla identifica el encuentro. No es un tronco de combate completo.

Los resultados de la asignación siguen siendo informes de productores: SUCCESS, DEVIATION, UNKNOWN y CANCELLED no se convierten automáticamente en sanciones. Raid Cooldowns posee asignaciones y su evaluación. Raid Fails no lanza hechizos ni reasigna jugadores.

Más > Export selección abre texto copiable para cada tira seleccionada, incluyendo pruebas, decisiones, revisiones de auditoría, contexto de asignación, revisiones invalidadas y contadores de datos retirados. Los límites por tirada real siguen siendo 500 incidentes, 24 filas de pruebas por incidente, 2000 eventos de contexto y 200 resultados de asignación. Una exportación sintética está marcada explícitamente por la DEMO.

## Exportación directa a un archivo

En Windows x64 con LuaJIT, `/mrf exportfile` escribe los encuentros seleccionados en un archivo nuevo sin abrir todo el texto en un cuadro de edición. La ruta aparece en el chat local. `/mrf exportfile stop` cancela la tarea. El historial y los ajustes originales siguen siendo la referencia. Los demás clientes abren la exportación habitual para copiar. Cada exportación tiene un límite de 64 MiB; selecciona menos encuentros si es necesario. Puedes probar con datos DEMO. La sincronización final puede bloquear el hilo principal; no es una migración del almacenamiento ni garantiza un acceso al disco completamente no bloqueante.
