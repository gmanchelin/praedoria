class_name CsvParser
extends RefCounted
## Lit un texte CSV : champs séparés par des virgules, champs entre guillemets (qui peuvent contenir
## virgules et retours à la ligne), "" pour un guillemet dans un champ, fins de ligne LF ou CRLF.
## Les espaces autour d'un champ entre guillemets sont ignorés.
## La première ligne non vide est l'en-tête. Les lignes vides, ou faites seulement de virgules
## (fréquentes en fin d'export de tableur), sont ignorées.

const SEPARATOR: String = ","
const QUOTE: String = "\""
const BYTE_ORDER_MARK: String = "﻿"


## Un enregistrement brut : ses champs et la ligne du fichier où il commence.
class Record:
	var line: int
	var fields: Array[String] = []

	func _init(start_line: int) -> void:
		line = start_line


static func parse(text: String) -> CsvTable:
	var table := CsvTable.new()
	var normalized_text := text.trim_prefix(BYTE_ORDER_MARK).replace("\r\n", "\n")
	var records := _split_records(normalized_text, table)
	if table.is_valid():
		_fill_table(records, table)
	return table


## Découpe le texte en enregistrements. S'arrête à la première erreur de guillemets.
static func _split_records(text: String, table: CsvTable) -> Array[Record]:
	var records: Array[Record] = []
	var line := 1
	var record := Record.new(line)
	var field := ""
	var in_quotes := false
	# Juste après le guillemet fermant d'un champ : un second guillemet en fait un guillemet littéral.
	var after_closing_quote := false
	# Champ entre guillemets terminé : seuls des espaces, une virgule ou une fin de ligne peuvent suivre.
	var quoted_field_done := false
	var quote_start_line := 0
	for character: String in text:
		if in_quotes:
			if character == QUOTE:
				in_quotes = false
				after_closing_quote = true
			else:
				field += character
				if character == "\n":
					line += 1
		elif character == QUOTE and after_closing_quote:
			field += QUOTE
			in_quotes = true
			after_closing_quote = false
		elif character == SEPARATOR:
			record.fields.append(field)
			field = ""
			after_closing_quote = false
			quoted_field_done = false
		elif character == "\n":
			record.fields.append(field)
			records.append(record)
			field = ""
			after_closing_quote = false
			quoted_field_done = false
			line += 1
			record = Record.new(line)
		elif after_closing_quote or quoted_field_done:
			if not _is_space(character):
				table.errors.append(
					"ligne %d : caractère « %s » inattendu après un guillemet fermant." % [line, character]
				)
				return records
			after_closing_quote = false
			quoted_field_done = true
		elif character == QUOTE and field.strip_edges().is_empty():
			field = ""
			in_quotes = true
			quote_start_line = line
		else:
			field += character
	if in_quotes:
		table.errors.append("ligne %d : guillemet ouvert jamais fermé." % quote_start_line)
		return records
	if not field.is_empty() or not record.fields.is_empty() or after_closing_quote:
		record.fields.append(field)
		records.append(record)
	return records


## Range les enregistrements dans la table : en-tête d'abord, puis une Dictionary par ligne.
static func _fill_table(records: Array[Record], table: CsvTable) -> void:
	var header_found := false
	for record: Record in records:
		if _is_blank(record):
			continue
		if not header_found:
			header_found = true
			_read_headers(record, table)
			continue
		if record.fields.size() != table.headers.size():
			table.errors.append(
				"ligne %d : %d colonnes au lieu de %d."
				% [record.line, record.fields.size(), table.headers.size()]
			)
			continue
		var row: Dictionary[String, String] = {}
		for index: int in table.headers.size():
			row[table.headers[index]] = record.fields[index].strip_edges()
		table.rows.append(row)
		table.line_numbers.append(record.line)
	if not header_found:
		table.errors.append("fichier vide : aucune ligne d'en-tête.")


static func _read_headers(record: Record, table: CsvTable) -> void:
	for field: String in record.fields:
		var header := field.strip_edges()
		if table.headers.has(header):
			table.errors.append("ligne %d : la colonne « %s » apparaît deux fois." % [record.line, header])
		table.headers.append(header)


static func _is_blank(record: Record) -> bool:
	for field: String in record.fields:
		if not field.strip_edges().is_empty():
			return false
	return true


static func _is_space(character: String) -> bool:
	return character == " " or character == "\t"
