extends RefCounted

const TITLES := ["El Congreso", "Plaza y Estación", "Medayork", "Bogotham", "El Caribe de los Discursos", "El Reino del Café", "La Ley del Llano"]
const PLACES := ["Bogotá · Centro político", "Tunja · Corredor andino", "Medellín · Laderas de Antioquia", "Bogotá · Centro y cerros", "Cartagena · Costa Caribe", "Salento · Quindío", "Yopal y Aguazul · Casanare"]
const SLUGS := ["congreso", "estacion", "medayork", "bogotham", "caribe", "cafe", "llano"]
const BOSSES := ["Regente de Bronce", "Tren Fantasma", "Grúa del Abismo", "Serafín de Neón", "Vigía de Sal", "Alambique Carmesí", "Arriero de Acero"]
const BRIEFS := [
	"Abre paso hasta el recinto y enfrenta a la Regente de Bronce.",
	"Cruza los andenes y detén al Tren Fantasma.",
	"Sube por las laderas hasta el refugio de la Grúa del Abismo.",
	"Atraviesa el casco nocturno y derrota al Serafín de Neón.",
	"Recorre el muelle y desmonta la guardia de la Vigía de Sal.",
	"Sube por los cafetales y detén al Alambique Carmesí.",
	"Cruza el llano y enfrenta al Arriero de Acero en el pozo.",
]
const ACCENTS := [Color("#f5c47b"), Color("#f8d38c"), Color("#df9cf7"), Color("#76dcf1"), Color("#f7ba83"), Color("#bfeb86"), Color("#ffc577")]
