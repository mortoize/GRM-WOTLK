# Permisos

SIMPLE ACCESS MODEL

READER
Cada miembro actual del gremio nativo es un lector. Los lectores reciben datos de addon públicos y no pueden modificar los datos compartidos.

EDITOR
El personaje registrado es un Editor cuando el cliente dice que puede editar la Nota de Guild o Nota Oficial (CanEditPublicNote / CanEditOfficerNote). No hay una matriz de editor por-fotografía separada para configurar. El descubrimiento de la rana solo se mantiene para validar pares remotos. Los editores pueden gestionar roster/main-alt, etiquetas, perfiles, Guild Note acciones relacionadas y aprobar solicitudes de susurros.

ACCESO PROTECIDO
Hay un umbral configurable de rango de lectores inclusivo para Raid Notes, Private Notes y Advertencias. Estar en o más de ese umbral otorga acceso protegido de lectura a los lectores. Los editores siempre han protegido el acceso read/write independientemente del umbral.

Cualquier editor nativo de Guild/Officer Note puede cambiar el umbral protegido, el umbral de inactividad y el mapeo de Main-rank -> Alt-rank. El umbral de inactividad es la configuración compartida del gremio, predeterminado a 3 meses y acepta 1-24 meses de 30 días. Las relaciones Main/alt nunca conceden permisos.

MAIN -> ALT RANK MATRIX
Cada rango de gremios nativos no es elegible como Principal, o mapas a un rango de Alt objetivo. Ejemplo: Oficial -> Oficial Alt, Raider -> Alt. El mapeo es la regla de la elegibilidad Principal y el rango nativo deseado para las alts vinculadas.

El control automático de rango es un escenario local de ejecución. Mueva un paso de rango nativo a la vez y espera que esa fila nativa exacta antes de avanzar. Falta de reconocimiento, filas inesperadas, cambios en la lista /rank o pérdida de permiso parar la ejecución sin repetir el comando nativo. Las filas principales nunca se cambian de forma automática.

Elija el rango de destino... en un menú de caracteres abre una desplegable para cambios explícitos de varios pasos, independientemente de la rebosa automática Alt. Stop cancela los pasos restantes. Auto, Guild Master transferencia y objetivos más allá de la autoridad nativa están excluidos. Un objetivo explícito exitoso que difiere de su asignación crea una excepción local./mapping/rank estructura caduca. Usar un ejecutante automático: las excepciones no se sincronizan.

Los escritos nativos requieren el interruptor local de guild-write y el permiso real Blizzard en tiempo de ejecución.
