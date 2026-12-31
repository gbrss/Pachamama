## Valida que un texto JSON no tenga ningun numero con decimales ni notacion
## cientifica fuera de las cadenas. Ver docs/ESPECIFICACION_SIM.md: "En los
## JSON de datos solo puede haber numeros enteros".
class_name ValidadorJson
extends RefCounted

static func solo_enteros(texto: String) -> bool:
	var en_cadena: bool = false
	var escapando: bool = false
	var i: int = 0
	var n: int = texto.length()
	while i < n:
		var c: String = texto[i]
		if en_cadena:
			if escapando:
				escapando = false
			elif c == "\\":
				escapando = true
			elif c == "\"":
				en_cadena = false
			i += 1
			continue
		if c == "\"":
			en_cadena = true
			i += 1
			continue
		if c == "-" or _es_digito(c):
			var inicio: int = i
			i += 1
			while i < n and _es_caracter_numerico(texto[i]):
				i += 1
			var token: String = texto.substr(inicio, i - inicio)
			if token.contains(".") or token.contains("e") or token.contains("E"):
				return false
			continue
		i += 1
	return true

static func _es_digito(c: String) -> bool:
	return c >= "0" and c <= "9"

static func _es_caracter_numerico(c: String) -> bool:
	return _es_digito(c) or c == "." or c == "e" or c == "E" or c == "+" or c == "-"
