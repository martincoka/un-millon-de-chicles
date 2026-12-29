class_name Data
## Balance y textos. Lo que quieras cambiar está casi todo aquí.

# nombre, icono, precio, tipo, segundos entre golpes, radio (m), alcance (m), fuerza por golpe, texto, id
const TOOLS := [
	["Tus manos", "raising-hands", 0.0, "golpe", 0.26, 0.30, 3.0, 1.0, "Con guantes. Algo es algo", "manos"],
	["Espátula", "kitchen-knife", 12.0, "golpe", 0.46, 0.44, 3.1, 4.0, "La de la portería", "espatula"],
	["Rasqueta larga", "broom", 350.0, "golpe", 0.58, 0.80, 3.4, 11.0, "Un metro de pasada", "rasqueta"],
	["Pistola de vapor", "hot-springs", 4200.0, "chorro", 0.10, 0.62, 4.0, 4.2, "Ablanda hasta lo de 1987", "vapor"],
	["Aspirachicles", "wind-face", 45000.0, "chorro", 0.10, 0.85, 4.8, 9.5, "Mantén pulsado y a tragar", "aspira"],
	["Cañón de frío", "snowflake", 380000.0, "bala", 1.15, 1.65, 30.0, 260.0, "Lo congela y lo revienta", "canon"],
	["Rodillo barredor", "tractor", 2.6e6, "rodillo", 0.08, 1.15, 1.7, 38.0, "Limpia todo lo que pisas", "rodillo"],
	["Rayo desmascador", "high-voltage", 1.5e7, "rayo", 0.08, 1.45, 14.0, 85.0, "Ilegal en 27 países", "rayo"],
]
const POW := 1.17        # cada nivel de Fuerza multiplica
# id: nombre, icono, precio base, crecimiento, niveles, texto
const UPS := {
	"cap": ["Mochila", "backpack", 15.0, 2.15, 14, "Cabe un 45 % más"],
	"radio": ["Transistor", "radio", 600.0, 9.0, 3, "Emisoras de verdad. Sintoniza con R"],
	"pow": ["Fuerza", "flexed-biceps", 35.0, 1.95, 24, "Arrancas un 17 % más"],
	"reach": ["Alcance", "straight-ruler", 60.0, 3.1, 10, "El círculo crece un 5 %"],
	"boots": ["Botas", "running-shoe", 40.0, 3.0, 8, "Corres un 7 % más"],
	"talk": ["Labia", "speaking-head", 110.0, 2.5, 14, "Te pagan un 15 % más"],
	"crit": ["Muñeca suelta", "raising-hands", 90.0, 2.4, 10, "3 % de dar un golpe triple"],
	"luck": ["Olfato para el oro", "sparkles", 150.0, 2.6, 8, "El chicle de oro vale un 30 % más"],
	"jump": ["Muelles", "kangaroo", 120.0, 3.2, 5, "Saltas más alto"],
	"armor": ["Chubasquero", "safety-vest", 200.0, 3.0, 5, "Te pringan menos"],
	"mech": ["Robot mecánico", "mechanic", 18000.0, 5.0, 4, "Arregla las averías él solo"],
	"bots": ["Robot chiclero", "robot", 400.0, 2.0, 16, "Rasca, carga y vende sin ti"],
	"bpow": ["Motor de robots", "gear", 900.0, 2.35, 14, "Robots un 25 % más fuertes"],
	"bspd": ["Ruedas de robots", "racing-car", 1500.0, 3.2, 6, "Robots un 20 % más rápidos"],
	"dron": ["Dron vendedor", "helicopter", 60000.0, 4.0, 6, "Vende por ti. Cobra un 15 %"],
	"motor": ["Motor de cinta", "control-knobs", 1500.0, 3.4, 6, "La cinta va un 22 % más rápida"],
	"cpow": ["Pinza de grúa", "mechanical-arm", 3000.0, 2.15, 16, "Las grúas cogen un 32 % más"],
	"cart": ["Carrito", "shopping-cart", 3500.0, 4.0, 5, "Viene, te vacía y va a la cinta"],
	"care": ["Mantenimiento", "wrench", 2500.0, 2.8, 7, "Menos averías y arreglas antes"],
}
const FAB := ["motor", "cart", "cpow", "care", "mech", "bots", "bpow", "bspd", "dron"]   # pestaña Fábrica
const NEEDS_BELT := ["motor", "cart", "cpow", "care", "mech"]
# nombre, rect (x, z, ancho, fondo), chicles que representa, euros por pegote, separación, máquina, dureza, pegotones
const ZONES := [
	["El patio del insti", Rect2(-12, -12, 24, 24), 20000, 1.0, 0.333, Vector3(-6.5, 0, 5), 1.0, 2],
	["La plaza", Rect2(-20, -56, 40, 40), 60000, 3.5, 0.345, Vector3(7, 0, -35), 4.4, 4],
	["La avenida", Rect2(-20, -110, 40, 50), 120000, 14.0, 0.352, Vector3(-7, 0, -84), 17.0, 5],
	["El campo de fútbol", Rect2(-26, -172, 52, 58), 200000, 60.0, 0.372, Vector3(9, 0, -136), 82.0, 6],
	["El paseo marítimo", Rect2(-28, -216, 56, 40), 250000, 240.0, 0.352, Vector3(-8, 0, -196), 320.0, 6],
	["La playa", Rect2(-30, -262, 60, 42), 350000, 900.0, 0.352, Vector3(8, 0, -240), 1150.0, 8],
]
const GUM := [Color("ff4f98"), Color("ff4f98"), Color("ff86bd"), Color("3fd6ae"), Color("ffd23c"), Color("5ab4ff"), Color("a874ff"), Color("ff5a4f")]
const LINES := {
	"inicio": [["old-man", "Evaristo, el conserje", "Castigado. En este barrio hay un millón de chicles pegados. Los he contado. Empieza por el patio."],
		["student", "Brais", "Arranca chicles, llena la mochila y llévalos a la Rechicladora, la máquina naranja. Pagan al peso, tío."],
		["student", "Brais", "¿Que quién los compra? Pone «Arriba, S. L.». Ni idea. Pero pagan al momento."]],
	"resumen": [["student", "Brais", "Te pongo al día. Todo el chicle que vendes lo compra una empresa: Arriba, S. L. Nadie sabe dónde está."],
		["student", "Brais", "Cuanto más elaborado, mejor pagan. Por eso la cinta, las grúas y las cajas. Quieren MUCHO chicle."],
		["old-man", "Evaristo, el conserje", "Y cada noche aparecen chicles nuevos en el suelo. Ahí lo dejo."]],
	"m_vende": [["old-man", "Evaristo, el conserje", "Quien compra chicle mascado no es de fiar. Tú sigue. Pero acuérdate de que te lo dije."]],
	"m_jefe": [["student", "Brais", "Dentro del jefe había un papel: «Pedido urgente. Más chicle. Tengo examen». ¿Quién escribe con letras de tres metros?"]],
	"m_cinta": [["student", "Brais", "Ha llegado una carta de Arriba, S. L. Dicen que a mano vamos lentos. Que montemos una fábrica."],
		["old-man", "Evaristo, el conserje", "Todos montan la fábrica. Todos. Yo también la monté."]],
	"m_pedido1": [["student", "Brais", "¿Has visto cómo se lo llevan? El tubo de la Rechicladora no baja al suelo. Sube."]],
	"m_grua": [["student", "Brais", "Desde lo alto de la grúa se ve raro el cielo. Como con vetas."],
		["old-man", "Evaristo, el conserje", "No mires arriba todavía."]],
	"m_bolas": [["woman-office-worker", "La alcaldesa", "Arriba, S. L. ha preguntado si lo pueden querer redondo. «Para que entre mejor en la boca.» ¿En qué boca?"]],
	"m_pedido3": [["student", "Brais", "He marcado un chicle con rotulador antes de venderlo. Hoy lo he encontrado pegado en la plaza. Mascado. EL MISMO."]],
	"m_sabor": [["student", "Brais", "Vale, ya lo tengo. Lo vendemos, alguien lo masca, pierde el sabor y lo pega. Aquí. Encima de nosotros."],
		["old-man", "Evaristo, el conserje", "Has tardado menos que los otros trece."]],
	"m_caja": [["woman-teacher", "La directora", "He leído la etiqueta de las cajas. Dirección de entrega: «Pupitre 14, tercera fila». Ese pupitre no es de este instituto."]],
	"m_pedido8": [["old-man", "Evaristo, el conserje", "Yo fui el primero. Limpié el barrio entero y seguí vendiendo. Al día siguiente estaba lleno otra vez. Me quedé de conserje."],
		["old-man", "Evaristo, el conserje", "Han pasado trece chavales. Los trece vendieron la última caja. Tú puedes hacer otra cosa con ella."]],
	"m_rarezas": [["student", "Brais", "Todas estas cosas raras son de barrios que no llegaron a existir. Ideas que alguien tiró a la papelera."]],
	"venta": [["old-man", "Evaristo, el conserje", "¿Te pagan por esto? En mis tiempos te daban con la regla."],
		["student", "Brais", "Cómprate la espátula. A mano acabas en 2041."]],
	"bots": [["student", "Brais", "He soltado un robot. Rasca chicle todo el día y no cobra. Como yo en las prácticas."]],
	"arma": [["old-man", "Evaristo, el conserje", "¿Quién te ha vendido un cañón? No. Mejor no me lo digas."]],
	"zona1": [["woman-teacher", "La directora", "El patio está limpio. Hacía desde 1987 que no veía ese suelo. Te levanto el castigo."],
		["old-man", "Evaristo, el conserje", "Yo no. Queda la plaza."]],
	"zona2": [["woman-office-worker", "La alcaldesa", "¡La plaza era gris! Llevábamos años vendiéndola como arte urbano."],
		["old-man", "Evaristo, el conserje", "Lo de la avenida está más duro. Tiene coches debajo."]],
	"zona3": [["police-officer", "Un municipal", "Hemos encontrado doce coches aparcados desde 2004. Les hemos puesto doce multas."],
		["student", "Brais", "Ahora toca el campo. El equipo juega fuera desde que se pegó el portero."]],
	"zona4": [["woman-teacher", "La directora", "El portero está bien. Pregunta si ya ha acabado la primera parte."],
		["old-man", "Evaristo, el conserje", "¿Seguro que quieres seguir? Es que luego viene lo gordo."]],
	"pegoton": [["student", "Brais", "Ese chicle tiene ojos. Dale igual. Dentro lleva pasta."],
		["old-man", "Evaristo, el conserje", "Se llaman pegotones. No les cojas cariño."]],
	"dron": [["student", "Brais", "El dron vende tu mochila él solo. Se queda un 15 %. Es autónomo."]],
	"belt": [["student", "Brais", "Ponte debajo de la cinta y el chicle sube solo. Ya no hace falta ir hasta la máquina."],
		["old-man", "Evaristo, el conserje", "Eso se va a averiar. Todo lo que se mueve se avería."]],
	"radio": [["student", "Brais", "¡Transistor! Dale a la R. Coge emisoras de verdad, las de tu casa."],
		["old-man", "Evaristo, el conserje", "Como pongas reguetón te castigo otra vez."]],
	"construir": [["student", "Brais", "Empieza la cinta en la Rechicladora y tira hacia donde haya chicle. Todo lo demás se engancha a ella."],
		["student", "Brais", "La empaquetadora ponla cerca del final, para que le llegue todo. Si va saturada, mejórala o pon otra."]],
	"averia": [["old-man", "Evaristo, el conserje", "¿Ves la luz roja y el humo? Acércate al cuadro amarillo y dale con lo que lleves."],
		["student", "Brais", "Recién arreglada va más rápido un rato. Es física. O miedo."]],
	"pack": [["student", "Brais", "En caja lo venden como chicle artesano. Al triple. No preguntes."]],
	"malos": [["student", "Brais", "¡Tío, que van a por ti! Dales con lo que tengas en la mano."],
		["old-man", "Evaristo, el conserje", "Se han echado a perder. No matan, pero pringan y te vacían la mochila."]],
	"buscar": [["old-man", "Evaristo, el conserje", "Faltan unos pocos. Se esconden. Mira arriba, detrás de las cosas y donde no mirarías."],
		["student", "Brais", "Cuando estás cerca chillan. Fíate del termómetro."]],
	"doble": [["student", "Brais", "¡Eh! La Rechicladora paga doble un minuto. Corre."]],
	"rayo": [["old-man", "Evaristo, el conserje", "Con eso limpiaba yo. En el otro pupitre. Digo, barrio. En el otro barrio."]],
	"medio": [["old-man", "Evaristo, el conserje", "De aquí no pasa casi nadie. Tú y otros trece."],
		["student", "Brais", "¿Cómo que otros trece?"]],
	"zona5": [["woman-office-worker", "La alcaldesa", "El paseo brilla. He encargado una estatua tuya. De chicle no, tranquilo."],
		["old-man", "Evaristo, el conserje", "Queda la playa. Cuando acabes, mira hacia arriba."]],
}
const ENDING := [
	"Cero. No queda ni un chicle en todo el barrio.",
	"Evaristo señala hacia arriba. No es el cielo. Es madera.",
	"El barrio está pegado debajo de un pupitre. El de quien compra los chicles.",
	"Baja una mano del tamaño de Cuenca. Viene a por la última caja.",
]
const CHOICE := ["Venderle la caja", "Meter una nota dentro", "Hacer LA BOLA"]
const END_BOLA := [
	"No queda nada fuera de la bola. Silencio. Todo es rosa.",
	"Entonces alguien la coge con dos dedos. La mira. Se la mete en la boca.",
	"Y cuando pierde el sabor, la pega. Debajo de un pupitre.",
	"Llevas un rato mirando desde dentro. Ya lo has pillado, ¿no? El chicle eres tú.",
	"Se oyen unas llaves. «Quince», dice Evaristo.   FIN",
]
const END_SELL := [
	"La mano se lleva la caja. Se oye mascar. Mucho rato.",
	"Luego, un golpe sordo. Algo rosa se pega en la plaza.",
	"«Catorce», dice Evaristo, y te da una espátula nueva.",
]
const END_NOTE := [
	"Escribes: «Deja de pegarlos aquí. Vivimos debajo. Usa la papelera».",
	"Silencio. La mano coge la caja. Abre la nota. Se queda quieta.",
	"Muy despacio, pega algo en la madera. Es un pósit: «Perdón. No lo sabía».",
	"Al día siguiente no hay ni un chicle nuevo. Evaristo cuelga las llaves.",
	"«Catorce», dice. «A la catorce fue la vencida.»   FIN",
]
const TALK := [
	"¿Tú no tenías faena?", "Las llaves pesan cuatro kilos. Solo una abre algo.", "Antes esto era todo campo. De chicle.", "El tractor de Suso sigue ahí debajo. Suso también, creo.",
	"Con el cañón, si te disparas a los pies, vuelas. Yo no te he dicho nada.", "Los que chillan son los que se esconden. Los otros solo te miran.", "Un chaval encontró una gaviota encima de una canasta. No quiso bajar. La gaviota.",
	"Cuando se avería algo, dale. A mí me funciona con la caldera.", "Hay cuatro carteles con bombillas por el barrio. Yo tengo el récord de topos.", "Al del bigote no le des. Es primo mío.",
	"Arriba, arriba, abajo, abajo, izquierda, derecha, izquierda, derecha, B, A. Es la clave de la alarma.", "Me quedan dos trienios.",
]
