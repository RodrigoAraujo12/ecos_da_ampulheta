class_name Roteiro
extends RefCounted
## Converte um texto de roteiro em falas para o Dialogo.
##   Ren: texto      -> fala com nome (e retrato, se existir)
##   * texto         -> narração, sem nome
## Linhas vazias são ignoradas.


static func ler(texto: String) -> Array:
	var falas: Array = []
	for linha in texto.split("\n"):
		linha = linha.strip_edges()
		if linha == "":
			continue
		if linha.begins_with("*"):
			falas.append({"texto": linha.substr(1).strip_edges()})
			continue
		var dois_pontos := linha.find(":")
		if dois_pontos > 0 and dois_pontos < 30:
			falas.append({
				"quem": linha.substr(0, dois_pontos).strip_edges(),
				"texto": linha.substr(dois_pontos + 1).strip_edges(),
			})
		else:
			falas.append({"texto": linha})
	return falas
