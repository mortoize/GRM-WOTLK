# Actualización y solución de problemas

UPGRADING ELVUI_GRM

Salida del juego y respaldo GuardarVariables antes de reemplazar la carpeta completa addon. Preserve GRM335DB y GRM335CharDB; schema 1, protocolo 2, Guild Setup V6 y versión editable-2 JSON permanecer invariable./date/exception tablas se añaden sin reajustar los datos existentes. Actualizar cada escritor de notas oficiales para DKP protección; los clientes mayores no implementan los nuevos guardias.

No ejecute dos copias del addon bajo diferentes carpetas. Reemplaza la carpeta ElvUI_GRM completa. Cada par de datos protegidos debe ejecutar una versión compatible del protocolo-2; el protocolo 2 intencionalmente no se retrocede al protocolo 1.

Cualquier editor nativo de Guild/Officer Note puede administrar Guild Setup. La autorización sigue siendo simple: Los editores siempre tienen acceso protegido y un umbral inclusivo extiende el acceso protegido de lectura a los lectores. La matriz compartida de Main-rank -> Alt-rank sigue en la misma política de redacción. Las políticas más antiguas son migradas a V6 por un Editor. V6 añade el umbral de inactividad compartida mientras conserva la asignación de -> Alt-rank de Main-rank. Se conservan cartografías existentes de V5 y umbral protegido para determinar los nombres de rangos de forma segura; las entradas eliminadas o ambiguas no son elegibles en lugar de ser conjeturadas.

PROBLEMS
Sin pares: verifique el mismo gremio, la misma versión compatible de ambos clientes, lista completa y sincronización activada. La entrega de la cadena pública también está sujeta al comportamiento del servidor/native guild-chat.

No hay datos privados: compruebe el rango de caracteres registrado, la política/rank-list y la regla de lectura pertinente. Los enlaces Main/alt no cuentan como permiso.

Desaparecido principal o puntaje: verifique las pruebas de notas legibles o el sincronizado GRM entrante. Para obtener una puntuación, verifique la instantánea InspectData y GearLensScore, especifique un carácter accesible para refrescarlo.

Solicitud no aprobada: propietario del cheque, verificación, base de referencia, perfil de clase-válido, capacidad de edición addon y derechos de nota nativos. Lea el resultado de la solicitud; escritos nativos fallidos no se repiten ciegamente.

Recargar durante la aplicación: la solicitud se hace necesaria. Inspeccione la relación addon y la nota Blizzard real antes de volver a presentar.

Versión-1 instantánea cruda JSON importación es deshabilitado intencionadamente porque se evita la validación de alcance. Versión-2 JSON editable y la ruta original de actualización SavedVariables siguen siendo compatibles. Los espectadores exportan sólo campos legibles; los campos protegidos se omiten, no se exportan como parches vacíos destructivos.

Este paquete tiene pruebas automáticas de mock, no una certificación Warmane en el juego. Prueba con un GM/officer, Visor de Raider y miembro ordinario antes de la puesta en marcha del gremio.
