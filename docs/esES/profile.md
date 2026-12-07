# Construcciones y perfiles

BUILD 1 / BUILD 2

Grupo Talento 1 y grupo de talento 2 son ranuras de construcción neutral. No se refieren a la especie principal y fuera de especie. GearScore pertenece al equipo equipado para la construcción activa; el engranaje inactivo almacenado en bolsas no puede ser marcado como si estuviera equipado.

Spec, GearScore y profesiones son componentes opcionales independientes. Un perfil parcialmente conocido sigue siendo útil. Los valores manuales son retrocesos editables. La siguiente observación exitosa del mismo componente se vuelve autoritativa automáticamente; un inspecto fallido no debe borrar un componente conocido.

Ejemplo completo canónico:
Ret/Holy, 6.2k/4.3k (Eng, JC)

El límite de nota nativa es de 31 bytes. La punción se compacta según sea necesario; una carga útil QDKP2 nunca es truncada.

GRM solicita inspección a través de InspectData. GearLensScore es una métrica versión separada de InspectData. Se interpretan notas informales como 6.3 MM y Prot 5.4 / Sagrado 5.3 para su visualización. El cortocircuito del tanque es de clase y las especificaciones explícitas tienen prioridad. La nota automática escribe utilizar una validación más estricta.

GS y GLS se guardan independientemente para Construir 1 y Construir 2 cuando esas construcciones están equipadas y observadas. Cada GLS lleva su perfil GearLens, versión de fórmulas, identidad de entrada, tiempo de observación y bandera de estimación parcial. La instantánea InspectData actual debe coincidir con el equipo real y los talentos activos antes de que GRM lo registre. Un nuevo set cambiado sin un GLS válido aclara el antiguo GLS para esa construcción. La otra construcción conserva su propio valor observado.

El almacén GLS sigue disponible después del logotipo y forma parte del perfil sincronizado público. Un lector puede ver el resultado compartido sin inspeccionar ese personaje localmente. GearLens 0.10.0-RC1 suministra original GS incluso cuando su API de compatibilidad está deshabilitada. La nota nativa Guild utiliza el formato compacto GS, mientras que GLS viaja en datos de perfil addon. Los pares GRM más antiguos reciben el perfil compatible solo GS. Los pares actualizados intercambian ambas puntuaciones.

La captura automática espera para obtener datos completos de rangos y equipos de talento, luego durante 10 segundos sin un cambio real. Un interruptor de talento no equipa el engranaje: las viejas estancias de engranaje sin cambios pendientes a menos que un conocido constructor/set coincida. Un conocido equipo de reproductor compartido o inusual puede ser reconocido con /grm confirmgear; la estabilidad todavía se aplica. Trinket de pollo 10725 y combate posponer captura. Stat matching and quiet time cannot prove an arbitrary newly changed set is the intended final set.

Más del 50% de piezas de resistencia intrínseca entre artículos no cósmicos equipados significa PvP. Capture y actualizaciones automáticas de Guild Note se saltan mientras mantiene el último perfil fiable PvE. Una o dos piezas son aceptables; gem/enchant resiliencia está excluida. Regresar a PvE requiere una espera de estabilidad fresca. /grm confirmgear no puede evitar la exclusión PvP.

La nota automática de culpabilidad escribe requiere una observación estable fresca y datos cambiados, con al menos 60 segundos entre los escritos reales por personaje. Mismo espectro/GS pares en un orden diferente, alias y la precisión GS publicada no causan reescrituras. Spec/GS asociación y construcciones duplicadas se conservan.

Los perfiles compartidos contienen una lista explícita de valores de construcción, puntuación y profesión. Tablas de perfil bruto, caches internos y payloads de Oficial gestionado no se envían como datos de perfil público.

Un espectador puede reportar automáticamente observaciones sobre su propio carácter a un editor de perfiles autorizado. Esto no es permiso para editar otros caracteres. Las solicitudes de perfiles manuales siguen siendo necesarias para la aprobación del oficial.
